# Social Arcade — Creator Studio integrado

Creator Studio y el centro de transmisiones forman parte de la aplicación Social Arcade (com.socialarcade.app). No se requiere instalar una segunda APK para iniciar o administrar directos.

## Experiencia de directo
- Entrada desde el menú del perfil y la pestaña Directos.
- Cambio a orientación horizontal al entrar y restauración de orientación al salir.
- Diseño de transmisión con área principal y chat lateral.
- Panel de herramientas para título, categoría, privacidad, moderación y controles.
- La interfaz actual es una base visual. No simula transmisiones ni mensajes reales.

## Fases pendientes de integración
1. Backend dedicado de Social Arcade y configuración segura.
2. Google OAuth, correo, sesiones y reserva única de @usuario.
3. Perfiles, seguidores, feed y búsqueda.
4. Subida de medios, almacenamiento privado, publicaciones y hashtags.
5. Chat de directos en tiempo real, historial, límites y moderación.
6. Vídeo en vivo con proveedor de streaming, ingestión, reproducción y reconexión.
7. Roles de creador/moderador, reportes, bloqueo y seguridad.
8. Notificaciones, analíticas, Coin como reacción y herramientas de comunidad.
9. Pruebas Android, accesibilidad, rendimiento, seguridad y publicación.

## Arquitectura y seguridad
- Crear un proyecto Supabase independiente para Social Arcade. No modificar LinErse ni el proyecto antiguo de simulador.
- Google puede ser el proveedor de inicio de sesión en ambas apps, pero los datos de Social Arcade se mantienen independientes.
- Si se requiere exactamente el mismo identificador de usuario entre productos, se debe definir una estrategia central de identidad antes de conectar Auth.
- Activar RLS en todas las tablas. No incluir claves service-role en APK.
- Usar buckets privados y URLs firmadas para medios.
- Supabase Realtime sirve para eventos y mensajes, no para transportar vídeo en directo. El vídeo necesita un proveedor de streaming dedicado.

## Compilación
La compilación Android publica únicamente la APK principal: gradle --no-daemon :app:assembleDebug
