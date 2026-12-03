-- Reglas del cuaderno para todos los prestamistas, y el historial del admin.
-- Ejecutar una vez en el SQL Editor de Supabase.
-- No modifica es_administrador(): usa la función que ya está en el proyecto.

create table if not exists public.parametros_sistema (
  id integer primary key,
  datos jsonb not null,
  actualizado_en timestamptz not null default now(),
  constraint parametros_sistema_unica check (id = 1)
);

create table if not exists public.actividad_admin (
  id bigint generated always as identity primary key,
  accion text not null,
  tipo text not null,
  fecha text not null,
  hora text not null,
  creado_en timestamptz not null default now()
);

alter table public.parametros_sistema enable row level security;
alter table public.actividad_admin enable row level security;

create or replace function public.leer_parametros()
returns json
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  select datos into v from public.parametros_sistema where id = 1;
  return coalesce(v, '{}'::jsonb);
end;
$$;

create or replace function public.guardar_parametros(p_datos json)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso';
  end if;
  insert into public.parametros_sistema (id, datos)
  values (1, p_datos::jsonb)
  on conflict (id) do update
    set datos = excluded.datos,
        actualizado_en = now();
end;
$$;

create or replace function public.registrar_actividad_admin(
  p_accion text,
  p_tipo text,
  p_fecha text,
  p_hora text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso';
  end if;
  insert into public.actividad_admin (accion, tipo, fecha, hora)
  values (left(coalesce(p_accion, ''), 240), coalesce(p_tipo, 'cuenta'), coalesce(p_fecha, ''), coalesce(p_hora, ''));
end;
$$;

create or replace function public.listar_actividad_admin()
returns json
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso';
  end if;
  return coalesce((
    select json_agg(fila)
    from (
      select accion, tipo, fecha, hora
      from public.actividad_admin
      order by creado_en desc
      limit 100
    ) fila
  ), '[]'::json);
end;
$$;

revoke all on function public.leer_parametros() from public;
revoke all on function public.guardar_parametros(json) from public;
revoke all on function public.registrar_actividad_admin(text, text, text, text) from public;
revoke all on function public.listar_actividad_admin() from public;

grant execute on function public.leer_parametros() to anon, authenticated;
grant execute on function public.guardar_parametros(json) to authenticated;
grant execute on function public.registrar_actividad_admin(text, text, text, text) to authenticated;
grant execute on function public.listar_actividad_admin() to authenticated;
