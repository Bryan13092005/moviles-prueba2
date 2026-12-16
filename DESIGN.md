# Rescate Andinista — Sistema visual

## Dirección

Interfaz operativa de expedición para lectura bajo sol, nieve y estrés. La
superficie usa Ivory como lienzo instrumental, Evergreen para funcionamiento
estable y Flare únicamente para rescate, errores y emergencia.

## Tokens

- Ivory `#FAFAF8`: lienzo y texto sobre superficies intensas.
- Evergreen `#003D05`: navegación, operación estable, GPS, telemetría real,
  clima operativo y mensajes propios del andinista.
- Flare `#FF4B00`: identidad de rescate, simulador, errores, caída y alertas
  críticas.
- Superficies derivadas: `#F0F2EC`, `#E6EAE1`, `#DDE8DA` y `#FFF0EB`.
- Contrastes oscuros derivados de Flare y Evergreen se usan cuando una etiqueta
  pequeña necesita WCAG AA.

## Componentes

- AppBars Evergreen con controles Ivory y acción visible `Salir`.
- Controles primarios de 52–64 dp y esquinas de 14–16 px.
- Tarjetas de telemetría en Ivory/superficies derivadas, con lectura numérica
  tabular.
- Badges de estado sólidos o tintados según el contraste necesario.
- Emergencia de caída a pantalla completa tonal con contador, progreso y acción
  `ESTOY BIEN`.
- Marcador de mapa y GPS con pulsos suaves de Evergreen o Flare.
- Mensajes humanos con acento de rol; mensajes automáticos centrados en tarjetas
  de estado claramente diferenciadas.

## Movimiento

- Entradas y salida de modales con `Curves.easeOutCubic`.
- Escala controlada en el contador de caída.
- Pulsos recurrentes breves para GPS y marcador de mapa.
- Mensajes nuevos entran con desplazamiento de 14 dp y opacidad.
- Se respeta `MediaQuery.disableAnimationsOf(context)`.

## Resiliencia

- Listas y paneles aceptan coordenadas largas y contenido extenso mediante
  expansión, columnas flexibles y scroll vertical.
- Clima apila sus lecturas por debajo de 300 dp.
- El caso compacto 320×568 se comprueba con un mensaje largo sin overflow.
