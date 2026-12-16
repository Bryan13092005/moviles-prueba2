# rescate_andinista

A new Flutter project.

## Configuración de Supabase

Copia `.env-example` como `.env` en la raíz y completa `SUPABASE_URL` y
`SUPABASE_ANON_KEY` con la URL del proyecto y su clave pública anon o
publishable. Ejecuta `flutter pub get` y luego `flutter run`. La aplicación
carga `.env` automáticamente al iniciar.

El archivo `.env` se incluye en la aplicación y sus valores pueden extraerse;
nunca pongas claves secretas ni `service_role` allí. La clave pública no
reemplaza las políticas de seguridad de Supabase.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
