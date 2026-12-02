-- ===========================================================================
-- CrediAPP · Observaciones de préstamos compartidas entre dispositivos
-- ===========================================================================
-- Ejecutar UNA vez en Supabase → SQL Editor. Se puede volver a ejecutar sin
-- problema (todo es idempotente).
--
-- Solo crea la tabla NUEVA observaciones_prestamo. La actividad del admin y
-- los parámetros ya se guardan con las funciones existentes
-- (registrar_actividad_admin, listar_actividad_admin, guardar_parametros,
-- leer_parametros), así que este script no toca esas tablas.
-- ===========================================================================

create table if not exists public.observaciones_prestamo (
  id          uuid primary key default gen_random_uuid(),
  prestamo_id uuid not null references public.prestamos (id) on delete cascade,
  usuario_id  uuid not null default auth.uid() references auth.users (id) on delete cascade,
  texto       text not null check (char_length(btrim(texto)) between 1 and 180),
  creado_en   timestamptz not null default now()
);

create index if not exists observaciones_prestamo_usuario_idx
  on public.observaciones_prestamo (usuario_id, creado_en desc);
create index if not exists observaciones_prestamo_prestamo_idx
  on public.observaciones_prestamo (prestamo_id);

-- Cada prestamista solo ve y registra observaciones de SUS préstamos.
alter table public.observaciones_prestamo enable row level security;
grant select, insert on public.observaciones_prestamo to authenticated;

drop policy if exists "observaciones: ver las propias" on public.observaciones_prestamo;
create policy "observaciones: ver las propias"
  on public.observaciones_prestamo for select to authenticated
  using (usuario_id = (select auth.uid()));

drop policy if exists "observaciones: registrar en préstamos propios" on public.observaciones_prestamo;
create policy "observaciones: registrar en préstamos propios"
  on public.observaciones_prestamo for insert to authenticated
  with check (
    usuario_id = (select auth.uid())
    and exists (
      select 1 from public.prestamos p
      where p.id = prestamo_id and p.usuario_id = (select auth.uid())
    )
  );
