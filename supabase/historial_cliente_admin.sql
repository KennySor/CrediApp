-- El administrador ve el historial completo de un cliente (préstamos, cuál es el
-- primero y cuál el segundo, observaciones del prestamista y pagos).
-- Solo AGREGA una función nueva. No toca es_administrador() ni otras funciones.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

create or replace function public.historial_cliente_admin(p_cliente_id uuid)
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
          ) as saldo,
          -- 1 = primer préstamo vigente, 2 = segundo. 0 si ya terminó.
          case
            when pr.estado_prestamo in ('activo', 'atrasado') then (
              select count(*) from public.prestamos x
               where x.cliente_id = pr.cliente_id
                 and x.estado_prestamo in ('activo', 'atrasado')
                 and (x.creado_en, x.id) <= (pr.creado_en, pr.id)
            )
            else 0
          end as orden,
          coalesce((
            select json_agg(json_build_object(
              'texto', ob.texto,
              'fecha', to_char(ob.creado_en at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI')
            ) order by ob.creado_en desc)
            from public.observaciones_prestamo ob
            where ob.prestamo_id = pr.id
          ), '[]'::json) as observaciones
        from public.prestamos pr
        join public.clientes cl on cl.id = pr.cliente_id
        where pr.cliente_id = p_cliente_id
      ) t
    ), '[]'::json),
    'pagos',
    coalesce((
      select json_agg(row_to_json(g) order by g.momento desc)
      from (
        select
          pa.fecha_pago as momento,
          to_char(pa.fecha_pago at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI') as fecha,
          pa.monto_abonado as monto,
          coalesce(pr.numero_prestamo::text, upper(right(pr.id::text, 4))) as codigo,
          cu.numero_cuota as cuota,
          coalesce(pa.tipo_movimiento, '') as tipo,
          coalesce(pa.observacion, '') as observacion,
          to_char(cu.fecha_vencimiento at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI') as fecha_vence
        from public.pagos pa
        join public.cuotas cu on cu.id = pa.cuota_id
        join public.prestamos pr on pr.id = cu.prestamo_id
        where pr.cliente_id = p_cliente_id
        order by pa.fecha_pago desc
        limit 100
      ) g
    ), '[]'::json)
  );
end;
$$;

revoke all on function public.historial_cliente_admin(uuid) from public, anon;
grant execute on function public.historial_cliente_admin(uuid) to authenticated;
