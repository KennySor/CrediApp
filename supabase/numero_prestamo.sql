-- Número correlativo por prestamista (#1, #2, #3...) en lugar de los 4 últimos
-- caracteres del ID. Solo AGREGA una columna y un disparador.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

alter table public.prestamos
  add column if not exists numero_prestamo integer;

-- Los préstamos que ya existen se numeran por orden de creación.
with orden as (
  select id,
         row_number() over (partition by usuario_id order by creado_en, id) as n
  from public.prestamos
)
update public.prestamos p
   set numero_prestamo = o.n
  from orden o
 where p.id = o.id
   and p.numero_prestamo is null;

create or replace function public.asignar_numero_prestamo()
returns trigger
language plpgsql
as $$
begin
  if new.numero_prestamo is null then
    perform pg_advisory_xact_lock(hashtext(new.usuario_id::text));
    select coalesce(max(p.numero_prestamo), 0) + 1
      into new.numero_prestamo
      from public.prestamos p
     where p.usuario_id = new.usuario_id;
  end if;
  return new;
end;
$$;

drop trigger if exists prestamos_numero on public.prestamos;
create trigger prestamos_numero
  before insert on public.prestamos
  for each row execute function public.asignar_numero_prestamo();

create unique index if not exists prestamos_usuario_numero_idx
  on public.prestamos (usuario_id, numero_prestamo);

-- Comprobación: debe mostrar la tabla del compromiso y los préstamos numerados.
select
  to_regclass('public.compromisos_prestamo') as tabla_compromisos,
  (select count(*) from public.prestamos) as prestamos,
  (select count(*) from public.prestamos where numero_prestamo is null) as sin_numero;
