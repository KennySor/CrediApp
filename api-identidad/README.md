# API de identidad (mock RENIEC)

Servicio Node para CrediAPP. Consulta personas por **tipo** y **número** de documento
usando la tabla `public.personas` vía **GET REST** de Supabase (publishable key,
igual que la app Flutter; sin WebSocket/Realtime). Protegido además con API key
propia (`x-api-key`).

No es RENIEC real: es un simulador para desarrollo y demo.

## Requisitos

1. Ejecutar en Supabase SQL Editor el script `../supabase/personas_identidad.sql`
   (incluye política RLS de solo lectura de filas `activo`).
2. Node 18+.

## Configuración

```bash
cp .env.example .env
```

Variables (ya vienen con los valores de la app):

- `PORT` — puerto local (por defecto `3001`)
- `SUPABASE_URL` / `SUPABASE_KEY` — mismas que en `lib/supabase_auth_service.dart`
- `API_KEY` — clave que deben enviar los clientes en `x-api-key`

Si no defines `SUPABASE_*`, el código usa esos mismos valores por defecto.

## Ejecutar

```bash
npm install
npm run dev
```

Health check (sin API key):

```bash
curl http://localhost:3001/health
```

Consultar identidad:

```bash
curl -H "x-api-key: sb_publishable_7krO34CKxmKQxdYeQwtbxQ_DOnd1xrG" "http://localhost:3001/api/v1/identidad?tipo=dni&numero=12345678"
```

## Respuestas

| Código | Caso |
|---|---|
| 200 | Persona activa encontrada |
| 400 | Tipo o número inválido |
| 401 | API key ausente o incorrecta |
| 404 | No hay persona activa con ese documento |
| 503 | Error de Supabase / red |

## Datos de prueba (seed)

| Tipo | Número | Nombre | Teléfono |
|---|---|---|---|
| dni | 12345678 | MARIA ELENA LOPEZ QUISPE | 987654321 |
| dni | 87654321 | JUAN CARLOS PEREZ GOMEZ | 912345678 |
| dni | 45678912 | ANA ROSA TORRES HUAMAN | 998877665 |
| dni | 71234567 | LUIS ALBERTO RAMIREZ SALAS | 955443322 |
| carnet | 001234567 | SOFIA MARTINEZ RUIZ | 977665544 |
| dni | 48151623 | PEDRO JOSE CASTRO DIAZ (`baja`) | 900111222 |
