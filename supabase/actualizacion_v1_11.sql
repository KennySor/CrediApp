-- CrediAPP 1.11: pasar una cuenta a otra persona y proteger a los clientes.
--
--  1) El administrador puede cambiar el nombre y el teléfono de un prestamista
--     (por ejemplo cuando renuncia y la cuenta pasa a un empleado nuevo).
--     La app de esa cuenta copia los datos nuevos la próxima vez que se abre.
--  2) Un prestamista ya no puede borrar un cliente que tiene préstamos, ni
--     llamando a la base directamente. El administrador sí puede.
--
-- No toca es_administrador() ni registrar_ficha_prestamista().
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

-- 1) Datos de la cuenta editables por el administrador ----------------------

alter table public.prestamistas
  add column if not exists editado_por_admin boolean not null default false;

create or replace function public.editar_prestamista(
  p_id uuid,
  p_nombre text,
  p_telefono text
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_nombre text := regexp_replace(trim(coalesce(p_nombre, '')), '\s+', ' ', 'g');
  v_telefono text := nullif(trim(coalesce(p_telefono, '')), '');
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para editar prestamistas';
  end if;
  if char_length(v_nombre) < 3 then
    raise exception 'CrediAPP: Escribe el nombre completo';
  end if;
  if char_length(v_nombre) > 80 then
    raise exception 'CrediAPP: El nombre es demasiado largo (máximo 80)';
  end if;
  if v_telefono is not null and v_telefono !~ '^9[0-9]{8}$' then
    raise exception 'CrediAPP: El celular tiene 9 dígitos y empieza con 9';
  end if;
  if not exists (select 1 from public.prestamistas where id = p_id) then
    raise exception 'No se encontró el prestamista';
  end if;

  update public.prestamistas
     set nombre = v_nombre,
         telefono = v_telefono,
         editado_por_admin = true,
         actualizado_en = now()
   where id = p_id;
end;
$$;

-- La cuenta lee sus propios datos al abrir la app.
create or replace function public.mi_ficha()
returns table (nombre text, telefono text, editado_por_admin boolean)
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select p.nombre, p.telefono, p.editado_por_admin
    from public.prestamistas p
   where p.id = auth.uid();
$$;

-- La app avisa que ya copió los datos que cambió el administrador.
create or replace function public.ficha_sincronizada()
returns void
language sql
security definer
set search_path = pg_catalog, public
as $$
  update public.prestamistas
     set editado_por_admin = false
   where id = auth.uid();
$$;

revoke all on function public.editar_prestamista(uuid, text, text) from public, anon;
revoke all on function public.mi_ficha() from public, anon;
revoke all on function public.ficha_sincronizada() from public, anon;
grant execute on function public.editar_prestamista(uuid, text, text) to authenticated;
grant execute on function public.mi_ficha() to authenticated;
grant execute on function public.ficha_sincronizada() to authenticated;

-- 2) Un cliente con préstamos no se borra -----------------------------------
-- La app no tiene botón para eliminar clientes. Esto cierra también la puerta
-- de atrás: la política de seguridad deja a cada prestamista tocar sus filas,
-- así que sin esta regla podría borrar a un cliente que le debe dinero.
-- Un cliente recién creado (sin préstamos) sí se puede deshacer: la app lo usa
-- cuando falla la subida del documento. El administrador y el borrado de una
-- cuenta completa (eliminar_prestamista) no se ven afectados.

create or replace function public.cliente_sin_prestamos_al_borrar()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if auth.uid() is null or public.es_administrador() then
    return old;
  end if;
  if exists (select 1 from public.prestamos pr where pr.cliente_id = old.id) then
    raise exception 'CrediAPP: Un cliente con préstamos no se puede eliminar. Si hay un error, pídele al administrador que lo revise.';
  end if;
  return old;
end;
$$;

drop trigger if exists clientes_no_borrar_con_prestamos on public.clientes;
create trigger clientes_no_borrar_con_prestamos
  before delete on public.clientes
  for each row execute function public.cliente_sin_prestamos_al_borrar();

revoke all on function public.cliente_sin_prestamos_al_borrar() from public, anon, authenticated;
