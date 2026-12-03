-- El administrador abre las capturas de pago (Yape u otra foto) de un préstamo.
-- Solo AGREGA una función nueva; no toca es_administrador() ni otras funciones.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

create or replace function public.comprobantes_admin(p_prestamo_id uuid)
returns json
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $$
begin
  if not public.es_administrador() then
    raise exception 'No tienes permiso para ver estas fotos';
  end if;

  return coalesce((
    select json_agg(
      json_build_object(
        'id', c.id::text,
        'cuota_numero', cu.numero_cuota,
        'fecha', to_char(c.creado_en at time zone 'America/Lima', 'DD/MM/YYYY HH24:MI'),
        'contenido', c.contenido
      )
      order by c.creado_en
    )
    from public.comprobantes_pago c
    left join public.cuotas cu on cu.id = c.cuota_id
    where c.prestamo_id = p_prestamo_id
  ), '[]'::json);
end;
$$;

revoke all on function public.comprobantes_admin(uuid) from public, anon;
grant execute on function public.comprobantes_admin(uuid) to authenticated;
