-- Los préstamos y las cuotas guardan fecha y hora.
-- Pegar una vez en Supabase → SQL Editor. Se puede volver a ejecutar.
-- Las fechas que ya existen quedan a las 00:00 de Lima.

do $$
declare
  tipo_emision text;
  tipo_vencimiento text;
begin
  select data_type into tipo_emision
  from information_schema.columns
  where table_schema = 'public'
    and table_name = 'prestamos'
    and column_name = 'fecha_emision';

  if tipo_emision = 'date' then
    alter table public.prestamos
      alter column fecha_emision type timestamptz
      using (fecha_emision::timestamp at time zone 'America/Lima');
  elsif tipo_emision = 'timestamp without time zone' then
    alter table public.prestamos
      alter column fecha_emision type timestamptz
      using (fecha_emision at time zone 'America/Lima');
  end if;

  select data_type into tipo_vencimiento
  from information_schema.columns
  where table_schema = 'public'
    and table_name = 'cuotas'
    and column_name = 'fecha_vencimiento';

  if tipo_vencimiento = 'date' then
    alter table public.cuotas
      alter column fecha_vencimiento type timestamptz
      using (fecha_vencimiento::timestamp at time zone 'America/Lima');
  elsif tipo_vencimiento = 'timestamp without time zone' then
    alter table public.cuotas
      alter column fecha_vencimiento type timestamptz
      using (fecha_vencimiento at time zone 'America/Lima');
  end if;
end $$;
