-- Fechas de la próxima cuota para el administrador, y fotos del documento del cliente.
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
          upper(right(pr.id::text, 4)) as codigo,
          coalesce(cl.nombre_cliente, 'Cliente') as cliente,
          pr.frecuencia_pago as frecuencia,
          to_char(pr.fecha_emision, 'DD/MM/YYYY') as fecha,
          pr.fecha_emision,
          (
            select to_char(min(cu.fecha_vencimiento), 'DD/MM/YYYY')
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

create table if not exists public.documentos_cliente (
  id          uuid primary key default gen_random_uuid(),
  cliente_id  uuid not null references public.clientes (id) on delete cascade,
  usuario_id  uuid not null default auth.uid() references auth.users (id) on delete cascade,
  tipo        text not null check (tipo in ('dni', 'carnet')),
  contenido   text not null check (char_length(contenido) between 100 and 2000000),
  creado_en   timestamptz not null default now()
);

create index if not exists documentos_cliente_cliente_idx
  on public.documentos_cliente (cliente_id, creado_en);

alter table public.documentos_cliente enable row level security;
grant select, insert on public.documentos_cliente to authenticated;

drop policy if exists "documentos: ver los propios" on public.documentos_cliente;
create policy "documentos: ver los propios"
  on public.documentos_cliente for select to authenticated
  using (usuario_id = (select auth.uid()));

drop policy if exists "documentos: guardar en clientes propios" on public.documentos_cliente;
create policy "documentos: guardar en clientes propios"
  on public.documentos_cliente for insert to authenticated
  with check (
    usuario_id = (select auth.uid())
    and exists (
      select 1 from public.clientes c
      where c.id = cliente_id and c.usuario_id = (select auth.uid())
    )
  );
