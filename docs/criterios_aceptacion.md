# Criterios de Aceptación (Cotopaxi & Chimborazo)

## Selección de Rol
- **Criterio 1 - Entrar con un rol:** Dado que la app muestra "Entrar como Andinista" o "Entrar como Rescatista", cuando se presiona uno de los 2 botones, entonces se abre la pantalla correspondiente a ese rol.
- **Criterio 2 - Salir del rol:** Dado que el usuario está en la pantalla con su rol, cuando presiona "Salir", entonces vuelve a la pantalla de inicio y se detiene por completo el envío de ubicación GPS.

## Detección de Caídas (Rol Andinista)
- **Criterio 3 - Lectura del sensor:** Dado que el andinista tiene abierta su pantalla, cuando el teléfono se mueve (o se ajusta el simulador), entonces se ve la lectura del acelerómetro actualizándose en tiempo real y la indicación explícita de si es `REAL` o `SIMULADA`.
- **Criterio 4 - Posible caída:** Dado que el andinista tiene abierta su pantalla, cuando se detecta una caída (con el sensor real o con el botón `SIMULAR CAÍDA`), entonces aparece una cuenta regresiva de **20 segundos** con un botón que dice `ESTOY BIEN` y alarma sonora al 100% de volumen.
- **Criterio 5 - El andinista está bien:** Dado que la cuenta regresiva está en curso, cuando el andinista presiona `ESTOY BIEN`, entonces no se avisa al rescatista como emergencia, se detiene la alarma y en el chat se envía un mensaje automático indicando que el andinista está bien.
- **Criterio 6 - Sin respuesta:** Dado que la cuenta regresiva está en curso y llega a `0s`, entonces se guarda el evento en Supabase con la posición GPS, el rescatista ve un aviso crítico en su pantalla (con audio al 100%) y en el chat aparece un mensaje del sistema con la alerta.

## Posición en el Mapa
- **Criterio 7 - Seguimiento:** Dado que el andinista abre su pantalla y acepta el permiso de ubicación, entonces su posición se guarda en Supabase cada **15 segundos** y el marcador se mueve en el mapa (`flutter_map` + OpenStreetMap) del rescatista en tiempo real sin recargar la pantalla.
- **Criterio 8 - Permiso negado:** Dado que el andinista niega el permiso de ubicación, entonces se muestra un mensaje explicando por qué se necesita este permiso en alta montaña y la app no se cierra.

## Clima en la Posición del Andinista (Rol Rescatista)
- **Criterio 9 - Consulta del clima:** Dado que existe una posición registrada del andinista, cuando el rescatista abre su pantalla y presiona "Actualizar", entonces se muestra la temperatura (`°C`) y velocidad del viento (`km/h`) en esa coordenada usando Open-Meteo.
- **Criterio 10 - Falla de la API:** Dado que la consulta del clima falla (sin internet, timeout o error HTTP), cuando el rescatista mira la tarjeta del clima, entonces se muestra exactamente `'No se pudo obtener el clima'` con un botón de `'Reintentar'` y la app no se cierra.

## Chat en Tiempo Real
- **Criterio 11 - Mensajes en tiempo real:** Dado que los 2 roles tienen el chat abierto en diferentes dispositivos, cuando uno envía un mensaje, entonces el otro lo ve sin recargar la pantalla.
- **Criterio 12 - Historial y mensajes del sistema:** Dado que existen mensajes guardados en Supabase, cuando el usuario abre el chat, entonces se ven los mensajes anteriores en orden cronológico y los mensajes del sistema se distinguen visualmente de los escritos por las personas.
