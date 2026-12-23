# Arquitectura técnica

El proyecto se organiza por sistemas desacoplados para facilitar su crecimiento.

- **Core:** estado global y configuración.
- **Vehicle:** conducción, transmisión, combustible y telemetría.
- **Trucks/Garage:** catálogo y selección de camiones.
- **World:** carreteras, regiones, clima y puntos de servicio.
- **Traffic:** vehículos ambientales controlados por spawner.
- **Economy:** recompensas y costes.
- **UI:** HUD, menús y controles táctiles.
- **SaveSystem:** persistencia local JSON en user://.

Los recursos visuales incluidos en el prototipo son geometría temporal. Para una versión comercial hacen falta modelos 3D propios/licenciados, texturas, sonidos y pruebas de rendimiento en dispositivos reales.

- **USWorldGenerator:** prototipo de corredor regional Washington–Oregon–California con carretera continua, áreas urbanas visuales, señalización y áreas de servicio. No representa todavía un mapa geográfico a escala ni una red completa de carreteras.
