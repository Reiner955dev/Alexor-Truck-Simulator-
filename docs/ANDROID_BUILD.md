# Compilación Android

## Compilación automatizada

El repositorio incluye el preset **Android** y el flujo de GitHub Actions `.github/workflows/android-apk.yml`. Cada push a `main` o a la rama de seguridad, cada pull request hacia `main` y cada ejecución manual intenta:

1. Instalar Java 17, Android SDK 35 (Android 15) y los paquetes compatibles con Godot 4.3.
2. Instalar Godot 4.3 y sus plantillas de exportación coincidentes.
3. Importar el proyecto y compilar todos los scripts GDScript. La comprobación de scripts no sustituye la ejecución gráfica en un dispositivo.
4. Exportar una APK de depuración para ARM64.
5. Publicar la APK como artefacto de GitHub Actions durante 14 días.

La APK se descarga desde la ejecución del flujo, en **Actions → Android APK build → Artifacts**. Una ejecución correcta debe terminar con estado `success` y contener el artefacto `Alexor-Truck-Simulator-Android-APK`.

## Firma y publicación

La compilación automatizada produce una APK de depuración para pruebas. No es una versión firmada para distribución pública. Para publicar, debe configurarse una clave de firma de lanzamiento de forma segura fuera del repositorio y almacenarse como secretos protegidos; nunca subir contraseñas o archivos de claves al control de versiones.

## Pruebas pendientes después de compilar

- Instalar la APK en un dispositivo Android físico.
- Comprobar inicio, creación/selección de perfiles, guardado y carga.
- Revisar controles táctiles, escala de interfaz y cámaras.
- Medir FPS, memoria, temperatura y estabilidad durante sesiones prolongadas.
- Corregir cualquier problema observado y repetir la compilación.

La validación headless no sustituye las pruebas reales en un teléfono. La calidad y el rendimiento dependen del dispositivo y de las escenas cargadas.


## Compatibilidad Android del APK

- ABI incluidas: ARMv7 (32 bits) y ARM64 (64 bits).
- Android mínimo configurado: API 23 (Android 6.0).
- Target SDK: API 34, límite validado por Godot 4.3.
- No existe compatibilidad universal garantizada: dispositivos muy antiguos, procesadores no ARM, ROM modificadas, falta de espacio, controladores gráficos o requisitos del fabricante pueden impedir la instalación o ejecución.
- El APK de CI es de depuración; no es un paquete firmado para distribución en Google Play.
- API 34 permite instalar en versiones Android posteriores, pero no equivale a cumplir las políticas de publicación de Google Play vigentes en el futuro.
