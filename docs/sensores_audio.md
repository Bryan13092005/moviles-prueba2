# Configuración de Acelerómetro, Tiempos y Audio al 100%

1. **Cálculo de Aceleración (`AccelerometerDataSource`):**
   - Magnitud vectorial: $M = \sqrt{x^2 + y^2 + z^2}$ suavizada con promedio móvil de 10 muestras.
   - Detección de caída: impacto brusco `> 34.0 m/s²` (o `> 28.0 m/s²` tras caída libre `< 6.0 m/s²` en los últimos `700 ms`), seguido de inmovilidad (`8.2 - 11.2 m/s²`) por `2000 ms` (o `1200 ms` si hubo cambio de orientación `>= 55°`).
2. **Slide Button (Real vs Simulador):**
   - Switch en pantalla del andinista que alterna entre stream real (`sensors_plus`) y stream simulado.
   - Muestra lectura numérica continua en `m/s²` y badge indicando `LECTURA REAL` o `LECTURA SIMULADA`.
   - En modo simulador habilita un slider manual de aceleración y el botón `SIMULAR CAÍDA`.
3. **Tiempos y Volumen Nativo:**
   - Intervalo de publicación GPS del andinista: **15 segundos**.
   - Cuenta regresiva ante posible caída: **20 segundos**.
   - Volumen de alertas: **100%** en Android mediante `AlertAudioController.kt` (`AudioManager.STREAM_ALARM` y `STREAM_MUSIC` al máximo + `ToneGenerator`).
