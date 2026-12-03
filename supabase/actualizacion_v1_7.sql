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
          coalesce(pa.observacion, '') as observacion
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
            and cu.estado_cuota <> 'pagada') as cuotas_vencidas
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

-- Comprobación: debe mostrar la tabla del compromiso y los préstamos numerados.
select
  to_regclass('public.compromisos_prestamo') as tabla_compromisos,
  (select count(*) from public.prestamos) as prestamos,
  (select count(*) from public.prestamos where numero_prestamo is null) as sin_numero;
