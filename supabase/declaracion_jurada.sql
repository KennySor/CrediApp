-- Declaración jurada de identidad: PDF firmado por el cliente.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

create table if not exists public.declaraciones_juradas_cliente (
  id          uuid primary key default gen_random_uuid(),
  cliente_id  uuid not null references public.clientes (id) on delete cascade,
  usuario_id  uuid not null default auth.uid() references auth.users (id) on delete cascade,
  archivo_pdf text not null
    check (char_length(archivo_pdf) between 100 and 2000000),
  creado_en   timestamptz not null default now(),
  unique (cliente_id)
);

create index if not exists declaraciones_juradas_cliente_usuario_idx
  on public.declaraciones_juradas_cliente (usuario_id, creado_en desc);

alter table public.declaraciones_juradas_cliente enable row level security;

grant select, insert, update, delete on public.declaraciones_juradas_cliente to authenticated;

drop policy if exists "declaraciones: ver propias" on public.declaraciones_juradas_cliente;
create policy "declaraciones: ver propias"
  on public.declaraciones_juradas_cliente for select to authenticated
  using (usuario_id = (select auth.uid()));

drop policy if exists "declaraciones: insertar propias" on public.declaraciones_juradas_cliente;
create policy "declaraciones: insertar propias"
  on public.declaraciones_juradas_cliente for insert to authenticated
  with check (
    usuario_id = (select auth.uid())
    and exists (
      select 1 from public.clientes c
      where c.id = cliente_id and c.usuario_id = (select auth.uid())
    )
  );

drop policy if exists "declaraciones: actualizar propias" on public.declaraciones_juradas_cliente;
create policy "declaraciones: actualizar propias"
  on public.declaraciones_juradas_cliente for update to authenticated
  using (usuario_id = (select auth.uid()))
  with check (usuario_id = (select auth.uid()));

drop policy if exists "declaraciones: borrar propias" on public.declaraciones_juradas_cliente;
create policy "declaraciones: borrar propias"
  on public.declaraciones_juradas_cliente for delete to authenticated
  using (usuario_id = (select auth.uid()));

-- El administrador también puede leer (para supervisión).
create or replace function public.declaracion_jurada_admin(p_cliente_id uuid)
returns json
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para ver esta declaración';
  end if;

  return coalesce((
    select json_build_object(
      'id', d.id::text,
      'cliente_id', d.cliente_id::text,
      'archivo_pdf', d.archivo_pdf,
      'creado_en', to_char(d.creado_en at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI')
    )
    from public.declaraciones_juradas_cliente d
    where d.cliente_id = p_cliente_id
    limit 1
  ), 'null'::json);
end;
$$;

revoke all on function public.declaracion_jurada_admin(uuid) from public, anon;
grant execute on function public.declaracion_jurada_admin(uuid) to authenticated;
