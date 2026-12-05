-- Indicadores de cartera para el administrador (plataforma + por prestamista).
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.
-- Reglas de puntualidad: día calendario (America/Lima), igual que la app.

create or replace function public.indicadores_admin()
returns json
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $$
declare
  hoy date := (timezone('America/Lima', now()))::date;
  inicio_mes timestamptz :=
    date_trunc('month', timezone('America/Lima', now()))
      at time zone 'America/Lima';
  fin_mes timestamptz :=
    (date_trunc('month', timezone('America/Lima', now()))
      + interval '1 month')
      at time zone 'America/Lima';
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para ver los indicadores';
  end if;

  return (
    with base as (
      select
        pr.usuario_id,
        pr.id as prestamo_id,
        pr.cliente_id,
        pr.estado_prestamo,
        cu.id as cuota_id,
        cu.numero_cuota,
        cu.estado_cuota,
        (cu.fecha_vencimiento at time zone 'America/Lima')::date as dia_vence,
        cu.monto_programado,
        coalesce((
          select sum(pa.monto_abonado)
          from public.pagos pa
          where pa.cuota_id = cu.id
        ), 0) as abonado,
        (
          select max((pa.fecha_pago at time zone 'America/Lima')::date)
          from public.pagos pa
          where pa.cuota_id = cu.id
        ) as dia_ultimo_pago
      from public.prestamos pr
      left join public.cuotas cu on cu.prestamo_id = pr.id
      where pr.estado_prestamo <> 'cancelado'
    ),
    por_prestamista as (
      select
        pt.id,
        coalesce(pt.nombre, 'Prestamista') as nombre,
        coalesce((
          select count(*) from public.clientes cl where cl.usuario_id = pt.id
        ), 0)::int as clientes,
        coalesce((
          select count(*) from public.prestamos pr
           where pr.usuario_id = pt.id
             and pr.estado_prestamo in ('activo', 'atrasado')
        ), 0)::int as creditos_en_curso,
        coalesce((
          select count(*) from public.prestamos pr
           where pr.usuario_id = pt.id
             and pr.estado_prestamo = 'activo'
        ), 0)::int as creditos_al_dia,
        coalesce((
          select count(*) from public.prestamos pr
           where pr.usuario_id = pt.id
             and pr.estado_prestamo = 'atrasado'
        ), 0)::int as creditos_en_atraso,
        coalesce((
          select sum(pr.monto_prestado) from public.prestamos pr
           where pr.usuario_id = pt.id
             and pr.estado_prestamo <> 'cancelado'
        ), 0)::numeric as monto_colocado,
        coalesce((
          select count(*) from base b
           where b.usuario_id = pt.id
             and b.cuota_id is not null
             and b.estado_cuota <> 'pagada'
             and (b.estado_cuota = 'vencida' or b.dia_vence < hoy)
             and (b.monto_programado - b.abonado) > 0.001
        ), 0)::int as cuotas_vencidas,
        coalesce((
          select sum(greatest(b.monto_programado - b.abonado, 0))
          from base b
           where b.usuario_id = pt.id
             and b.cuota_id is not null
             and b.estado_cuota <> 'pagada'
             and (b.estado_cuota = 'vencida' or b.dia_vence < hoy)
             and (b.monto_programado - b.abonado) > 0.001
        ), 0)::numeric as monto_en_mora,
        coalesce((
          select count(distinct b.cliente_id) from base b
           where b.usuario_id = pt.id
             and b.cuota_id is not null
             and b.estado_cuota <> 'pagada'
             and (b.estado_cuota = 'vencida' or b.dia_vence < hoy)
             and (b.monto_programado - b.abonado) > 0.001
        ), 0)::int as clientes_en_mora,
        coalesce((
          select count(*) from base b
           where b.usuario_id = pt.id
             and b.estado_cuota = 'pagada'
             and b.dia_ultimo_pago is not null
             and b.dia_ultimo_pago <= b.dia_vence
        ), 0)::int as letras_a_tiempo,
        coalesce((
          select count(*) from base b
           where b.usuario_id = pt.id
             and b.estado_cuota = 'pagada'
             and b.dia_ultimo_pago is not null
             and b.dia_ultimo_pago > b.dia_vence
        ), 0)::int as letras_con_retraso,
        coalesce((
          select sum(pa.monto_abonado)
          from public.pagos pa
          join public.cuotas cu on cu.id = pa.cuota_id
          join public.prestamos pr on pr.id = cu.prestamo_id
          where pr.usuario_id = pt.id
            and pa.fecha_pago >= inicio_mes
            and pa.fecha_pago < fin_mes
        ), 0)::numeric as cobrado_mes,
        coalesce((
          select sum(greatest(b.monto_programado - b.abonado, 0))
          from base b
           where b.usuario_id = pt.id
             and b.cuota_id is not null
             and b.estado_cuota <> 'pagada'
             and b.dia_vence <= hoy
             and (b.monto_programado - b.abonado) > 0.001
        ), 0)::numeric as por_cobrar_hoy
      from public.prestamistas pt
    )
    select json_build_object(
      'plataforma',
      json_build_object(
        'prestamistas_activos',
        (select count(*) from public.prestamistas
          where lower(coalesce(estado, 'activo')) <> 'suspendido'),
        'clientes',
        coalesce((select sum(clientes) from por_prestamista), 0),
        'creditos_en_curso',
        coalesce((select sum(creditos_en_curso) from por_prestamista), 0),
        'creditos_al_dia',
        coalesce((select sum(creditos_al_dia) from por_prestamista), 0),
        'creditos_en_atraso',
        coalesce((select sum(creditos_en_atraso) from por_prestamista), 0),
        'monto_colocado',
        coalesce((select sum(monto_colocado) from por_prestamista), 0),
        'cuotas_vencidas',
        coalesce((select sum(cuotas_vencidas) from por_prestamista), 0),
        'monto_en_mora',
        coalesce((select sum(monto_en_mora) from por_prestamista), 0),
        'clientes_en_mora',
        coalesce((select sum(clientes_en_mora) from por_prestamista), 0),
        'letras_a_tiempo',
        coalesce((select sum(letras_a_tiempo) from por_prestamista), 0),
        'letras_con_retraso',
        coalesce((select sum(letras_con_retraso) from por_prestamista), 0),
        'cobrado_mes',
        coalesce((select sum(cobrado_mes) from por_prestamista), 0),
        'por_cobrar_hoy',
        coalesce((select sum(por_cobrar_hoy) from por_prestamista), 0),
        'cobrado_por_mes',
        coalesce((
          select json_agg(
            json_build_object(
              'anio', extract(year from d)::int,
              'mes', extract(month from d)::int,
              'total', coalesce((
                select sum(pa.monto_abonado)
                from public.pagos pa
                where date_trunc(
                  'month',
                  pa.fecha_pago at time zone 'America/Lima'
                ) = d
              ), 0)
            )
            order by d
          )
          from generate_series(
            date_trunc('month', timezone('America/Lima', now()))
              - interval '5 months',
            date_trunc('month', timezone('America/Lima', now())),
            interval '1 month'
          ) as d
        ), '[]'::json)
      ),
      'prestamistas',
      coalesce((
        select json_agg(row_to_json(p) order by p.monto_en_mora desc, p.nombre)
        from (
          select
            id::text as id,
            nombre,
            clientes,
            creditos_en_curso,
            creditos_al_dia,
            creditos_en_atraso,
            monto_colocado,
            cuotas_vencidas,
            monto_en_mora,
            clientes_en_mora,
            letras_a_tiempo,
            letras_con_retraso,
            cobrado_mes,
            por_cobrar_hoy
          from por_prestamista
        ) p
      ), '[]'::json)
    )
  );
end;
$$;

revoke all on function public.indicadores_admin() from public, anon;
grant execute on function public.indicadores_admin() to authenticated;
