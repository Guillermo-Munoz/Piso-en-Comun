# Piso en Común

Aplicación móvil en Flutter para organizar la convivencia en un piso compartido: agenda, gastos con reparto y balance, y documentos privados. El backend es un proyecto de Supabase en la nube (Auth, PostgreSQL, Storage y Realtime).

> El enunciado completo está en [`enunciado_de_proyecto_piso_en_comun.md`](enunciado_de_proyecto_piso_en_comun.md).

## Requisitos

- Flutter 3.47 o superior (Dart 3.13).
- Node.js 20 o superior, solo para ejecutar la CLI de Supabase con `npx` (está fijada en `package.json`).
- Una cuenta en [supabase.com](https://supabase.com). No hace falta Docker.

## Puesta en marcha

1. Instalar dependencias:

   ```bash
   flutter pub get
   npm install
   ```

2. Crear un proyecto en el panel de Supabase y vincularlo a este repositorio:

   ```bash
   npx supabase login
   npx supabase link --project-ref <project-ref>
   ```

3. Aplicar las migraciones de `supabase/migrations`:

   ```bash
   npx supabase db push --remote
   ```

   La CLI apunta a una base local por defecto: sin `--remote` intenta conectarse a `127.0.0.1` y falla.

4. Configurar Auth en el panel de Supabase (*Authentication*):
   - Mantener activada la confirmación de correo (*Sign In / Providers › Email › Confirm email*). Las invitaciones a un piso se validan contra el correo de la cuenta, así que ese correo tiene que estar verificado.
   - En *Emails › Reset Password*, incluir el código en la plantilla, por ejemplo `<p>Tu código: {{ .Token }}</p>`. La app recupera la contraseña con ese código, sin enlaces profundos.

5. Configurar la app. Copiar `env/dev.example.json` a `env/dev.json` y completar la URL del proyecto y su **clave publicable** (Project Settings › API Keys). `env/dev.json` está en `.gitignore`. Las claves secretas nunca van en la app ni en el repositorio.

6. Arrancar la app:

   ```bash
   flutter run --dart-define-from-file=env/dev.json
   ```

## Pruebas

```bash
flutter test                          # lógica de Dart (reparto, saldos, configuración)
npx supabase test db --remote         # pruebas pgTAP de supabase/tests contra el proyecto vinculado
```

## Estructura

```
lib/
  app/            # MaterialApp, rutas
  core/           # configuración y utilidades compartidas
  features/       # una carpeta por funcionalidad: domain / data / presentation
supabase/
  migrations/     # esquema, restricciones, funciones y políticas RLS
  tests/          # pruebas pgTAP
  seed.sql        # datos de demostración
```

`domain` contiene Dart puro, sin Flutter ni Supabase, para que el reparto y los saldos se prueben sin iniciar la interfaz.
