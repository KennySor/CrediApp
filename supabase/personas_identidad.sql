-- CrediAPP: catálogo mock de identidad (similar a RENIEC) para el API Node.
-- El API usa la misma URL + publishable key que la app Flutter (Supabase REST).
-- Idempotente: se puede volver a ejecutar.

create table if not exists public.personas (
  id uuid primary key default gen_random_uuid(),
  tipo_documento text not null,
  numero_documento text not null,
  nombres text not null,
  apellido_paterno text not null,
  apellido_materno text not null,
  telefono text not null default '',
  direccion text not null default '',
  estado text not null default 'activo',
  creado_en timestamptz not null default now(),
  constraint personas_tipo_documento_check
    check (tipo_documento in ('dni', 'carnet')),
  constraint personas_estado_check
    check (estado in ('activo', 'baja')),
  constraint personas_tipo_numero_unique
    unique (tipo_documento, numero_documento)
);

-- Si la tabla ya existía sin estas columnas:
alter table public.personas
  add column if not exists telefono text not null default '';
alter table public.personas
  add column if not exists direccion text not null default '';

create index if not exists personas_tipo_numero_idx
  on public.personas (tipo_documento, numero_documento);

alter table public.personas enable row level security;

-- Lectura con la publishable key (anon). Escritura solo service_role / SQL Editor.
revoke all on table public.personas from public;
grant select on table public.personas to anon, authenticated;
grant all on table public.personas to service_role;

drop policy if exists personas_select_activo on public.personas;
create policy personas_select_activo
  on public.personas
  for select
  to anon, authenticated
  using (estado = 'activo');

-- Datos de prueba.
insert into public.personas (
  tipo_documento, numero_documento, nombres, apellido_paterno, apellido_materno,
  telefono, direccion, estado
) values
  ('dni', '12345678', 'MARIA ELENA', 'LOPEZ', 'QUISPE',
   '987654321', 'Av. Arequipa 1230, Lima', 'activo'),
  ('dni', '87654321', 'JUAN CARLOS', 'PEREZ', 'GOMEZ',
   '912345678', 'Jr. Cusco 450, Lima', 'activo'),
  ('dni', '45678912', 'ANA ROSA', 'TORRES', 'HUAMAN',
   '998877665', 'Calle Los Olivos 88, San Juan de Lurigancho', 'activo'),
  ('dni', '71234567', 'LUIS ALBERTO', 'RAMIREZ', 'SALAS',
   '955443322', 'Av. Brasil 210, Magdalena', 'activo'),
  ('dni', '48151623', 'PEDRO JOSE', 'CASTRO', 'DIAZ',
   '900111222', 'Av. Colonial 15, Callao', 'baja'),
  ('carnet', '001234567', 'SOFIA', 'MARTINEZ', 'RUIZ',
   '977665544', 'Av. Javier Prado 1500, San Isidro', 'activo')
on conflict (tipo_documento, numero_documento) do update set
  nombres = excluded.nombres,
  apellido_paterno = excluded.apellido_paterno,
  apellido_materno = excluded.apellido_materno,
  telefono = excluded.telefono,
  direccion = excluded.direccion,
  estado = excluded.estado;
