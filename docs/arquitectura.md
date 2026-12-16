# Arquitectura y Separación de Responsabilidades

1. **Capas por Feature (`lib/features/<modulo>/`):**
   - `domain/`: Entidades (`Equatable`), interfaces de repositorio (`abstract class`) y casos de uso. Prohibido importar `flutter`, `sensors_plus`, `geolocator`, `supabase_flutter` o `dio`.
   - `data/`: `datasources/` (única capa que accede al hardware y APIs externas), `models/` y `repositories/`.
   - `presentation/`: `bloc/`, `pages/` y `widgets/`. La UI solo despacha eventos al BLoC y renderiza estados.
2. **Aislamiento de Dependencias:**
   - La UI nunca accede directamente al acelerómetro ni al GPS.
   - Supabase nunca consulta ni hace proxy de la API de clima; `WeatherRemoteDataSource` consulta directamente a Open-Meteo desde Flutter usando `Dio`.
3. **Identificadores Quemados (Sin Auth):**
   - `expedition_id = 'EXP-COTOPAXI-01'`
   - Coordenadas por defecto Cotopaxi (Refugio José Ribas): `-0.6772, -78.4366`
   - Coordenadas referencia Chimborazo (Refugio Carrel): `-1.4693, -78.8169`
