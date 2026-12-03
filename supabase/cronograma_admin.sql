-- El administrador abre un préstamo y ve cada letra, sin las fotos.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

create or replace function public.detalle_prestamista(p_id uuid)
returns json
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para ver esta cartera';
  end if;

  if not exists (
    select 1 from public.prestamistas p where p.id = p_id
  ) then
    raise exception 'No se encontró el prestamista';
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
          (select count(*)
             from public.cuotas cu
            where cu.prestamo_id = pr.id) as cuotas,
          (select count(*)
             from public.cuotas cu
            where cu.prestamo_id = pr.id
              and cu.estado_cuota = 'pagada') as pagadas,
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
        left join public.clientes cl on cl.id = pr.cliente_id
        where pr.usuario_id = p_id
      ) t
    ), '[]'::json)
  );
end;
$$;

create or replace function public.cronograma_admin(p_prestamo_id uuid)
returns json
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $$
declare
  cliente uuid;
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para ver esta cartera';
  end if;

  select pr.cliente_id into cliente
  from public.prestamos pr
  where pr.id = p_prestamo_id;

  if not found then
    raise exception 'No se encontró el préstamo';
  end if;

  return json_build_object(
    'tiene_documento', exists (
      select 1
      from public.documentos_cliente d
      where d.cliente_id = cliente
    ),
    'tiene_compromiso', exists (
      select 1
      from public.compromisos_prestamo k
      where k.prestamo_id = p_prestamo_id
    ),
    'tiene_comprobante', exists (
      select 1
      from public.comprobantes_pago c
      where c.prestamo_id = p_prestamo_id
    ),
    'letras', coalesce((
      select json_agg(row_to_json(t) order by t.numero)
      from (
        select
          cu.numero_cuota as numero,
          to_char(cu.fecha_vencimiento at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI') as fecha,
          case
            when cu.estado_cuota = 'pagada'
              or cu.monto_programado <= coalesce((
                select sum(pa.monto_abonado)
                from public.pagos pa
                where pa.cuota_id = cu.id
              ), 0)
              then 'pagada'
            when cu.fecha_vencimiento < now() then 'vencida'
            else 'pendiente'
          end as estado,
          cu.monto_programado as monto,
          greatest(
            cu.monto_programado - coalesce((
              select sum(pa.monto_abonado)
              from public.pagos pa
              where pa.cuota_id = cu.id
            ), 0),
            0
          ) as saldo
        from public.cuotas cu
        where cu.prestamo_id = p_prestamo_id
      ) t
    ), '[]'::json)
  );
end;
$$;

revoke all on function public.cronograma_admin(uuid) from public, anon;
grant execute on function public.cronograma_admin(uuid) to authenticated;
