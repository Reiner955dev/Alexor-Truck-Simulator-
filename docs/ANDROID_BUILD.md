# Compilación Android

La APK todavía no se ha generado ni validado. Para exportar desde Godot 4.x:

1. Instalar las plantillas de exportación de la misma versión de Godot usada para abrir el proyecto.
2. Configurar Android SDK, Platform Tools, Build Tools y JDK compatibles con esa versión de Godot.
3. En Godot, abrir **Proyecto → Exportar**, añadir el preset Android y configurar el identificador de paquete.
4. Probar primero una APK debug ARM64 en un dispositivo Android físico.
5. Revisar controles táctiles, escalado, memoria, temperatura y estabilidad antes de publicar.

No guardar claves de firma ni contraseñas en el repositorio. Para una versión de distribución, configurar la firma fuera del control de versiones y proteger los secretos en el entorno de publicación.
