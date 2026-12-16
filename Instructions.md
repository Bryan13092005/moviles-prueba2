# Constitución del Proyecto: Rescate Andinista (Cotopaxi & Chimborazo)

# Instrucciones Maestras para el Agente de IA

Antes de escribir o modificar código en este repositorio, lee obligatoriamente los documentos normativos en `docs/`:
1. `docs/arquitectura.md` — Reglas estrictas de separación de responsabilidades (Clean Architecture + BLoC).
2. `docs/criterios_aceptacion.md` — Los 12 criterios de aceptación que definen el comportamiento funcional y de UI.
3. `docs/sensores_audio.md` — Parámetros del acelerómetro, modo simulador/real, intervalo GPS de 15s, cuenta regresiva de 20s y volumen nativo al 100%.

Al concluir la implementación, completa la tabla de evidencias en `VERIFICACION.md`.


## 1. Arquitectura Obligatoria (Clean Architecture + BLoC)
- **Separación estricta de capas** dentro de `lib/features/<feature>/`:
  - `domain/`: Entidades (`Equatable`), contratos de repositorios (`abstract class`) y casos de uso. **Cero dependencias de Flutter, HTTP, Supabase o plugins de hardware.**
  - `data/`: `datasources/` (acceso directo a `sensors_plus`, `geolocator`, `SupabaseClient`, `Dio`), `models/` (serialización JSON) y `repositories/` (implementaciones).
  - `presentation/`: `bloc/` (Events, States, BLoC), `pages/` y `widgets/`.
- **Regla de Oro de Desacoplamiento:**
  - La capa `presentation/` (UI y BLoCs) **NUNCA** importa `sensors_plus`, `geolocator`, `supabase_flutter` ni `dio`.
  - `Supabase` **NUNCA** llama a la API de clima externa. El clima se consulta desde el cliente Flutter (`WeatherRemoteDataSource` con `Dio`) usando las coordenadas recibidas desde Supabase.

## 2. Reglas de Negocio y Hardware (Extraídas de `fitness_tracker`)
- **Sin Supabase Auth:** Ambos roles (`andinista` y `rescatista`) conviven en la app con datos quemados (`expedition_id = "EXP-COTOPAXI-01"`, `andinista_id = "AND-01"`, `rescatista_id = "RES-01"`).
- **Acelerómetro y Detección de Caídas:**
  - Magnitud resultante: $M = \sqrt{x^2 + y^2 + z^2}$ con promedio móvil de 10 muestras.
  - Impacto brusco: `> 34.0 m/s²` (o `> 28.0 m/s²` si hubo caída libre previa `< 6.0 m/s²` en los últimos `700 ms`), seguido de inmovilidad (`8.2 - 11.2 m/s²`) durante `2000 ms` (o `1200 ms` si hubo cambio de orientación `>= 55°`).
  - **Modo Dual (Real / Simulador):** Debe existir un interruptor deslizante (Switch/Slide) en la vista del Andinista para alternar entre sensor real (`sensors_plus`) y modo simulador (permite mover valores simulados y disparar caída con botón `SIMULAR CAÍDA`).
- **Temporizadores Críticos:**
  - **Envío de GPS:** Cada **15 segundos** (`Duration(seconds: 15)`) mientras el rol Andinista esté activo.
  - **Cuenta regresiva de caída:** **20 segundos** (Criterio 4) con botón `ESTOY BIEN`.
  - **Volumen de Alertas:** Siempre al **100%** (`AudioManager.STREAM_ALARM` y `STREAM_MUSIC` al máximo en Android vía `MethodChannel` `com.rescate.montana/alert_audio`).

## 3. Estándar de Verificación Final
Al finalizar, mantener actualizado `VERIFICACION.md` en la raíz del proyecto con la tabla exacta de 12 escenarios exigida.
