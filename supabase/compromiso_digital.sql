-- Respaldo del compromiso firmado con el dedo en el teléfono.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

create table if not exists public.compromisos_prestamo (
  id          uuid primary key default gen_random_uuid(),
  prestamo_id uuid not null references public.prestamos (id) on delete cascade,
  usuario_id  uuid not null default auth.uid() references auth.users (id) on delete cascade,
  texto       text not null check (char_length(texto) between 20 and 8000),
  firma       text not null check (char_length(firma) between 100 and 2000000),
  firmado_en  timestamptz not null default now()
);

create index if not exists compromisos_prestamo_idx
  on public.compromisos_prestamo (prestamo_id, firmado_en desc);

alter table public.compromisos_prestamo enable row level security;
grant select, insert on public.compromisos_prestamo to authenticated;

drop policy if exists "compromisos: ver los propios" on public.compromisos_prestamo;
create policy "compromisos: ver los propios"
  on public.compromisos_prestamo for select to authenticated
  using (usuario_id = (select auth.uid()));

drop policy if exists "compromisos: guardar en prestamos propios" on public.compromisos_prestamo;
create policy "compromisos: guardar en prestamos propios"
  on public.compromisos_prestamo for insert to authenticated
  with check (
    usuario_id = (select auth.uid())
    and exists (
      select 1 from public.prestamos p
      where p.id = prestamo_id and p.usuario_id = (select auth.uid())
    )
  );
