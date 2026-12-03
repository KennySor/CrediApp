-- Verificación del documento de identidad por el administrador
-- y constancia de consentimiento del cliente.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.
-- NO toca es_administrador() ni las demás funciones del sistema.

-- 1) Estado de la revisión. Todos los clientes actuales quedan 'pendiente'.
alter table public.clientes
  add column if not exists verificacion_documento text not null default 'pendiente';

-- Constancia de que el cliente autorizó guardar su documento (Ley 29733).
-- Los clientes anteriores a esta versión quedan sin fecha.
alter table public.clientes
  add column if not exists consentimiento_datos_en timestamptz;

alter table public.clientes
  drop constraint if exists clientes_verificacion_documento_check;
alter table public.clientes
  add constraint clientes_verificacion_documento_check
  check (verificacion_documento in ('pendiente', 'verificado', 'rechazado'));

-- 2) Solo el administrador puede cambiar el estado. El prestamista siempre
--    crea el cliente como 'pendiente' y no puede modificarlo aunque use la API.
create or replace function public.proteger_verificacion_documento()
returns trigger
language plpgsql
set search_path = pg_catalog, public
as $$
begin
  if public.es_administrador() then
    return new;
  end if;
  -- Única excepción: pasar de pendiente a verificado por la foto (OCR),
  -- y solo cuando lo activa verificar_cliente_por_foto().
  if tg_op = 'UPDATE'
     and coalesce(current_setting('crediapp.verificacion_por_foto', true), '') = 'si'
     and old.verificacion_documento = 'pendiente'
     and new.verificacion_documento = 'verificado' then
    return new;
  end if;
  if tg_op = 'INSERT' then
    new.verificacion_documento := 'pendiente';
  else
    new.verificacion_documento := old.verificacion_documento;
  end if;
  return new;
end;
$$;

drop trigger if exists clientes_proteger_verificacion on public.clientes;
create trigger clientes_proteger_verificacion
  before insert or update on public.clientes
  for each row execute function public.proteger_verificacion_documento();

-- 3) Lista de clientes del administrador (ahora incluye la verificación).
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

-- 4) Fotos del documento de un cliente (el RLS normal solo deja ver al dueño).
create or replace function public.documentos_cliente_admin(p_cliente_id uuid)
returns json
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para ver estos documentos';
  end if;

  return coalesce((
    select json_agg(
      json_build_object(
        'id', d.id::text,
        'tipo', d.tipo,
        'contenido', d.contenido
      )
      order by d.creado_en
    )
    from public.documentos_cliente d
    where d.cliente_id = p_cliente_id
  ), '[]'::json);
end;
$$;

-- 5) Guardar la revisión: 'pendiente', 'verificado' o 'rechazado'.
create or replace function public.verificar_cliente_admin(
  p_cliente_id uuid,
  p_estado text
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para verificar clientes';
  end if;
  if p_estado not in ('pendiente', 'verificado', 'rechazado') then
    raise exception 'Estado de verificación no válido';
  end if;

  update public.clientes
     set verificacion_documento = p_estado
   where id = p_cliente_id;

  if not found then
    raise exception 'No se encontró el cliente';
  end if;
end;
$$;

-- 6) Verificación automática: el prestamista la pide después de guardar las
--    fotos y el OCR del teléfono encontró el mismo número. Solo cambia
--    pendiente → verificado, y solo para clientes suyos con fotos guardadas.
create or replace function public.verificar_cliente_por_foto(p_cliente_id uuid)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if not exists (
    select 1 from public.clientes c
     where c.id = p_cliente_id and c.usuario_id = auth.uid()
  ) then
    raise exception 'No se encontró el cliente';
  end if;
  if not exists (
    select 1 from public.documentos_cliente d
     where d.cliente_id = p_cliente_id and d.usuario_id = auth.uid()
  ) then
    raise exception 'El cliente no tiene fotos del documento';
  end if;

  perform set_config('crediapp.verificacion_por_foto', 'si', true);
  update public.clientes
     set verificacion_documento = 'verificado'
   where id = p_cliente_id
     and verificacion_documento = 'pendiente';
  perform set_config('crediapp.verificacion_por_foto', 'no', true);
end;
$$;

revoke all on function public.proteger_verificacion_documento() from public, anon, authenticated;
revoke all on function public.documentos_cliente_admin(uuid) from public, anon;
grant execute on function public.documentos_cliente_admin(uuid) to authenticated;
revoke all on function public.verificar_cliente_admin(uuid, text) from public, anon;
grant execute on function public.verificar_cliente_admin(uuid, text) to authenticated;
revoke all on function public.verificar_cliente_por_foto(uuid) from public, anon;
grant execute on function public.verificar_cliente_por_foto(uuid) to authenticated;
revoke all on function public.clientes_admin(uuid) from public, anon;
grant execute on function public.clientes_admin(uuid) to authenticated;
