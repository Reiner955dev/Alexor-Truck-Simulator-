# ALEXOR TRUCK SIMULATOR

Proyecto de simulador de camiones para Android, desarrollado con Godot 4.x.

## Objetivo de la primera versión
- Escena 3D de conducción de prueba.
- Camión provisional conducible.
- Cámaras interior, exterior y cinematográfica.
- Controles táctiles y teclado para pruebas.
- HUD con velocidad y combustible básico.
- Base modular para mapa de Estados Unidos, tráfico, garaje, economía, misiones, clima y guardado.

## Requisitos
- Godot 4.3 o posterior (rama 4.x).
- Renderizador Compatibility para ampliar compatibilidad Android.
- Android SDK y plantillas de exportación de Godot para generar APK.

## Abrir
Importar este repositorio desde el Project Manager de Godot seleccionando el archivo project.godot.

## Estado
Fase 0: estructura inicial del proyecto. Los modelos, sonidos y escenarios finales se integrarán en fases posteriores. No se considera una APK compilada hasta que el workflow o una exportación local termine correctamente.

## Estructura
- scenes/: escenas del juego.
- scripts/: lógica de conducción y UI.
- assets/: modelos, texturas y audio.
- docs/: arquitectura y hoja de ruta.
- .github/workflows/: automatización de validación y exportación.

## Sistemas incluidos en el repositorio
- Estado de partida y combustible.
- Guardado local JSON.
- Cálculo de economía y recompensas.
- Catálogo inicial de camiones.
- Spawner de tráfico ambiental.
- Misiones de entrega y controlador base de clima.
- Workflow de GitHub Actions para validación headless.

Consulta `docs/ANDROID_BUILD.md` para la ruta de exportación. La APK aún no está compilada ni probada.
