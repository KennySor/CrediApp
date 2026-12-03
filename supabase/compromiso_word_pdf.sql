-- El compromiso acepta la firma en el teléfono y, si lo imprimen, el PDF.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.

alter table public.compromisos_prestamo
  add column if not exists archivo_pdf text;

alter table public.compromisos_prestamo
  alter column firma drop not null;

do $$
declare
  r record;
begin
  for r in
    select con.conname
    from pg_constraint con
    where con.conrelid = 'public.compromisos_prestamo'::regclass
      and con.contype = 'c'
      and pg_get_constraintdef(con.oid) ilike '%firma%'
      and pg_get_constraintdef(con.oid) not ilike '%archivo_pdf%'
  loop
    execute format('alter table public.compromisos_prestamo drop constraint %I', r.conname);
  end loop;
end $$;

alter table public.compromisos_prestamo
  drop constraint if exists compromisos_prestamo_firma_check;
alter table public.compromisos_prestamo
  add constraint compromisos_prestamo_firma_check
  check (firma is null or char_length(firma) between 100 and 2000000);

alter table public.compromisos_prestamo
  drop constraint if exists compromisos_prestamo_archivo_pdf_check;
alter table public.compromisos_prestamo
  add constraint compromisos_prestamo_archivo_pdf_check
  check (archivo_pdf is null or char_length(archivo_pdf) between 100 and 2000000);

alter table public.compromisos_prestamo
  drop constraint if exists compromisos_prestamo_tiene_respaldo;
alter table public.compromisos_prestamo
  add constraint compromisos_prestamo_tiene_respaldo
  check (firma is not null or archivo_pdf is not null);
