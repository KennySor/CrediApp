-- El administrador ve los clientes de cada prestamista y el detalle de cada uno.
-- Solo AGREGA dos funciones nuevas. No toca es_administrador() ni otras funciones.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

-- Lista de clientes. Con p_prestamista = null trae los de todos.
create or replace function public.clientes_admin(p_prestamista uuid default null)
returns json
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para ver los clientes';
  end if;

  return coalesce((
    select json_agg(row_to_json(t) order by t.nombre)
    from (
      select
        cl.id::text as id,
        cl.usuario_id::text as prestamista_id,
        coalesce(pt.nombre, 'Prestamista') as prestamista,
        cl.nombre_cliente as nombre,
        coalesce(cl.dni_cliente, '') as documento,
        coalesce(cl.telefono_cliente, '') as telefono,
        coalesce(cl.direccion_cliente, '') as direccion,
        (select count(*) from public.prestamos pr
          where pr.cliente_id = cl.id) as prestamos,
        (select count(*) from public.prestamos pr
          where pr.cliente_id = cl.id
            and pr.estado_prestamo in ('activo', 'atrasado')) as prestamos_activos,
        greatest(
          coalesce((select sum(cu.monto_programado)
                      from public.cuotas cu
                      join public.prestamos pr on pr.id = cu.prestamo_id
                     where pr.cliente_id = cl.id), 0)
          - coalesce((select sum(pa.monto_abonado)
                        from public.pagos pa
                        join public.cuotas cu on cu.id = pa.cuota_id
                        join public.prestamos pr on pr.id = cu.prestamo_id
                       where pr.cliente_id = cl.id), 0),
          0
        ) as saldo,
        (select count(*) from public.cuotas cu
           join public.prestamos pr on pr.id = cu.prestamo_id
          where pr.cliente_id = cl.id
            and cu.fecha_vencimiento < current_date
            and cu.estado_cuota <> 'pagada') as cuotas_vencidas,
        cl.verificacion_documento as verificacion,
        coalesce(to_char(cl.consentimiento_datos_en at time zone 'America/Lima',
                         'DD/MM/YYYY HH24:MI'), '') as consentimiento
      from public.clientes cl
      left join public.prestamistas pt on pt.id = cl.usuario_id
      where p_prestamista is null or cl.usuario_id = p_prestamista
    ) t
  ), '[]'::json);
end;
$$;

-- Préstamos de un cliente (misma forma que detalle_prestamista).
create or replace function public.prestamos_cliente_admin(p_cliente_id uuid)
returns json
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para ver los clientes';
  end if;

  if not exists (select 1 from public.clientes cl where cl.id = p_cliente_id) then
    raise exception 'No se encontró el cliente';
  end if;

  return json_build_object(
    'prestamos',
    coalesce((
      select json_agg(row_to_json(t) order by t.fecha_emision desc)
      from (
        select
          pr.id::text as id,
          coalesce(pr.numero_prestamo::text, upper(right(pr.id::text, 4))) as codigo,
          coalesce(cl.nombre_cliente, 'Cliente') as cliente,
          pr.frecuencia_pago as frecuencia,
          to_char(pr.fecha_emision at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI') as fecha,
          pr.fecha_emision,
          (
            select to_char(min(cu.fecha_vencimiento) at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI')
            from public.cuotas cu
            where cu.prestamo_id = pr.id
              and cu.estado_cuota <> 'pagada'
          ) as proximo_vencimiento,
          pr.estado_prestamo as estado,
          (select count(*) from public.cuotas cu where cu.prestamo_id = pr.id) as cuotas,
          (select count(*) from public.cuotas cu
            where cu.prestamo_id = pr.id and cu.estado_cuota = 'pagada') as pagadas,
          greatest(
            coalesce((select sum(cu.monto_programado)
                        from public.cuotas cu
                       where cu.prestamo_id = pr.id), 0)
            - coalesce((select sum(pa.monto_abonado)
                          from public.pagos pa
                          join public.cuotas cu on cu.id = pa.cuota_id
                         where cu.prestamo_id = pr.id), 0),
            0
          ) as saldo
        from public.prestamos pr
        join public.clientes cl on cl.id = pr.cliente_id
        where pr.cliente_id = p_cliente_id
      ) t
    ), '[]'::json)
  );
end;
$$;

revoke all on function public.clientes_admin(uuid) from public, anon;
revoke all on function public.prestamos_cliente_admin(uuid) from public, anon;
grant execute on function public.clientes_admin(uuid) to authenticated;
grant execute on function public.prestamos_cliente_admin(uuid) to authenticated;
