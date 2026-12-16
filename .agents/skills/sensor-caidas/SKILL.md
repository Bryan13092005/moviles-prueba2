---
name: sensor-caidas
description: Implementa el procesamiento del acelerómetro, modo simulador/real y control nativo de volumen al 100% para alertas de caída en Android.
---

# Guía Técnica de Sensores y Alertas

1. **Procesamiento de Acelerómetro (`AccelerometerDataSource`):**
   - Implementar soporte para dos fuentes seleccionables en caliente (`SensorMode.real` y `SensorMode.simulator`):
     - En modo `real`: suscribirse a `accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)`.
     - En modo `simulator`: exponer un `StreamController<AccelerometerEvent>` controlado desde la UI (slider de aceleración en `m/s²` + botón `SIMULAR CAÍDA` que inyecta un pico de `36.0 m/s²` seguido de `9.81 m/s²` por 2.1s).
   - Emitir en tiempo real: magnitud actual ($M$), modo activo (`REAL` o `SIMULADA`), y bandera `fallDetected`.

2. **Audio Nativo al 100% (`AlertAudioController.kt`):**
   - En `android/app/src/main/kotlin/.../AlertAudioController.kt`, configurar `AudioManager` para elevar `STREAM_ALARM` y `STREAM_MUSIC` a `getStreamMaxVolume(...)` y reproducir tonos `ToneGenerator(AudioManager.STREAM_ALARM, ToneGenerator.MAX_VOLUME)` cuando se active la cuenta regresiva de caída en el Andinista o cuando el Rescatista reciba una alerta crítica.
