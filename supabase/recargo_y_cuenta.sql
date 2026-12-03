-- Recargo por atraso y borrado de la cuenta del prestamista.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

create or replace function public.sumar_recargo_cuota(
  p_cuota_id uuid,
  p_recargo numeric
)
returns numeric
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  nuevo numeric;
begin
  if auth.uid() is null then
    raise exception 'No hay sesión';
  end if;
  if p_recargo is null or p_recargo < 0 or p_recargo > 1000 then
    raise exception 'El recargo no es válido';
  end if;

  update public.cuotas
     set monto_programado = monto_programado + p_recargo
   where id = p_cuota_id
     and usuario_id = auth.uid()
     and estado_cuota <> 'pagada'
     and fecha_vencimiento < now()
  returning monto_programado into nuevo;

  if nuevo is null then
    raise exception 'Esa cuota no admite recargo';
  end if;
  return nuevo;
end;
$$;

revoke all on function public.sumar_recargo_cuota(uuid, numeric) from public;
grant execute on function public.sumar_recargo_cuota(uuid, numeric) to authenticated;

create or replace function public.eliminar_mi_cuenta()
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, auth
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'No hay sesión';
  end if;

  if to_regclass('public.comprobantes_pago') is not null then
    delete from public.comprobantes_pago where usuario_id = uid;
  end if;
  if to_regclass('public.documentos_cliente') is not null then
    delete from public.documentos_cliente where usuario_id = uid;
  end if;
  if to_regclass('public.pagos') is not null then
    delete from public.pagos where usuario_id = uid;
  end if;
  if to_regclass('public.recordatorios') is not null then
    delete from public.recordatorios where usuario_id = uid;
  end if;
  if to_regclass('public.observaciones_prestamo') is not null then
    delete from public.observaciones_prestamo where usuario_id = uid;
  end if;
  if to_regclass('public.evaluaciones_prestamo') is not null then
    delete from public.evaluaciones_prestamo where usuario_id = uid;
  end if;
  if to_regclass('public.cuotas') is not null then
    delete from public.cuotas where usuario_id = uid;
  end if;
  if to_regclass('public.prestamos') is not null then
    delete from public.prestamos where usuario_id = uid;
  end if;
  if to_regclass('public.clientes') is not null then
    delete from public.clientes where usuario_id = uid;
  end if;
  if to_regclass('public.prestamistas') is not null then
    delete from public.prestamistas where id = uid;
  end if;
  if to_regclass('public.administradores') is not null then
    delete from public.administradores where id = uid;
  end if;

  delete from auth.users where id = uid;
end;
$$;

revoke all on function public.eliminar_mi_cuenta() from public;
grant execute on function public.eliminar_mi_cuenta() to authenticated;
