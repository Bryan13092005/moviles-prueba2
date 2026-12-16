# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Andinistas y equipos de rescate que coordinan expediciones en Cotopaxi y
Chimborazo, con frecuencia bajo presión, guantes, viento, nieve y conectividad
variable.

## Product Purpose

Detectar posibles caídas, compartir ubicación, mostrar condiciones meteorológicas
y mantener comunicación operativa entre andinistas y rescatistas.

## Operating Context

Uso móvil en alta montaña, con lectura rápida bajo luz solar, acciones grandes,
alertas sonoras y visuales críticas, y necesidad de recuperar errores sin cerrar
la aplicación.

## Capabilities and Constraints

- Seguimiento GPS cada 15 segundos mientras el rol Andinista está activo.
- Cuenta regresiva de caída de 20 segundos y alarma nativa al volumen máximo.
- Telemetría de acelerómetro real o simulada.
- Mapa en tiempo real, clima Open-Meteo y chat mediante Supabase.
- La lógica de sensores, temporizadores, servicios y repositorios debe permanecer
  desacoplada de la presentación.
- No existe autenticación; se usan identidades de expedición predefinidas.

## Brand Commitments

Rescate Andinista, con identidad operativa Cotopaxi & Chimborazo y paleta cerrada
Ivory `#FAFAF8`, Evergreen `#003D05` y Flare `#FF4B00`.

## Product Principles

- La urgencia debe ser inmediatamente reconocible.
- Los datos operativos deben permanecer legibles y estables visualmente.
- Las acciones críticas deben poder ejecutarse bajo estrés.
- Los errores deben ofrecer recuperación sin abandonar el rol.

## Accessibility & Inclusion

Contraste alto, objetivos táctiles grandes, texto adaptable y significado visual
acompañado de etiquetas e iconos.
