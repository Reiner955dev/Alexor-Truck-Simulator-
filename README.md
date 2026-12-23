# ALEXOR TRUCK SIMULATOR

Simulador de transporte por carretera para Android, desarrollado con Godot 4.3 y renderizador Compatibility. El proyecto crea sus propios sistemas, escenarios, interfaz y recursos; toma inspiración general del género de simulación de camiones.

## Sistemas incluidos en el prototipo

- Camión 3D provisional con física inicial, ruedas, luces y espejos.
- Cámaras exterior, interior y cinematográfica.
- Controles táctiles en pantalla y controles de teclado.
- HUD de velocidad y combustible.
- Mercado de fletes, contratos de prueba, recogida y entrega de carga.
- Remolque articulado experimental; requiere pruebas de estabilidad y ajuste.
- Perfiles múltiples con nombre de conductor, avatar, empresa y progreso.
- Gestión inicial de empresa: contratar conductor y adquirir garaje/camión.
- Progresión de carrera con experiencia, niveles y puntos de habilidad.
- GPS básico, estaciones de servicio, repostaje y descanso/fatiga.
- Corredor procedural de prueba con referencias regionales de Washington, Oregon y California.
- Tráfico ambiental reducido y uso de MultiMesh para agrupar elementos repetidos.

## Android

Se añadió el preset ARM64 y el flujo automatizado `.github/workflows/android-apk.yml`. Consulta [docs/ANDROID_BUILD.md](docs/ANDROID_BUILD.md) para saber dónde descargar el artefacto y qué pruebas siguen pendientes.

## Limitaciones conocidas

- El mapa es un corredor corto de demostración, no un mapa completo de Estados Unidos.
- La simulación de conducción, remolque, tráfico, economía y fatiga es inicial; no equivale a un simulador comercial completo.
- Los conductores contratados, la economía pasiva y la asignación avanzada de flota todavía requieren implementación.
- El rendimiento no se puede garantizar sin medirlo en dispositivos reales.
- Una compilación headless correcta no demuestra que el juego funcione perfectamente en Android físico.

## Estado de validación

Las pruebas de GitHub Actions validan importación y arranque headless. La APK debe generarse mediante el flujo Android y luego instalarse y probarse en un teléfono antes de considerarla lista para usuarios.
