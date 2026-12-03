-- Reglas de préstamos aplicadas EN LA BASE (no solo en la app).
-- Son las mismas que ya aplica la app, para que ambos lados digan lo mismo:
--   · el cliente debe ser del prestamista y estar verificado
--   · máximo 2 préstamos vigentes por cliente y ninguna cuota vencida sin pagar
--   · monto, interés y cuotas dentro de los límites (los del administrador
--     de parametros_sistema y los fijos de la app)
--   · una cuota solo puede colgar de un préstamo propio; un pago, de una cuota propia
--   · los términos de un préstamo ya registrado no se pueden cambiar
-- Solo se aplican a usuarios de la app (con sesión). El SQL Editor no se ve afectado.
-- NO toca es_administrador(). Requiere verificacion_documento.sql (la columna
-- verificacion_documento). Se puede volver a ejecutar.

do $$
begin
  if not exists (
    select 1 from information_schema.columns
     where table_schema = 'public'
       and table_name = 'clientes'
       and column_name = 'verificacion_documento'
  ) then
    raise exception 'Primero ejecuta verificacion_documento.sql';
  end if;
end;
$$;

-- 1) Reglas al crear un préstamo.
create or replace function public.reglas_prestamo_nuevo()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_verif text;
  v_param jsonb;
  v_monto_max numeric := 10000;
  v_tasa_max numeric := 100;
  v_cuotas_max integer := 52;
  v_tope integer;
  v_hoy date := (now() at time zone 'America/Lima')::date;
  v_emision date;
  v_frecuencia text := lower(coalesce(new.frecuencia_pago, ''));
begin
  -- Sin sesión (SQL Editor, mantenimiento): no se aplica.
  if auth.uid() is null then
    return new;
  end if;

  -- Límites del administrador.
  select datos into v_param from public.parametros_sistema where id = 1;
  if v_param is not null then
    if jsonb_typeof(v_param -> 'montoMaximo') = 'number' then
      v_monto_max := (v_param ->> 'montoMaximo')::numeric;
    end if;
    if jsonb_typeof(v_param -> 'tasaMaxima') = 'number' then
      v_tasa_max := (v_param ->> 'tasaMaxima')::numeric;
    end if;
    if jsonb_typeof(v_param -> 'cuotasMaximas') = 'number' then
      v_cuotas_max := floor((v_param ->> 'cuotasMaximas')::numeric)::integer;
    end if;
  end if;
  if v_monto_max <= 0 or v_monto_max > 10000 then v_monto_max := 10000; end if;
  if v_tasa_max <= 0 then v_tasa_max := 100; end if;
  if v_cuotas_max <= 0 then v_cuotas_max := 52; end if;

  -- El cliente debe ser de este prestamista.
  select cl.verificacion_documento into v_verif
    from public.clientes cl
   where cl.id = new.cliente_id
     and cl.usuario_id = new.usuario_id;
  if not found then
    raise exception 'CrediAPP: Ese cliente no está en tu cuenta';
  end if;

  -- Documento verificado por el administrador.
  if v_verif = 'rechazado' then
    raise exception 'CrediAPP: El administrador rechazó el documento de este cliente. No se le puede dar un préstamo.';
  elsif v_verif <> 'verificado' then
    raise exception 'CrediAPP: Este cliente todavía no está verificado. El administrador debe revisar su documento antes de darle un préstamo.';
  end if;

  -- Monto, interés y frecuencia.
  if new.monto_prestado is null or new.monto_prestado < 1 then
    raise exception 'CrediAPP: El monto mínimo es S/ 1';
  end if;
  if new.monto_prestado > v_monto_max + 0.001 then
    raise exception 'CrediAPP: El máximo por préstamo es S/ %', trim(to_char(v_monto_max, 'FM999999990.00'));
  end if;
  if new.tasa_interes is null or new.tasa_interes < 0 then
    raise exception 'CrediAPP: El interés no puede ser negativo';
  end if;
  if new.tasa_interes > v_tasa_max + 0.001 then
    raise exception 'CrediAPP: El interés máximo permitido es % %%', trim(to_char(v_tasa_max, 'FM999999990.##'));
  end if;
  if v_frecuencia not in ('diaria', 'semanal', 'quincenal', 'mensual') then
    raise exception 'CrediAPP: La frecuencia de pago no es válida';
  end if;

  -- Cuotas: tope por frecuencia y tope del administrador.
  v_tope := case v_frecuencia
              when 'diaria' then 60
              when 'quincenal' then 24
              when 'mensual' then 12
              else 52
            end;
  if v_cuotas_max < v_tope then v_tope := v_cuotas_max; end if;
  if new.numero_cuotas is null or new.numero_cuotas < 1 or new.numero_cuotas > v_tope then
    raise exception 'CrediAPP: Con pago % puedes poner de 1 a % cuotas', v_frecuencia, v_tope;
  end if;

  -- Fecha de emisión: entre hoy y 30 días (con un día de margen por la hora).
  if new.fecha_emision is not null then
    v_emision := (new.fecha_emision at time zone 'America/Lima')::date;
    if v_emision < v_hoy - 1 or v_emision > v_hoy + 31 then
      raise exception 'CrediAPP: La fecha de emisión debe estar entre hoy y los próximos 30 días';
    end if;
  end if;

  -- Máximo 2 préstamos vigentes por cliente.
  if (select count(*) from public.prestamos pr
       where pr.cliente_id = new.cliente_id
         and pr.estado_prestamo in ('activo', 'atrasado')) >= 2 then
    raise exception 'CrediAPP: Este cliente ya tiene 2 préstamos vigentes (el máximo). Podrás darle otro cuando termine de pagar uno.';
  end if;

  -- Ninguna cuota vencida sin pagar.
  if exists (
    select 1
      from public.cuotas cu
      join public.prestamos pr on pr.id = cu.prestamo_id
     where pr.cliente_id = new.cliente_id
       and pr.estado_prestamo in ('activo', 'atrasado')
       and cu.estado_cuota <> 'pagada'
       and cu.fecha_vencimiento < now()
  ) then
    raise exception 'CrediAPP: Ese cliente tiene una cuota vencida sin pagar. Cobra esa primero.';
  end if;

  return new;
