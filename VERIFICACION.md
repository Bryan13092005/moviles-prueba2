# Matriz de Verificación de Criterios de Aceptación

| Funcionalidad | Escenario | Cómo lo probé | Resultado | Evidencia |
| :--- | :--- | :--- | :--- | :--- |
| Selección de rol | 1 - Entrar con un rol | Código: `TEST`. Manual: aplastando cada uno de los botones `Entrar como Andinista` y `Entrar como Rescatista` y verificando que se abra su pantalla correspondiente. | Correcto | Pruebas Andinista y Rescatista. Test: `test/widget_test.dart`. Captura: `evidencias/seleccion_de_rol/caso 1` |
| Selección de rol | 2 - Salir del rol | Código: `TEST`. Manual: aplastando el botón `Salir` y comprobando que vuelve al inicio y que ya no se envía la ubicación GPS. | Correcto; al salir se cancela el temporizador GPS y no hay publicaciones posteriores | `Salir` vuelve al selector y el conteo GPS permanece estable. Test: `test/location_tracking_bloc_test.dart`. Captura: `evidencias/seleccion_de_rol/caso 2` |
| Detección de caídas | 3 - Lectura del sensor | Código: `TEST`. Manual: moviendo el teléfono o ajustando el interruptor y los valores del simulador, y verificando que la lectura cambie e indique `REAL` o `SIMULADA`. | Correcto; muestra magnitud, modo REAL/SIMULADA y actualiza la lectura del simulador | Cambio de modo y promedio móvil del acelerómetro. Test: `test/fall_detection_bloc_test.dart`. Captura: `evidencias/deteccion_de_caidas/caso 3` |
| Detección de caídas | 4 - Posible caída | Código: `TEST`. Manual: aplastando el botón `SIMULAR CAÍDA` y verificando la cuenta regresiva de 20 segundos, el botón `ESTOY BIEN` y la alarma al 100%. | Correcto; inicia 20 s, activa alarma nativa al 100% y muestra `ESTOY BIEN` | Cuenta regresiva de 20 segundos y confirmación de estado. Test: `test/fall_detection_bloc_test.dart`. Captura: `evidencias/deteccion_de_caidas/caso 4` |
| Detección de caídas | 5 - El andinista está bien | Código: `TEST`. Manual: simulando una caída y aplastando `ESTOY BIEN`; se verifica que se detenga la alarma, no haya emergencia y se envíe el mensaje automático al chat. | Correcto; detiene el audio, no registra caída y publica `ESTOY BIEN` como mensaje automático | Confirmación segura mediante `FallDetectionBloc`. Test: `test/fall_detection_bloc_test.dart`. Captura: `evidencias/deteccion_de_caidas/caso 5` |
| Detección de caídas | 6 - Sin respuesta | Código: `TEST`. Manual: simulando una caída y dejando terminar la cuenta regresiva en `0s`; se verifica el registro con GPS, el aviso crítico al Rescatista y el mensaje `ALERTA DE CAÍDA`. | Correcto; al llegar a 0 registra GPS y caída, publica `ALERTA DE CAÍDA` y activa estado visual + sonido en Rescatista | Reporte único al terminar la cuenta regresiva. Test: `test/fall_detection_bloc_test.dart`. Captura: `evidencias/deteccion_de_caidas/caso 6` |
| Posición en el mapa | 7 - Seguimiento | Código: `TEST`. Manual: entrando como Andinista, aceptando el permiso de ubicación, esperando 15 segundos y comprobando que el marcador del Rescatista se actualice sin recargar. | Correcto; publicación inicial y cada 15 s, `flutter_map` con OSM y actualización Realtime sin reconstruir la página | Publicación periódica y recepción Realtime. Test: `test/location_tracking_bloc_test.dart`. Captura: `evidencias/posicion_en_el_mapa/caso 7` |
| Posición en el mapa | 8 - Permiso negado | Código: `TEST`. Manual: entrando como Andinista y negando el permiso de ubicación; se verifica que aparezca la explicación y que la app no se cierre. | Correcto; se informa la necesidad del permiso en alta montaña, se detiene la publicación y el rol permanece activo | El permiso denegado mantiene activo el rol. Test: `test/location_tracking_bloc_test.dart`. Captura: `evidencias/posicion_en_el_mapa/caso 8` |
| Clima en la posición | 9 - Consulta del clima | Código: `TEST`. Manual: entrando como Rescatista y aplastando `Actualizar` para comprobar que aparezcan la temperatura en °C y el viento en km/h de la posición. | Correcto; `Actualizar` consulta Open-Meteo directamente con `Dio`, usando la coordenada rastreada y mostrando temperatura en °C y viento en km/h | Consulta de campos meteorológicos para las coordenadas rastreadas. Test: `test/weather_test.dart`. Captura: `evidencias/clima_en_la_posicion/caso 9` |
| Clima en la posición | 10 - Falla de la API | Código: `TEST`. Manual: desconectando el Wi-Fi y aplastando `Actualizar`; se verifica que salga el mensaje `No se pudo obtener el clima` y el botón `Reintentar`, sin que la app se cierre. | Correcto; timeout, desconexión u otro fallo termina en estado recuperable, muestra exactamente `No se pudo obtener el clima` y permite `Reintentar` sin cerrar la app | Fallos recuperables y reintento del clima. Test: `test/weather_test.dart`. Captura: `evidencias/clima_en_la_posicion/caso 10` |
| Chat | 11 - Mensajes en tiempo real | Código: `TEST`. Manual: abriendo el chat en ambos roles desde dispositivos diferentes, escribiendo un mensaje y aplastando `Enviar`; se verifica que llegue al otro chat sin recargar. | Correcto; ambos roles se conectan a INSERT de `messages` mediante Supabase Realtime y ven nuevos mensajes sin recargar | Historial y mensajes recibidos mediante Realtime. Test: `test/chat_bloc_test.dart`. Captura: `evidencias/chat/caso 11` |
| Chat | 12 - Historial y mensajes del sistema | Código: `TEST`. Manual: aplastando el acceso al chat después de generar mensajes y verificando que los anteriores estén en orden cronológico y que los mensajes del sistema se distingan visualmente. | Correcto; consulta el historial con orden ascendente, deduplica por id y presenta sistema separado de humanos | Orden cronológico y mensajes diferenciados. Test: `test/chat_bloc_test.dart`. Captura: `evidencias/chat/caso 12` |

Configuración de Supabase: `flutter test test/supabase_configuration_test.dart`
verifica la carga del recurso `.env` al iniciar y el rechazo de valores ausentes
o vacíos, usando datos de prueba sin conexión al servidor.

## Verificación integral del rediseño

- `flutter test`: 28 pruebas aprobadas, incluida la resistencia del chat con
  mensaje largo en una superficie de 320×568 px.
- `flutter analyze`: sin incidencias.
- Android API 35: revisión visual de selección de rol, panel Andinista, modo
  simulador, modal de caída, panel Rescatista, mapa, clima y chat. Capturas en
  `.impeccable/review/phone-role.png`,
  `.impeccable/review/phone-andinista.png`,
  `.impeccable/review/phone-simulator.png`,
  `.impeccable/review/phone-fall-alert.png`,
  `.impeccable/review/phone-rescatista.png`,
  `.impeccable/review/phone-weather.png` y
  `.impeccable/review/phone-chat.png`.
