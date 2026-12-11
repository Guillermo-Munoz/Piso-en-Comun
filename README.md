<p align="center"><img src="docs/readme/banner.png" alt="Piso en Común en un portátil y en un móvil: la pantalla de bienvenida y el resumen de gastos" width="100%"></p>

# Piso en Común

Aplicación móvil en Flutter para organizar la convivencia en un piso compartido: agenda compartida en tiempo real, gastos con reparto y balance, y documentos privados. El backend es un proyecto de Supabase en la nube (Auth, PostgreSQL, Storage y Realtime).

## Contenido

1. [Funcionalidades](#funcionalidades)
2. [Puesta en marcha](#puesta-en-marcha)
3. [Datos y cuentas de demostración](#datos-y-cuentas-de-demostración)
4. [Pruebas](#pruebas)
5. [Arquitectura](#arquitectura)
6. [Modelo de datos](#modelo-de-datos)
7. [Permisos](#permisos)
8. [Integridad y operaciones atómicas](#integridad-y-operaciones-atómicas)
9. [Sincronización de la agenda](#sincronización-de-la-agenda)
10. [Documentos privados](#documentos-privados)
11. [Fotos: portada del piso, averías y perfil](#fotos-portada-del-piso-averías-y-perfil)
12. [Extras de pago con Stripe](#extras-de-pago-con-stripe)
13. [Facturas](#facturas)
14. [Panel de administración](#panel-de-administración)
15. [Idiomas](#idiomas)
16. [Publicar en Google Play](#publicar-en-google-play)
17. [Decisiones y limitaciones conocidas](#decisiones-y-limitaciones-conocidas)
18. [Guion de la demostración](#guion-de-la-demostración)

## Funcionalidades

- **Cuenta:** registro con confirmación de correo, inicio y cierre de sesión, recuperación de contraseña con un código enviado por correo y perfil con nombre visible y foto. La foto se reduce en el móvil, se guarda en un bucket privado y solo la ven los compañeros de piso, dentro del círculo de color de cada miembro. Si la sesión caduca, la app lo explica y lleva al inicio de sesión. Al cerrar sesión no queda ningún dato de la cuenta anterior. Desde el perfil se puede eliminar la cuenta (ver [Eliminar la cuenta](#eliminar-la-cuenta)). Con «Continuar con Google», en la bienvenida y en el inicio de sesión, se entra o se crea la cuenta en dos toques, sin contraseña ni correo de confirmación, y el perfil toma el nombre de la cuenta de Google (ver [Entrar con Google](#entrar-con-google)).
- **Mis pisos:** pisos o periodos ordenados por fecha de inicio, los archivados en una sección propia, y tarjetas con la foto de portada, nombre, dirección, fechas y rol.
- **Pisos:** creación, edición, archivado y reactivación, que solo puede hacer el propietario.
- **Invitaciones:** código de un solo uso válido 7 días y ligado al correo invitado. El propietario ve el estado de cada invitación, revoca las pendientes y cambia roles. Al crearla, el código también se envía por correo a la dirección invitada (con Resend, desde el dominio del autor del proyecto); si el envío falla, el código sigue en pantalla para compartirlo a mano. Cada invitación se envía por correo una sola vez y cada cuenta envía como mucho 20 correos en 24 horas (`claim_invitation_email`), para que nadie gaste la cuota de Resend repitiendo la llamada. Como ampliación sobre el enunciado, para invitar a alguien que está al lado el propietario puede generar en su lugar un **QR**: no pide correo, sirve una sola vez para cualquier cuenta confirmada y caduca en 1 minuto (lo decide el servidor). La pantalla muestra la cuenta atrás y, al llegar a cero, apaga el QR y ofrece «Generar otro QR»; cada QR nuevo revoca el anterior del piso. Mientras el QR está en pantalla, la app comprueba cada 2 segundos si alguien lo ha usado y, en cuanto pasa, vuelve sola a la pantalla del piso. El invitado lo escanea en «Unirme a un piso» → QR, con la cámara (en Android e iOS; en web y Windows se entra solo con el código del correo). Un QR que no sea de una invitación no se envía al servidor.
- **Agenda:** actividades agrupadas por día y hora, con filtro por categoría y día. Se actualiza en vivo entre dispositivos y se vuelve a leer al reconectar o al volver a la app.
- **Gastos:** reparto a partes iguales (los céntimos sobrantes van en orden de selección) o por importes, filtros por categoría y por pagador, y resumen con «Debe recibir», «Debe aportar» y «Al día».
- **Gastos recurrentes (ampliación):** el propietario guarda plantillas mensuales (alquiler, internet, etc.) con importe, pagador, reparto y día del mes. En «Generar gastos del mes» revisa cada gasto antes de crearlo, puede desmarcar plantillas y ajustar el importe de ese mes sin cambiar la plantilla. Con reparto personalizado, al ajustar el importe se edita también la parte de cada persona, y solo deja generar cuando la suma coincide. Si dos peticiones generan el mismo mes a la vez, se crea un solo gasto por plantilla. Los gastos generados son gastos normales: aparecen en la lista, en el resumen y en el cierre del periodo.
- **Cierre del periodo:** en un piso archivado, un resumen de solo lectura con el total gastado, el número de gastos, los saldos finales y las transferencias que dejan a todos en paz («Ana paga 42,00 € a Paula»). Se calcula a partir de los gastos: como el piso archivado no admite cambios, el resultado no varía. Propone como mucho una transferencia menos que miembros, y los saldos suman 0,00 €. Con «Compartir en PDF» genera un documento A4 con el mismo resumen y lo envía por cualquier aplicación del móvil (WhatsApp, correo, Archivos). Es un extra de pago.
- **Estadísticas de gastos:** una tercera pestaña en «Gastos» con el total, un gráfico de barras del gasto por mes (los meses sin gastos aparecen a cero y al tocar una barra se ve el importe), el gasto por categoría de mayor a menor y lo que ha pagado cada miembro, con su color y su foto. Se calcula en la app a partir de los gastos que el miembro ya puede leer.
- **Exportación de gastos a CSV (ampliación del enunciado):** el botón de descarga de «Gastos» genera un CSV con cada gasto (fecha, concepto, categoría, importe, pagador, modalidad de reparto y lo que le corresponde a cada participante) y, debajo, el resumen de saldos con su total a cero. Lo puede exportar cualquier miembro, incluido un lector, porque solo contiene lo que ya puede ver. En español usa `;` como separador y coma decimal, para que Excel lo abra en columnas; en inglés, `,` y punto decimal. Lleva BOM UTF-8 para que se vean bien las tildes y se guarda como `gastos-<piso>.csv` con el diálogo de guardar del sistema (en la web, como descarga).
- **Extras de pago:** 30 días de prueba gratis y después 1 € al mes con Stripe, en modo de prueba. Solo desbloquea los extras (hoy, el cierre del periodo); todo lo que pide el enunciado, y también los gastos recurrentes, las fotos, las averías y las animaciones, sigue siendo gratis. En el perfil, «Qué incluyen los Extras» separa lo incluido de lo que viene «Próximamente». Ver [Extras de pago con Stripe](#extras-de-pago-con-stripe).
- **Facturas:** cada cobro de la suscripción genera una factura de Stripe (numeración correlativa y PDF). El usuario las ve en «Perfil › Mis facturas», las descarga en PDF y las recibe por correo al pagarse. Una factura emitida no se puede borrar ni cambiar (ver [Facturas](#facturas)).
- **Panel de administración:** una entrada propia, solo para la cuenta de administración, con estadísticas, usuarios, pisos, facturas y un registro de actividad. Desde ahí se bloquea, desbloquea o elimina una cuenta y se archiva, reabre o elimina un piso (ver [Panel de administración](#panel-de-administración)).
- **Portátil y tablet:** en ventanas anchas la bienvenida, «Mis pisos» (en cuadrícula), la ficha del piso (en dos columnas) y el resto de pantallas se reorganizan en lugar de estirarse; en el móvil se ven igual que siempre.
- **Idiomas:** la app entera está en español y en inglés. Se elige en la bienvenida (botón con el globo y el idioma actual) o en «Perfil › Idioma»; el cambio es inmediato y se recuerda en el dispositivo. Las fechas y los importes siguen el idioma (ver [Idiomas](#idiomas)).
- **Documentos:** PDF, JPEG o PNG de hasta 10 MB en un bucket privado, con barra de progreso, reintento y enlaces de descarga firmados que caducan en 60 segundos.
- **Portada y averías:** el propietario pone una foto de portada a cada piso, y los miembros avisan de averías con una foto opcional, las marcan como arregladas y programan la visita del técnico (ver [Fotos](#fotos-portada-del-piso-averías-y-perfil)).
- **Splash y animaciones:** al abrir la app en frío, la pantalla de carga nativa de Android da paso a una animación de unos 1,3 s mientras la app se carga debajo: el icono se encoge mientras aparece el brillo de la paleta, las cuatro bolas P·E·C·€ llegan desde los bordes y se juntan en el centro (el € aterriza el último con un pequeño rebote), aparece «Piso en Común» y todo se funde con la app. Solo se reproduce en un arranque en frío, usa la paleta y el tema que eligió cada usuario, y un toque la salta. Con «Quitar animaciones» activado en el sistema se reduce a un fundido corto. En el resto de la app, las listas entran escalonadas, los importes cuentan hasta su nuevo valor y el balance y las actividades de la agenda «saltan» cuando cambian, también cuando el cambio lo hace otro miembro. Cada pantalla entra con una transición, y la foto del piso viaja de su tarjeta en «Mis pisos» a la ficha del piso. Con «Quitar animaciones», todo aparece directamente.

## Puesta en marcha

Requisitos: Flutter 3.47 o superior (Dart 3.13); Node.js 20 o superior, solo para la CLI de Supabase, que está fijada en `package.json`; y una cuenta en [supabase.com](https://supabase.com). No hace falta Docker.

1. **Dependencias.**

   ```bash
   flutter pub get
   npm install
   ```

2. **Proyecto de Supabase.** Crear el proyecto en el panel y vincularlo al repositorio:

   ```bash
   npx supabase login
   npx supabase link --project-ref <project-ref>
   ```

3. **Migraciones.** Crean desde cero tablas, restricciones, funciones, políticas, el bucket y sus permisos:

   ```bash
   npx supabase db push --remote
   ```

   La CLI apunta a una base local por defecto: sin `--remote` intenta conectarse a `127.0.0.1` y falla.

4. **Auth**, en el panel (*Authentication*):
   - Mantener activada la confirmación de correo (*Sign In / Providers › Email › Confirm email*). Las invitaciones se validan contra un correo verificado.
   - En *Emails › Reset Password*, incluir el código en la plantilla, por ejemplo `<p>Tu código: {{ .Token }}</p>`. La app recupera la contraseña con ese código, sin enlaces profundos.

5. **Configuración de la app.** Copiar `env/dev.example.json` a `env/dev.json` y completar la URL del proyecto y su **clave publicable** (*Project Settings › API Keys*). `env/dev.json` está en `.gitignore`. Las claves secretas nunca van en la app ni en el repositorio. `GOOGLE_WEB_CLIENT_ID` es opcional: vacío, la app no muestra «Continuar con Google».

   **Entrega:** el archivo de configuración del proyecto entregado (`env/profesor.json`, con la URL y la clave publicable del proyecto del profesor) no está en el repositorio: se envía por correo. Basta con copiarlo en la carpeta `env/` y arrancar con `--dart-define-from-file=env/profesor.json`.

6. **Datos de demostración:** ver la sección siguiente.

7. **Arrancar la app.**

   ```bash
   flutter run --dart-define-from-file=env/dev.json
   ```

## Datos y cuentas de demostración

Los datos están en [`supabase/demo_data.sql`](supabase/demo_data.sql). Se puede ejecutar varias veces: lo que ya existe se salta. Hay dos formas de cargarlo:

- Pegar el archivo en el **editor SQL** del panel de Supabase y pulsar *Run*. Se ejecuta como administrador, así que no hace falta ninguna clave.
- Desde la terminal: `npx supabase db query --remote --file supabase/demo_data.sql`.

El script crea las cuentas ya confirmadas, con contraseña, en `auth.users` y `auth.identities`. El perfil de cada una lo crea el trigger de registro.

Contraseña de todas las cuentas: `Piso2026` (los scripts de abajo la restablecen).

| Cuenta | Piso Lavapiés (demo) | Verano en Cádiz (Ana) |
| :--- | :--- | :--- |
| `paula.demo@example.com` | propietaria | — |
| `ana.demo@example.com` | editora | propietaria |
| `marcos.demo@example.com` | lector | — |
| `lucia.demo@example.com` | — | — |

El piso compartido trae una agenda con limpieza, compra y reunión, y dos gastos. Los documentos se suben durante la demo, porque un archivo no se puede crear desde SQL. Uno de los gastos lo registró Ana pero lo pagó Marcos, que es lector. Lucía no pertenece a ningún piso: sirve para mostrar que una cuenta ajena no puede abrir los documentos.

Esta tabla describe un proyecto recién preparado con `demo_data.sql`. Si después se cargan los datos completos de la sección siguiente, «Piso Lavapiés» desaparece y Paula queda con los cuatro pisos de la exposición; las cuentas de Ana, Marcos y Lucía se mantienen y siguen sirviendo para el guion de la demostración, en el que Paula crea un piso nuevo.

El correo integrado de Supabase está pensado para pruebas y envía muy pocos mensajes por hora. Las cuentas de demostración ya están confirmadas y no necesitan correo.

### Datos completos para la exposición

Para que la app se vea con uso real, Paula tiene cuatro pisos, cada uno con 4 o 5 compañeros distintos (`companero1@example.com` … `companero18@example.com`), con agenda, gastos de varios meses, gastos recurrentes, averías con foto, documentos, portadas y fotos de perfil. Las fotos son de Wikimedia Commons con licencia CC0.

Además hay otros 18 pisos sin Paula, con 76 cuentas más (`companero19` … `companero94`), en grupos de 2 a 8 personas (la mayoría de 3, 4 y 5) y con los mismos tipos de datos. Con las cuentas de Ana, Marcos y Lucía, el administrador y la del autor, el proyecto tiene **100 usuarios**, así que el panel de administración y sus listas se ven con volumen real. Paula no ve esos pisos: su demostración sigue siendo la de sus cuatro.

1. Pegar [`supabase/rich_data_accounts.sql`](supabase/rich_data_accounts.sql) en el editor SQL. Crea las cuentas (o les restablece la contraseña `Piso2026`) y quita el antiguo «Piso Lavapiés».
2. `node scripts/seed/seed.mjs --env env/profesor.json` llena los pisos entrando con cada cuenta por la API de la app (RPC, RLS y almacenamiento), igual que la app. Con `--dry-run` solo muestra el plan. Se puede repetir: un piso que ya tiene portada se salta.
3. Facturas de prueba (opcional): con la clave secreta **de prueba** de Stripe en `STRIPE_SECRET_KEY`, `node scripts/seed/demo-invoices.mjs` da de alta la suscripción de Paula y de los compañeros 1 a 4 con la tarjeta de prueba, así Stripe emite una factura pagada de 1 € para cada uno. `--end-trials` termina además una prueba gratis en curso. El script rechaza cualquier clave que no sea de prueba.

| Cuenta | Para qué sirve |
| :--- | :--- |
| `paula.demo@example.com` | Cuatro pisos: Malasaña (propietaria), Ruzafa (editora), Oviedo (archivado) y Tarifa (próximo) |
| `companero1@example.com` … `companero18@example.com` | Compañeros de esos pisos; Compañero 6 es el propietario de Ruzafa |
| `companero19@example.com` … `companero94@example.com` | Los 18 pisos de otras personas (Barcelona, Sevilla, Granada, Bilbao…), sin Paula, de 2 a 8 personas cada uno; el primero de cada grupo es el propietario |
| `ana.demo@example.com`, `marcos.demo@example.com`, `lucia.demo@example.com` | Las cuentas del guion de la demostración |
| `admin@example.com` | Panel de administración. Su contraseña no está en el repositorio: la entrega el autor |

## Pruebas

```bash
flutter test                                  # 517 pruebas de Dart y de widgets
npx supabase test db --remote                 # 430 comprobaciones pgTAP contra el proyecto vinculado
npx deno test --node-modules-dir=none supabase/functions/_shared/  # reglas de las Edge Functions (Stripe y correo)
dart run tool/check_concurrent_accept.dart    # criterio 3 contra la nube (requiere los datos de demostración)
dart run tool/check_concurrent_generate.dart  # gastos recurrentes: dos generaciones simultáneas del mismo mes
flutter test integration_test/admin_demo_test.dart -d <dispositivo> --dart-define-from-file=env/profesor.json "--dart-define=ADMIN_PASSWORD=<contraseña>"
                                              # recorrido del panel de administración y de las facturas en un dispositivo real
```

Los dos scripts de `tool/` leen la URL y la clave publicable de `env/dev.json`, o de las variables de entorno `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` si están definidas. `check_concurrent_generate.dart` crea una plantilla temporal en el piso de demostración, genera un mes lejano (2030-01) desde dos sesiones a la vez y lo borra todo al terminar.

Las pruebas pgTAP se ejecutan dentro de una transacción que se deshace al terminar, así que no dejan datos. Con la CLI, `test db --remote` pide confirmación.

| Criterio de aceptación | Dónde se comprueba |
| :--- | :--- |
| 1. Paula crea el piso y queda como propietaria | `supabase/tests/database/020_flats_test.sql` |
| 2. Un código para Ana usado por Marcos se rechaza y sigue disponible | `030_invitations_test.sql` |
| 3. Ana acepta desde dos dispositivos a la vez: una sola membresía | `030_invitations_test.sql` (repetición) y `tool/check_concurrent_accept.dart` (concurrencia real) |
| 4 y 5. Cambios de Ana visibles sin recargar | `test/features/agenda/presentation/agenda_screen_test.dart` y demo con dos sesiones |
| 6. Un lector que actualiza directamente es rechazado | `040_activities_test.sql` |
| 7. 10,00 € entre tres → 3,34 / 3,33 / 3,33 | `test/features/expenses/domain/split_test.dart` y `050_expenses_test.sql` |
| 8. 20,00 € repartidos como 19,99 € → rechazo sin registros parciales | `split_test.dart` y `050_expenses_test.sql` |
| 9. Ejemplo de 114 € → +72 / −42 / −30 | `balance_test.dart`, `050_expenses_test.sql` y `expense_screens_test.dart` |
| 10. Una cuenta ajena no descarga un archivo aunque conozca la ruta | `060_documents_test.sql` |
| 11. Piso archivado con un formulario abierto → mensaje y agenda intacta | `040_activities_test.sql` y `activity_form_screen_test.dart` |
| Ampliación: cierre del periodo, con transferencias que dejan los saldos a cero al céntimo | `test/features/expenses/domain/settlement_test.dart` y `closing_screen_test.dart` |
| Ampliación: dos solicitudes simultáneas para generar el mismo mes producen un solo gasto por plantilla | `055_recurring_expenses_test.sql` (repetición) y `tool/check_concurrent_generate.dart` (concurrencia real) |
| Ampliación: ajustar la factura de diciembre conserva el importe configurado para enero | `055_recurring_expenses_test.sql`, `month_plan_test.dart` y `recurring_screens_test.dart` |
| Ampliación: estadísticas por mes (con los meses vacíos a cero), por categoría y por pagador | `test/features/expenses/domain/expense_stats_test.dart` y `expense_screens_test.dart` |
| Ampliación: el CSV de gastos lleva cada gasto con sus participantes y el resumen de saldos con total a cero; separador y decimales según el idioma | `expenses_csv_test.dart` y `expense_screens_test.dart` |
| Ampliación: el PDF del cierre lleva el mismo resumen que la pantalla y se comparte con un nombre de archivo limpio | `closing_report_test.dart` y `closing_screen_test.dart` |
| Ampliación: entrar con Google envía el ID token a Supabase; cerrar el selector no es un error; sin cliente de Google no hay botón | `supabase_auth_repository_google_test.dart`, `welcome_screen_test.dart` y `login_screen_test.dart` |
| Ampliación: una cuenta de Google recibe su nombre en el perfil, no la parte del correo | `011_profile_names_from_google_test.sql` |

`test/app/responsive_forms_test.dart` abre los formularios principales en un móvil de 320×568 con el teclado abierto y en una tablet.

## Arquitectura

```
lib/
  app/                 MaterialApp, rutas (go_router) y redirección según la sesión
  core/                configuración, errores y mensajes, formato de fechas e importes, widgets comunes
  features/<función>/
    domain/            Dart puro: reglas (reparto, saldos, permisos, validaciones)
    data/              acceso a Supabase
    presentation/      pantallas y providers (Riverpod)
supabase/
  migrations/          esquema, restricciones, funciones y políticas, versionados
  tests/database/      pruebas pgTAP
  functions/           Edge Functions de Stripe y del correo de invitaciones (Deno)
tool/                  comprobación de concurrencia contra la nube
```

- **Estado:** Riverpod. Cada provider con datos de una cuenta depende del usuario actual, así que al cambiar de cuenta o cerrar sesión se reconstruye y no queda nada de la anterior.
- **Pantallas:** todas las que cargan datos distinguen carga, vacío, error (con «Reintentar» o «Volver a iniciar sesión») y datos que no se pudieron actualizar, que siguen visibles con un aviso. Además de la agenda, Mis pisos, la portada del piso, los gastos y los documentos reintentan solos tras un error de conexión y avisan con «Conexión recuperada» cuando los datos vuelven a cargar; también se recargan al volver a la app.
- **Doble envío:** los botones se desactivan mientras envían, y la app genera el identificador de pisos, actividades, gastos y documentos antes de enviarlos. Un reintento repite el mismo identificador y no crea un duplicado.

## Modelo de datos

```mermaid
erDiagram
  profiles ||--o{ flat_members : "es miembro"
  flats ||--o{ flat_members : tiene
  flats ||--o{ flat_invitations : tiene
  flats ||--o{ activities : tiene
  flats ||--o{ expenses : tiene
  flats ||--o{ flat_documents : tiene
  flats ||--o{ flat_issues : tiene
  expenses ||--|{ expense_splits : "se reparte en"
  flat_members ||--o{ expenses : "paga (flat_id, paid_by)"
  flat_members ||--o{ expense_splits : "participa (flat_id, user_id)"
  flats ||--o{ expense_templates : tiene
  expense_templates ||--|{ expense_template_splits : "se reparte en"
  expense_templates ||--o{ expense_template_runs : "se generó en"
  expense_template_runs |o--|| expenses : "creó"

  profiles { uuid id PK "= auth.users.id" text display_name timestamptz deleted_at }
  flats { uuid id PK text title text address date start_date date end_date timestamptz archived_at text cover_path }
  flat_members { uuid flat_id PK uuid user_id PK flat_role role timestamptz joined_at }
  flat_invitations { uuid id PK uuid flat_id text email flat_role role text token_hash timestamptz expires_at timestamptz used_at timestamptz revoked_at }
  activities { uuid id PK uuid flat_id uuid created_by text title date date time start_time time end_time activity_category category }
  expenses { uuid id PK uuid flat_id uuid created_by uuid paid_by integer amount_cents date date expense_category category split_mode split_mode }
  expense_splits { uuid expense_id PK uuid user_id PK uuid flat_id integer amount_cents smallint position }
  flat_documents { uuid id PK uuid flat_id uuid created_by text title text storage_path text mime_type bigint size_bytes }
  flat_issues { uuid id PK uuid flat_id uuid created_by text title text description text photo_path text status timestamptz fixed_at uuid fixed_by }
  expense_templates { uuid id PK uuid flat_id uuid paid_by text title integer amount_cents expense_category category split_mode split_mode smallint day_of_month }
  expense_template_splits { uuid template_id PK uuid user_id PK uuid flat_id integer amount_cents smallint position }
  expense_template_runs { uuid template_id PK date month PK uuid flat_id uuid expense_id }
```

Restricciones principales:

- **Sin duplicados:** una cuenta aparece una sola vez por piso (PK `flat_id, user_id`) y una sola vez por reparto (PK `expense_id, user_id`). Cada piso tiene exactamente un propietario (índice único parcial).
- **Pertenencia:** el pagador y los participantes son miembros del piso del gasto, gracias a claves foráneas compuestas `(flat_id, user_id) → flat_members`.
- **Importes:** se guardan en céntimos enteros, siempre positivos y como mucho de 1.000.000 €.
- **Agenda:** una actividad es de un solo día y su hora de fin es posterior a la de inicio. Un trigger la mantiene dentro del periodo del piso, y otro rechaza cambiar las fechas del piso si quedan actividades fuera.
- **Invitaciones:** solo se guarda el hash SHA-256 del código. Hay una sola invitación abierta por correo y piso: una nueva sustituye a la anterior.
- **Documentos:** la ruta del archivo es siempre `<flat_id>/<id>`, y el tipo y el tamaño se toman de Storage.
- **Gastos recurrentes:** una plantilla cumple las mismas reglas que un gasto (pagador y participantes miembros, sin repetidos, suma exacta comprobada también por un trigger diferido) y un día del mes entre 1 y 28, que existe en todos los meses. `expense_template_runs` tiene como clave `(template_id, month)`: una plantilla genera como mucho un gasto por mes. Borrar el gasto generado borra su fila y libera ese mes.

### Eliminar la cuenta

Google Play exige poder borrar la cuenta desde la app. En el perfil, «Eliminar cuenta» pide confirmación y hace esto:

1. `account_deletion_solo_flats()` devuelve los pisos sin otro miembro activo (los que ya borraron su cuenta no cuentan). La app vacía su carpeta del bucket con la API de Storage, porque borrar filas de `storage.objects` desde SQL deja los archivos guardados. Una política propia lo permite aunque el piso esté archivado.
2. `delete_my_account()`, en una sola transacción, hace lo siguiente:
   - Borra esos pisos con todo su contenido.
   - En los pisos compartidos deja como lector al usuario, revoca sus invitaciones pendientes y, si era propietario, pasa la propiedad a otro miembro activo: primero un editor y, si no hay, un lector; entre ellos, el que lleva más tiempo en el piso.
   - Renombra el perfil a «Cuenta eliminada», marca `deleted_at` y borra el usuario de `auth.users`, con sus sesiones.
3. La app cierra la sesión local.

El perfil se conserva sin datos personales porque los gastos, los repartos, las actividades y los documentos de los pisos compartidos apuntan a él: así los balances de los demás no cambian. Por eso `profiles.id` ya no tiene clave foránea a `auth.users`. Una cuenta eliminada no aparece como pagador ni participante en los gastos nuevos, pero sigue en los que ya la incluían.

Un token de acceso emitido antes del borrado sigue siendo válido hasta que caduca, así que el acceso no depende solo de él: `private.caller_is_active()` exige que el perfil de quien llama no esté eliminado. Lo usan `flat_role` (y con ella todos los permisos de piso y la escucha de la agenda), `shares_flat_with`, la política de edición del perfil y `create_flat`. Desde el momento del borrado, ese token ya no lee los pisos, no renombra el perfil ni crea pisos.

## Permisos

| Acción | Propietario | Editor | Lector |
| :--- | :---: | :---: | :---: |
| Consultar el piso, sus miembros y su contenido | Sí | Sí | Sí |
| Crear actividades, gastos y documentos | Sí | Sí | |
| Editar o eliminar actividades, gastos y documentos | Cualquiera | Los suyos | |
| Editar los datos del piso, invitar, cambiar roles y archivar | Sí | | |
| Gestionar plantillas de gastos recurrentes y generar los gastos del mes | Sí | | |
| Cambiar o quitar la propia foto de perfil (bucket `profile-photos`) | Sí | Sí | Sí |

Las reglas viven en la base de datos y Flutter solo las refleja:

- **Una sola definición.** Funciones auxiliares `SECURITY DEFINER` en el esquema `private`, que la API no expone: `flat_role`, `is_flat_member`, `is_flat_owner`, `can_write_flat` (owner o editor con el piso activo) y `shares_flat_with`. Las usan todas las políticas RLS y todas las funciones. Además evitan la recursión infinita de una política de `flat_members` que se consulte a sí misma.
- **RLS en todas las tablas.** Los miembros leen. Lo que no se escribe directamente (pisos, miembros, invitaciones, gastos, documentos) se escribe solo mediante funciones que validan a la cuenta que las ejecuta. Los permisos por columna impiden, por ejemplo, cambiar `archived_at` o el autor de una actividad.
- **El rol se lee en cada petición**, nunca se guarda en el JWT. Por eso un cambio de rol se aplica en la siguiente escritura aunque la pantalla del otro usuario siga mostrando los permisos anteriores.
- **Piso archivado:** `can_write_flat` lo bloquea para cualquier escritura, incluida la aceptación de invitaciones. Los miembros siguen leyendo todo.
- En el cliente, `FlatPermissions` (Dart puro y probado) decide qué acciones se muestran. Un `UPDATE` bloqueado por RLS no da error, solo afecta 0 filas, así que la app pide la fila de vuelta y, si no llega, explica que no se guardó.

## Integridad y operaciones atómicas

Cada operación que toca varios registros es una función de PostgreSQL y, por tanto, una transacción:

| Función | Qué garantiza |
| :--- | :--- |
| `create_flat` | El piso y su propietario se crean juntos. Repetirla con el mismo id devuelve el mismo piso. |
| `accept_invitation` | Registra la membresía y el uso de la invitación a la vez. Bloquea la invitación (`FOR UPDATE`) para que dos dispositivos simultáneos produzcan una sola membresía, y repetirla devuelve la existente. Antes de mirar el estado de la invitación comprueba la cuenta, así que una cuenta ajena no averigua nada. Exige el correo confirmado. |
| `save_expense` | El gasto y su reparto se guardan juntos. Valida el importe, la pertenencia del pagador y los participantes, que nadie esté repetido y que la suma sea exacta; si algo falla, no queda nada. Un trigger diferido vuelve a comprobar la suma al confirmar la transacción. |
| `register_document` | La entrada solo se crea si el archivo ya está en Storage. |
| `save_expense_template` | La plantilla y su reparto se guardan juntos, con las mismas validaciones que `save_expense`. Solo el propietario de un piso activo. |
| `generate_month_expenses` | Crea los gastos del mes revisado (importe y reparto de ese mes; la plantilla no cambia). Toma un bloqueo consultivo por piso y mes, así que dos peticiones simultáneas se ejecutan una detrás de otra: la segunda ve el mes ya generado y devuelve el gasto existente con `created = false`. Todo o nada: si un gasto no es válido, no se crea ninguno. |

El reparto a partes iguales lo calcula Dart, en la vista previa del formulario, y el servidor no reparte: solo valida. Los saldos también se calculan en Dart (`lib/features/expenses/domain/balance.dart`), con enteros, y siempre suman cero.

## Sincronización de la agenda

- Cada alta, edición o borrado de una actividad se anuncia mediante **Broadcast con autorización**: un trigger llama a `realtime.broadcast_changes` sobre el canal privado `flat:<flat_id>:agenda`, y una política RLS sobre `realtime.messages` solo deja escucharlo a los miembros del piso.
- Se descartó Postgres Changes porque sus eventos `DELETE` no pasan por RLS ni se pueden filtrar. Los miembros se perdían los borrados y cualquier suscriptor recibía los identificadores borrados en otros pisos.
- La app usa cada aviso solo como señal para **volver a leer** la agenda, nunca como datos. También la vuelve a leer al suscribirse, al recuperar la conexión (avisando «Conexión recuperada»), al volver a la app y al entrar en la pantalla, para no perder cambios hechos mientras estaba desconectada.
- **Importante:** `realtime.messages` está particionada por día, y la partición del día la crea el primer cliente que se conecta. Si nadie se conectó, los avisos de ese momento se descartan (`WarnSendingBroadcastMessage`). En uso normal siempre hay alguien conectado; antes de una demo hay que abrir la app primero.

## Documentos privados

1. La app comprueba el tipo y el tamaño antes de enviar, y el bucket vuelve a aplicar el mismo límite.
2. Pide un enlace de subida firmado, que también pasa por la política de subida, y envía el archivo en trozos para mostrar el progreso. El SDK publicado no informa el progreso por sí mismo; en web la barra avanza a saltos porque el navegador acumula el envío.
3. Llama a `register_document`, que crea la entrada solo si el archivo existe.
4. Un reintento reutiliza el mismo identificador: si el archivo ya está subido, solo completa el registro.

Para descargar, la app pide un enlace firmado de 60 segundos. Storage lo niega a quien no sea miembro del piso, aunque conozca la ruta.

## Fotos: portada del piso, averías y perfil

Las fotos se hacen con la cámara o se eligen de la galería y se reducen en el móvil (lado mayor de 1600 px; en JPEG salvo que la original sea PNG) antes de subirlas, con la misma subida en trozos y barra de progreso que los documentos. Se guardan en buckets privados de 5 MB que admiten JPEG, PNG y WebP, con la ruta `<flat_id>/<id>`, y se muestran con enlaces firmados de una hora que la app reutiliza mientras son válidos.

- **Portada (`flat-covers`):** solo el propietario, con el piso activo, la añade, la cambia o la quita desde «Editar piso». `set_flat_cover` comprueba que el archivo exista y que lo haya subido él, guarda `flats.cover_path` y devuelve la ruta anterior para borrar el archivo viejo. La columna no está en el permiso de actualización de `flats`: solo se cambia con esa función. Todos los miembros ven la foto en «Mis pisos» y en la cabecera del piso.
- **Perfil (`profile-photos`):** cada usuario cambia o quita su foto desde el perfil. Se reduce a 512 px y se guarda en `<user_id>/<id>`: solo el dueño sube o borra en su carpeta, y la ven él y quienes comparten piso con él. `set_profile_photo` comprueba que el archivo exista en su carpeta y que lo haya subido él, guarda `profiles.avatar_path` (que no se puede editar directamente) y devuelve la ruta anterior para borrar el archivo viejo. Antes de `delete_my_account` la app quita la foto; si falla, la cuenta se elimina igual y un disparador vacía `avatar_path` al marcar el perfil como eliminado.
- **Averías (`flat_issues`, `flat-issue-photos`):** propietarios y editores avisan con un título obligatorio y, si quieren, una descripción y una foto (`report_issue`, idempotente con el mismo identificador), y las marcan como arregladas o pendientes (`set_issue_status`). Las borra quien la avisó o el propietario (`delete_issue`, que devuelve la ruta de la foto para borrarla). Los lectores solo consultan y un piso archivado no admite cambios. Desde una avería, «Programar visita del técnico» abre el formulario de la agenda con la categoría Técnico y el título ya puestos. La pantalla del piso muestra cuántas averías hay pendientes.

Al eliminar una cuenta, la app vacía también las carpetas de portada y de averías de los pisos que se borran enteros.

## Entrar con Google

«Continuar con Google» usa el selector de cuentas nativo de Android (paquete `google_sign_in`) y entrega el ID token a Supabase con `signInWithIdToken`; no abre el navegador. La primera vez crea la cuenta: Google ya ha verificado el correo, así que no hay contraseña ni correo de confirmación. Si ya existía una cuenta con ese correo verificado, Supabase entra en ella. El perfil toma `full_name` (o `name`) de Google; el nombre que se escribe en el registro de la app sigue teniendo prioridad.

Configuración, una sola vez:

1. En [Google Cloud Console](https://console.cloud.google.com/), *APIs y servicios*: configurar la pantalla de consentimiento (externa, con el nombre de la app y un correo de soporte) y crear dos clientes OAuth en el mismo proyecto:
   - **Aplicación web**: su *ID de cliente* es `GOOGLE_WEB_CLIENT_ID` y, con su secreto, se configura en Supabase.
   - **Android**: paquete `com.pisoencomun.piso_en_comun` y la huella SHA-1 del certificado que firma el APK (`apksigner verify --print-certs <apk>`).
2. En Supabase, *Authentication › Sign In / Providers › Google*: activarlo y pegar el ID y el secreto del cliente web. No hace falta *Skip nonce checks*: la app no envía nonce y Supabase solo lo comprueba si el token lo lleva.
3. Añadir `"GOOGLE_WEB_CLIENT_ID": "<id>.apps.googleusercontent.com"` al archivo de `env/`. El ID de cliente no es secreto; el secreto del cliente web solo está en Supabase.

## Extras de pago con Stripe

Los extras (hoy, el cierre del periodo) cuestan 1 € al mes, con 30 días de prueba gratis la primera vez. Las funciones del enunciado nunca pasan por este pago, y tampoco los gastos recurrentes, las fotos, las averías ni las animaciones. Todo funciona en **modo de prueba**: no se cobra dinero real.

**Qué incluyen los Extras y hoja de ruta**

En el perfil, la tarjeta «Qué incluyen los Extras» distingue lo que la suscripción incluye hoy de lo planificado, marcado como «Próximamente» para que nadie pague por algo que todavía no existe:

- **Incluido:** el cierre del periodo, con los saldos finales, las transferencias y el resumen en PDF.
- **Próximamente:** escanear tickets (el gasto se rellena con la foto del ticket), recordatorios (turnos, facturas y deudas), liquidar deudas (registrar lo ya pagado y actualizar el saldo con su historial) y un solo pago por piso (paga una persona y todo el piso disfruta de los Extras).

La idea de fondo: lo básico (repartir gastos, agenda y saldos) es gratis siempre, porque la app solo funciona si todo el piso la usa; se cobra la comodidad. Una suscripción por piso se acepta mejor que una por persona: 1 € al mes entre cuatro son 25 céntimos cada uno.

**Cómo funciona**

- `create-subscription-checkout` (Edge Function) abre Stripe Checkout en modo suscripción con el precio `STRIPE_PRICE_ID`. Usa un único cliente de Stripe por usuario, buscado por su id en Stripe, y decide con las suscripciones que Stripe tiene de ese cliente (no con la tabla, que se actualiza con el webhook): si hay una activa, en prueba, pendiente de pago o en pausa, responde 409 y no crea otra, así nadie paga dos veces. Añade `trial_period_days: 30` solo si el cliente nunca tuvo suscripción, así que la prueba se da una vez por cuenta.
- `stripe-webhook` recibe los eventos `customer.subscription.*`, comprueba la firma de Stripe, vuelve a leer la suscripción en Stripe (los eventos pueden llegar tarde o desordenados) y guarda el estado en `subscriptions`. Un evento tardío de una suscripción antigua no puede cerrar una más nueva. Si la cuenta ya se eliminó, cancela la suscripción en Stripe en lugar de guardarla.
- `create-portal-session` abre el portal de clientes de Stripe para cancelar o cambiar la tarjeta. Está en el perfil, en «Extras › Gestionar».
- `checkout-return` es la página a la que vuelve Stripe. La app vuelve a leer la suscripción al volver a primer plano.
- `public.my_subscription()` es la única regla de acceso: estado `trialing` o `active` **y** una fecha de fin de periodo que todavía no ha llegado. Sin fecha no hay acceso, así un webhook perdido nunca deja los extras abiertos.
- Si una llamada a Stripe falla, la función responde 502 con el tipo y el código del error de Stripe (nunca el mensaje ni la clave), para diagnosticar una clave o un precio mal configurados sin abrir los registros.

**Seguridad**

- Solo el webhook escribe en `subscriptions`, con la clave de servicio. Cada usuario puede leer únicamente su fila; insertar, modificar o borrar está prohibido (`070_subscriptions_test.sql`).
- Las claves de Stripe están solo en los secretos de Supabase, nunca en la app ni en el repositorio.
- El cierre del periodo se calcula en la app con datos que el miembro ya puede leer, así que su bloqueo es de interfaz. Lo que garantiza el servidor es que nadie puede darse de alta como suscriptor.
- Al eliminar la cuenta, su fila de `subscriptions` se borra con ella (`on delete cascade`).

**Configuración** (en una cuenta de Stripe en modo de prueba)

1. Crear un producto con un precio **recurrente** de 1,00 EUR al mes y copiar su `price_…`. Los 30 días de prueba no se configuran en el producto.
2. Activar el portal de clientes en *Configuración › Facturación › Portal de clientes*.
3. Aplicar la migración `supabase/migrations/20261203110000_subscriptions.sql` en el proyecto de Supabase (en el SQL Editor o con `npx supabase db push`).
4. Desplegar las cuatro Edge Functions en el proyecto de Supabase: `create-subscription-checkout`, `create-portal-session`, `stripe-webhook` y `checkout-return`. Las dos últimas no exigen el JWT de Supabase (`supabase/config.toml`): Stripe no lo envía, y el webhook se autentica con la firma. Con la CLI:

   ```bash
   npx supabase functions deploy create-subscription-checkout
   npx supabase functions deploy create-portal-session
   npx supabase functions deploy stripe-webhook --no-verify-jwt
   npx supabase functions deploy checkout-return --no-verify-jwt
   npx supabase functions deploy send-invitation-email   # correo de invitaciones, no depende de Stripe
   ```

5. En Stripe, *Desarrolladores › Webhooks › Añadir endpoint*, con la URL `https://<project-ref>.supabase.co/functions/v1/stripe-webhook` y los eventos `customer.subscription.created`, `.updated`, `.deleted`, `.paused`, `.resumed` y `.trial_will_end`, más los de facturas `invoice.finalized`, `invoice.paid`, `invoice.payment_succeeded`, `invoice.voided` e `invoice.marked_uncollectible`. Copiar el secreto de firma (`whsec_…`) que muestra Stripe.
6. Guardar los secretos en el panel de Supabase, en *Edge Functions › Secrets* (mejor con una clave restringida con permisos de escritura en Checkout Sessions, Customers, Customer portal y Subscriptions, y de lectura en Prices):
   - `STRIPE_SECRET_KEY`: la clave secreta o restringida de prueba (`sk_test_…` o `rk_test_…`).
   - `STRIPE_PRICE_ID`: el `price_…` del paso 1.
   - `STRIPE_WEBHOOK_SECRET`: el `whsec_…` del paso 5.
   - `RESEND_API_KEY`: para el correo de invitaciones (`send-invitation-email`), una clave de Resend creada en *API Keys* con permiso *Sending access* para un dominio verificado en Resend. Sin ella la función responde 503 y la app pide compartir el código a mano.
   - `INVITE_EMAIL_FROM` (opcional): remitente del correo; por defecto `Piso en Común <invitaciones@mudev.es>`, y debe ser del dominio verificado.
   - `INVOICE_EMAIL_FROM` (opcional): remitente del correo de las facturas; por defecto `Piso en Común <facturas@mudev.es>`.

   `SUPABASE_URL` y `SUPABASE_SERVICE_ROLE_KEY` las pone Supabase en todas las funciones. Ninguna clave va en la app ni en el repositorio.
7. Probar: en un piso archivado, «Ver el cierre del periodo» › «Empezar la prueba gratis», con la tarjeta de prueba `4242 4242 4242 4242`, una fecha futura y cualquier CVC.

## Facturas

Stripe emite las facturas de la suscripción: les da un número correlativo, calcula el importe y genera el PDF. La app guarda una copia de cada una en `public.invoices` para listarlas, descargarlas y enviarlas.

**Cómo funciona**

- `stripe-webhook` recibe los eventos `invoice.*`, vuelve a leer la factura en Stripe y la guarda (los borradores, sin número, no). El usuario sale de los metadatos de la suscripción o, si faltan, del cliente de Stripe guardado en `subscriptions`.
- Cuando una factura se paga y tiene importe, el webhook la envía por correo con Resend, con el enlace al PDF y a la factura. Se envía una sola vez: el envío se reserva marcando `emailed_at` solo si estaba vacío, y Resend recibe una clave de idempotencia por factura. Si el envío falla, la reserva se libera y el webhook responde 500 para que Stripe lo reintente. La factura de 0 € de la prueba gratis no se envía, y tampoco las de dominios reservados como `example.com`, que no reciben correo.
- En la app, «Perfil › Mis facturas» lista las del usuario, con «Descargar PDF» y el enlace a la página de Stripe. El panel de administración las lista todas.

**Conservación (normativa española)**

- Una factura emitida no se borra nunca: un trigger lo rechaza (`invoice_cannot_be_deleted`) también para la clave de servicio, y la clave de servicio ni siquiera tiene permiso de borrado. Tampoco se puede vaciar la tabla.
- Su número, titular, moneda, importe, fecha y periodo no cambian (`invoice_is_immutable`). Solo cambian el estado del pago, los enlaces y la marca de envío.
- El titular es un perfil, no una cuenta: al eliminar una cuenta, el perfil queda como «Cuenta eliminada» y sus facturas se conservan.
- Cada usuario solo lee las suyas; nadie las crea ni las modifica desde la app (`097_invoices_test.sql`).
- El registro legal es la factura original de Stripe. El dueño de la base de datos podría saltarse los triggers, como en cualquier base de datos; la app y sus claves, no.

## Panel de administración

Una entrada aparte para quien administra la app, no para los propietarios de cada piso.

- Se entra por `/#/w-l-ha-ce` (en la web, `https://<host>/#/w-l-ha-ce`) o desde el inicio de sesión normal con la cuenta de administración. Esa cuenta solo ve el panel: no crea pisos ni usa la app como un miembro. Todo el panel usa la paleta naranja, sea cual sea la que eligió cada usuario, para que se note dónde se está.
- **Resumen:** usuarios (y altas de los últimos 30 días frente a los 30 anteriores), pisos activos, próximos y archivados, gastos del mes, averías abiertas y cuentas bloqueadas, con gráficos de altas y de gasto de los últimos 12 meses.
- **Usuarios:** búsqueda y filtros, y por cuenta «Bloquear», «Desbloquear» y «Eliminar cuenta», con confirmación. Bloquear impide iniciar sesión y abrir los pisos; eliminar hace lo mismo que cuando el usuario elimina su propia cuenta (ver [Eliminar la cuenta](#eliminar-la-cuenta)). No se puede bloquear ni eliminar otra cuenta de administración ni la propia.
- **Pisos:** búsqueda y filtros, y «Archivar», «Reabrir» y «Eliminar», con confirmación.
- **Facturas:** todas, con su titular, estado, si se envió por correo, el total cobrado y la descarga del PDF. No hay botón de borrar.
- **Actividad:** cada acción de moderación con quién la hizo y cuándo («Bloqueó a Ana», «Eliminó la cuenta de Ana»).

**Seguridad**

- La ruta oculta no da acceso a nada por sí sola. El rol se guarda en `private.app_admins`, una tabla que la app no puede leer ni escribir, y cada función del panel empieza comprobando que quien llama es administrador (`not_app_admin` si no). Nadie puede hacerse administrador desde la app (`094_app_admin_test.sql`, `095_admin_dashboard_test.sql`, `096_admin_delete_user_test.sql`).
- El registro de actividad lo escriben esas mismas funciones; no se puede falsificar desde la app.
- Para dar el rol a una cuenta ya creada, en el editor SQL: `insert into private.app_admins (user_id) select id from auth.users where email = '<correo>';`.

## Idiomas

La app usa la internacionalización oficial de Flutter (`flutter gen-l10n`):

- Los textos están en `lib/l10n/app_es.arb` (plantilla, español) y `lib/l10n/app_en.arb` (inglés), unos 590 mensajes. Los textos con datos usan marcadores ICU, y los que cuentan cosas, plurales ICU («1 gasto», «2 gastos»; «1 expense», «2 expenses»).
- El idioma elegido se guarda en el dispositivo (`shared_preferences`, clave `app.language`); por defecto, español.
- Los widgets leen `context.l10n`. El código sin `BuildContext` (validadores, mensajes de error, etiquetas) lee `currentL10n`, que sigue el idioma elegido.
- Fechas e importes se formatean con el idioma: «1 sept 2026» y «1.234,56 €» en español, «Sep 1, 2026» y «€1,234.56» en inglés. Ningún formateador se crea sin idioma, porque intl tomaría el del sistema.
- Los correos y los PDF de factura que generan las Edge Functions y Stripe siguen en español.

## Publicar en Google Play

La versión release incluye el permiso `INTERNET` en el manifest principal (las variantes de debug y profile lo añaden por su cuenta, así que sin él la app publicada no llegaría a Supabase). El identificador es `com.pisoencomun.piso_en_comun` y no se puede cambiar después de publicar.

1. Crear la clave de subida, fuera del repositorio:

   ```powershell
   & "$env:JAVA_HOME\bin\keytool.exe" -genkeypair -v -keystore "$env:USERPROFILE\piso-upload.jks" -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Copiar `android/key.properties.example` a `android/key.properties` (ignorado por git) y rellenar las contraseñas y la ruta del `.jks`. Sin ese archivo la build release se firma con la clave de debug, y Google Play la rechaza.
3. Subir `version` en `pubspec.yaml` en cada envío (el número tras `+` debe crecer siempre).
4. Generar el paquete:

   ```bash
   flutter build appbundle --release --dart-define-from-file=env/dev.json
   ```

   El archivo queda en `build/app/outputs/bundle/release/app-release.aab`.
5. En Play Console, activar Play App Signing al crear la app y subir el `.aab`. El icono de la ficha (512×512, PNG de 32 bits) está en `store/play_icon_512.png`; la fuente en alta resolución es `icono.png` (1024×1024).
6. Publicar `docs/legal/` en una web pública y dar en Play Console sus dos direcciones: `privacidad.html` (política de privacidad) y `eliminar-cuenta.html` (solicitud de eliminación de la cuenta).
7. Las imágenes de la ficha están en `store/`: el gráfico destacado (`feature_graphic.png`, 1024×500) y ocho capturas de teléfono en 9:16 (`store/screenshots/`, con los pasos para regenerarlas y los créditos de las fotos).

## Decisiones y limitaciones conocidas

- **Nube sin entorno local.** Las migraciones se escribieron para poder aplicarse de nuevo sin error, porque un `db push` fallido no se deshace en el proyecto alojado.
- **Miembros con gastos.** Las claves foráneas de los gastos impiden eliminar a un miembro que pagó o participa en alguno, para no romper el balance. La app no ofrece eliminar miembros; el enunciado solo pide cambiar roles.
- **Archivos huérfanos.** Un archivo subido que nunca llegó a registrarse, o cuyo borrado del bucket falló tras eliminar su entrada, queda en el bucket privado. Lo mismo pasa con los archivos y la foto de perfil cuando el administrador elimina un piso o una cuenta, porque SQL no puede borrar archivos del almacenamiento en un proyecto alojado. No aparece en la app ni es accesible para cuentas ajenas. Una limpieza periódica en el servidor queda como mejora.
- **Hora local.** Las fechas y horas de la agenda son de calendario y de reloj de Madrid, sin conversiones de zona horaria.
- **Pruebas de dispositivo.** La entrega real de los avisos de tiempo real y la subida de archivos se comprueban en la demo con dos sesiones; las pruebas automáticas cubren la autorización, los triggers y la lógica del cliente.

## Guion de la demostración

Antes de empezar: cargar `supabase/demo_data.sql`, con dos sesiones abiertas (por ejemplo Chrome y un emulador) y la app abierta en las dos.

El recorrido sigue el orden del enunciado: crear el piso y aceptar las invitaciones, modificar una actividad y verla en la segunda sesión, registrar los gastos y comprobar el balance, y cerrar con el acceso a un documento.

1. **Creación del piso y aceptación de las invitaciones**: Paula entra como `paula.demo@example.com`, crea un piso y comprueba que aparece como propietaria en «Mis pisos» (criterio 1). Invita a `ana.demo@example.com` como editora y a `marcos.demo@example.com` como lector, y copia los códigos. Para el criterio 2, Marcos introduce el código de Ana: se rechaza («Esta invitación es para otra cuenta…») y la invitación sigue pendiente. Después Ana y Marcos aceptan cada uno su código. El criterio 3 se demuestra con `dart run tool/check_concurrent_accept.dart`.
2. **Modificación de una actividad vista en la segunda sesión**: con la agenda abierta en la sesión de Paula, Ana añade «Visita del fontanero» y Paula la ve aparecer (criterio 4). Ana cambia la hora y Paula la ve actualizada sin recargar (criterio 5).
3. **Registro de gastos y balance**: Paula registra «Factura» de 90 € pagada por ella, a partes iguales entre los tres, y «Compra» de 24 € a partes iguales solo con Ana. En «Resumen» aparecen el total de 114,00 € y los saldos Paula «Debe recibir +72,00 €», Ana «Debe aportar −42,00 €» y Marcos «Debe aportar −30,00 €», que solo participa en la factura (criterio 9).
4. **Cierre de la demo: acceso legítimo a un documento y rechazo desde otra cuenta**: Paula sube un contrato en «Documentos» y lo abre. Con `lucia.demo@example.com`, que no pertenece al piso, el contrato no se ve ni se puede abrir; las pruebas pgTAP muestran que tampoco con la ruta (criterio 10).

### Comprobaciones adicionales, después de la demo

No forman parte del recorrido del enunciado y se muestran una vez terminado.

- **Archivo** (criterio 11): Paula archiva el piso mientras Ana tiene abierto el formulario de una actividad. Al guardar, Ana recibe «El piso está archivado: solo se puede consultar.» y la agenda queda intacta.
- **Cierre del periodo** (ampliación): en el piso archivado, Paula toca «Ver el cierre del periodo». Aparecen el total de 114,00 €, los saldos finales, las transferencias «Ana paga 42,00 € a Paula» y «Marcos paga 30,00 € a Paula», y la comprobación de que los saldos suman 0,00 €. «Compartir en PDF» abre el menú de compartir con `cierre-<piso>.pdf`.
- **Estadísticas** (ampliación): en «Gastos» › «Estadísticas» aparecen el total, el gráfico por mes, el gasto por categoría y lo que ha pagado cada uno.
- **Exportar CSV** (ampliación): en «Gastos», el botón de descarga guarda `gastos-<piso>.csv`; al abrirlo en Excel aparecen los gastos con sus participantes y el resumen de saldos.
