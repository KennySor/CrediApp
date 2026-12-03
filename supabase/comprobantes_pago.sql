-- Fotos del pago: la captura de Yape al entregar el préstamo o al cobrar una cuota.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

create table if not exists public.comprobantes_pago (
  id          uuid primary key default gen_random_uuid(),
  prestamo_id uuid not null references public.prestamos (id) on delete cascade,
  cuota_id    uuid references public.cuotas (id) on delete cascade,
  usuario_id  uuid not null default auth.uid() references auth.users (id) on delete cascade,
  contenido   text not null check (char_length(contenido) between 100 and 2000000),
  creado_en   timestamptz not null default now()
);

create index if not exists comprobantes_pago_prestamo_idx
  on public.comprobantes_pago (prestamo_id, creado_en);

alter table public.comprobantes_pago enable row level security;
grant select, insert on public.comprobantes_pago to authenticated;

drop policy if exists "comprobantes: ver los propios" on public.comprobantes_pago;
create policy "comprobantes: ver los propios"
  on public.comprobantes_pago for select to authenticated
  using (usuario_id = (select auth.uid()));

drop policy if exists "comprobantes: guardar en prestamos propios" on public.comprobantes_pago;
create policy "comprobantes: guardar en prestamos propios"
  on public.comprobantes_pago for insert to authenticated
  with check (
    usuario_id = (select auth.uid())
    and exists (
      select 1 from public.prestamos p
      where p.id = prestamo_id and p.usuario_id = (select auth.uid())
    )
    and (
      cuota_id is null
      or exists (
        select 1 from public.cuotas c
        where c.id = cuota_id
          and c.prestamo_id = prestamo_id
          and c.usuario_id = (select auth.uid())
      )
    )
  );
