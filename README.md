# CrediAPP

Aplicación móvil Flutter para el **Sistema de Gestión y Control de Préstamos (SGCP / STCP)**.

Prototipo funcional basado en las pantallas del Avance de Proyecto Final 2 (Grupo 2 - UTP).

## Qué incluye

- Login, crear cuenta y recuperar contraseña
- Menú principal / cartera
- Clientes, historial y estado de préstamos
- Préstamos, cronograma, detalle y observaciones
- Registro de pagos, cuotas por cobrar e historial
- Recordatorios y notificaciones
- Cobros por periodo y resumen general
- Perfil y cierre de sesión

Los datos son locales en memoria (demo académica, sin backend).

## Requisitos

- Flutter SDK 3.x
- Android SDK (para APK) o Chrome (para vista web)

## Cómo ejecutar

```bash
cd crediapp
flutter pub get
flutter run
```

En Chrome:

```bash
flutter run -d chrome
```

## Generar APK

```bash
flutter build apk --release
```

El APK queda en:

`build/app/outputs/flutter-apk/app-release.apk`

## Demo

- Correo: `rosa.delgado@prestamosya.pe`
- Contraseña: cualquiera (ej. `12345678`)

## Estructura principal

```text
lib/
  main.dart         # entrada de la app
  theme.dart        # colores y tema CrediAPP
  data.dart         # modelos y datos demo
  widgets.dart      # componentes reutilizables
  screens.dart      # pantallas del prototipo
  auth_service.dart # Control TDD (reglas RF001/RF002/RF003)
test/
  auth_service_test.dart  # CP del Excel (Arrange-Act-Assert)
```

## TDD (como el ejemplo de la profesora)

Misma idea que `tdd-cajero/flutter-dart`:

1. **Service (Control)** = reglas de negocio
2. **Repository (DAO)** = acceso a datos
3. **FakeRepository** = falso en memoria (solo tests)
4. Cada test ≈ filas del Excel `Casos_de_Prueba_RF001_RF050...`

### Archivos TDD

```text
lib/
  auth_service.dart
  tdd/
    tdd_common.dart
    recuperacion_service.dart   # RF004-RF005
    cliente_service.dart        # RF006-RF011
    prestamo_service.dart       # RF012-RF024 + RF049-RF050
    pago_service.dart           # RF025-RF037
    recordatorio_service.dart   # RF038-RF043
    panel_service.dart          # RF044-RF048
test/
  auth_service_test.dart
  tdd/all_rf_tdd_test.dart
```

Correr todos los tests TDD:

```bash
flutter test test/auth_service_test.dart test/tdd/all_rf_tdd_test.dart
```

## Curso

Universidad Tecnológica del Perú  
Curso Integrador I: Sistemas - Software  
Grupo 2

## Rol administrador

Archivos:

```text
lib/
  acceso.dart         # al iniciar sesión decide: admin, prestamista o suspendido
  admin_data.dart     # modelos, AdminApi (Supabase) y AdminStore
  admin_screens.dart  # interfaz del admin
test/
  admin_store_test.dart  # tests con FakeAdminApi
```

### Requisito: script SQL en Supabase

Ejecutar `CrediAPP-admin-adaptado-v2.sql` en el SQL Editor de Supabase. La app usa sus funciones:

| Función SQL | Dónde se usa |
|---|---|
| `mi_estado_cuenta()` | Login: bloquea cuentas suspendidas |
| `registrar_ficha_prestamista()` | Login: crea la ficha de prestamistas nuevos |
| `listar_prestamistas()` | Panel, Usuarios y Reportes |
| `detalle_prestamista()` | Detalle de un prestamista |
| `cambiar_estado_prestamista()` | Suspender / reactivar |

### Cuenta de administrador

El admin es **`administrador@crediapp.pe`** (lo define `es_administrador()` en el SQL y
`correoAdministrador` en `admin_data.dart`; si se cambia, cambiar en ambos).
Crearla en Supabase: Authentication > Users > Add user, marcando *Auto Confirm User*.

### Pantallas del admin

- **Panel**: prestamistas activos, clientes, monto colocado, cuotas vencidas, alertas.
- **Usuarios**: buscar/filtrar prestamistas, ver su cartera y préstamos, suspender o
  reactivar, enviar enlace de recuperación de contraseña.
- **Reportes**: estado de prestamistas, monto colocado y cuotas vencidas por prestamista.
- **Actividad**: acciones del admin en la sesión (no se guardan en Supabase).
- **Perfil**: parámetros del sistema (vista previa, no se aplican aún), seguridad, salir.