end;
$$;

drop trigger if exists prestamos_reglas on public.prestamos;
create trigger prestamos_reglas
  before insert on public.prestamos
  for each row execute function public.reglas_prestamo_nuevo();

-- 2) Los términos de un préstamo registrado quedan fijos (solo cambia el estado).
create or replace function public.prestamo_terminos_fijos()
returns trigger
language plpgsql
set search_path = pg_catalog, public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;
  if new.usuario_id is distinct from old.usuario_id
     or new.cliente_id is distinct from old.cliente_id
     or new.monto_prestado is distinct from old.monto_prestado
     or new.tasa_interes is distinct from old.tasa_interes
     or new.numero_cuotas is distinct from old.numero_cuotas
     or new.frecuencia_pago is distinct from old.frecuencia_pago
     or new.fecha_emision is distinct from old.fecha_emision then
    raise exception 'CrediAPP: Los datos de un préstamo ya registrado no se pueden cambiar';
  end if;
  return new;
end;
$$;

drop trigger if exists prestamos_terminos_fijos on public.prestamos;
create trigger prestamos_terminos_fijos
  before update on public.prestamos
  for each row execute function public.prestamo_terminos_fijos();

-- 3) Cada cuota cuelga de un préstamo del mismo prestamista.
create or replace function public.cuota_de_prestamo_propio()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;
  if not exists (
    select 1 from public.prestamos pr
     where pr.id = new.prestamo_id and pr.usuario_id = new.usuario_id
  ) then
    raise exception 'CrediAPP: Esa cuota no pertenece a un préstamo tuyo';
  end if;
  return new;
end;
$$;

drop trigger if exists cuotas_de_prestamo_propio on public.cuotas;
create trigger cuotas_de_prestamo_propio
  before insert on public.cuotas
  for each row execute function public.cuota_de_prestamo_propio();

-- 4) Cada pago cuelga de una cuota del mismo prestamista.
create or replace function public.pago_de_cuota_propia()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;
  if not exists (
    select 1 from public.cuotas cu
     where cu.id = new.cuota_id and cu.usuario_id = new.usuario_id
  ) then
    raise exception 'CrediAPP: Ese pago no pertenece a una cuota tuya';
  end if;
  return new;
end;
$$;

drop trigger if exists pagos_de_cuota_propia on public.pagos;
create trigger pagos_de_cuota_propia
  before insert on public.pagos
  for each row execute function public.pago_de_cuota_propia();

revoke all on function public.reglas_prestamo_nuevo() from public, anon, authenticated;
revoke all on function public.prestamo_terminos_fijos() from public, anon, authenticated;
revoke all on function public.cuota_de_prestamo_propio() from public, anon, authenticated;
revoke all on function public.pago_de_cuota_propia() from public, anon, authenticated;
