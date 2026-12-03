-- CrediAPP 1.12: eliminar clientes.
--
--  · Prestamista: puede borrar un cliente SOLO si no tiene préstamos
--    (por ejemplo, si lo registró por error).
--  · Administrador: puede borrar cualquier cliente. Si tiene préstamos, se
--    borran también sus cuotas, pagos, comprobantes y recordatorios.
--    La app deja la acción en el historial del administrador.
--
-- Todo el borrado va en una sola transacción: si algo falla, no se borra nada.
-- No toca es_administrador() ni la regla de la v1.11.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

create or replace function public.eliminar_cliente(p_id uuid)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_admin boolean := public.es_administrador();
  t text;
begin
  if auth.uid() is null then
    raise exception 'CrediAPP: Debes iniciar sesión';
  end if;

  if not exists (select 1 from public.clientes where id = p_id) then
    raise exception 'CrediAPP: No se encontró el cliente';
  end if;

  if not v_admin then
    if not exists (
      select 1 from public.clientes where id = p_id and usuario_id = auth.uid()
    ) then
      raise exception 'CrediAPP: Ese cliente no es tuyo';
    end if;
    if not public.mi_cuenta_activa() then
      raise exception 'CrediAPP: Tu cuenta está suspendida. Contacta al administrador.';
    end if;
    if exists (select 1 from public.prestamos pr where pr.cliente_id = p_id) then
      raise exception 'CrediAPP: Este cliente tiene préstamos, por eso no se puede eliminar. Si hay un error, pídele al administrador que lo revise.';
    end if;
  end if;

  -- Hijos de los préstamos del cliente (solo los que existan en esta base).
  if to_regclass('public.pagos') is not null
     and exists (select 1 from information_schema.columns
                  where table_schema = 'public' and table_name = 'pagos'
                    and column_name = 'cuota_id') then
    execute 'delete from public.pagos where cuota_id in (
               select cu.id from public.cuotas cu
                 join public.prestamos pr on pr.id = cu.prestamo_id
                where pr.cliente_id = $1)'
      using p_id;
  end if;

  foreach t in array array[
    'pagos',
    'comprobantes_pago',
    'compromisos_prestamo',
    'observaciones_prestamo',
    'evaluaciones_prestamo',
    'recordatorios',
    'cuotas'
  ] loop
    if to_regclass('public.' || t) is not null
       and exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = t
                      and column_name = 'prestamo_id') then
      execute format(
        'delete from public.%I where prestamo_id in (select id from public.prestamos where cliente_id = $1)',
        t
      ) using p_id;
    end if;
  end loop;

  if to_regclass('public.documentos_cliente') is not null then
    delete from public.documentos_cliente where cliente_id = p_id;
  end if;

  delete from public.prestamos where cliente_id = p_id;
  delete from public.clientes where id = p_id;
end;
$$;

revoke all on function public.eliminar_cliente(uuid) from public, anon;
grant execute on function public.eliminar_cliente(uuid) to authenticated;
