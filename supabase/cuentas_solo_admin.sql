-- Solo el administrador puede eliminar cuentas de prestamistas.
--  1) Los prestamistas ya no pueden usar eliminar_mi_cuenta().
--  2) Nueva función eliminar_prestamista(p_id) para el administrador.
-- No toca es_administrador() ni otras funciones.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

revoke all on function public.eliminar_mi_cuenta() from public, anon, authenticated;

create or replace function public.eliminar_prestamista(p_id uuid)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, auth
as $$
declare
  tabla text;
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para eliminar cuentas';
  end if;

  if p_id = auth.uid() then
    raise exception 'No puedes eliminar tu propia cuenta de administrador';
  end if;

  if exists (select 1 from public.administradores where id = p_id)
     or exists (
       select 1 from auth.users
       where id = p_id and lower(email) = 'administrador@crediapp.pe'
     ) then
    raise exception 'Esa cuenta es de administrador y no se puede eliminar aquí';
  end if;

  if not exists (select 1 from auth.users where id = p_id) then
    raise exception 'No se encontró el prestamista';
  end if;

  foreach tabla in array array[
    'comprobantes_pago',
    'documentos_cliente',
    'compromisos_prestamo',
    'pagos',
    'recordatorios',
    'observaciones_prestamo',
    'evaluaciones_prestamo',
    'cuotas',
    'prestamos',
    'clientes'
  ] loop
    if to_regclass('public.' || tabla) is not null
       and exists (
         select 1 from information_schema.columns
         where table_schema = 'public'
           and table_name = tabla
           and column_name = 'usuario_id'
       ) then
      execute format('delete from public.%I where usuario_id = $1', tabla) using p_id;
    end if;
  end loop;

  delete from public.prestamistas where id = p_id;
  delete from auth.users where id = p_id;
end;
$$;

revoke all on function public.eliminar_prestamista(uuid) from public, anon;
grant execute on function public.eliminar_prestamista(uuid) to authenticated;
