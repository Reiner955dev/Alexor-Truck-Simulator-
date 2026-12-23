# ALEXOR TRUCK SIMULATOR

Simulador de transporte por carretera para Android, desarrollado con Godot 4.x. El diseño toma inspiración general del género de simuladores de camiones y crea sus propios sistemas, escenarios, interfaz y recursos.

## Jugabilidad implementada en el prototipo
- Camión 3D provisional con configuración 6x4 visual, ruedas, luces y espejos.
- Física inicial con VehicleBody3D y VehicleWheel3D (pendiente de validación en ejecución).
- Cámaras exterior, interior y cinematográfica.
- Controles táctiles y teclado.
- HUD de velocidad y combustible.
- Mercado de fletes con tres contratos de prueba.
- Recogida de carga al llegar al patio indicado.
- Mercancía visible en el remolque y entrega con recompensa.
- Tráfico ambiental y carretera procedural de prueba.
- Guardado local de dinero, combustible y odómetro.

## Próximos sistemas
- Remolque articulado con acoplamiento y desacoplamiento físico.
- Daños de camión/carga, multas, peajes y mantenimiento.
- Estaciones de servicio, descanso y gestión de conductor.
- Ciudades, empresas, garajes y mapa regional de Estados Unidos.
- Catálogo de camiones y remolques, personalización y progresión de empresa.
- Navegación GPS, rutas, estacionamiento de precisión y economía dinámica.
- Sonidos, modelos 3D finales, materiales PBR y optimización Android.

## Requisitos
- Godot 4.3.
- Renderizador Compatibility para compatibilidad móvil.
- Android SDK y plantillas de exportación de Godot para generar APK.

## Abrir el proyecto
Importa este repositorio desde Godot Project Manager seleccionando el archivo project.godot.

## Estado honesto
Este repositorio contiene un prototipo en desarrollo. Los contratos y la carretera son una demostración limitada, no un mapa completo de Estados Unidos. El remolque ya tiene un cuerpo rígido separado y una bisagra experimental para girar detrás del camión. La articulación, estabilidad y ruedas todavía necesitan pruebas en Godot; no se considera validada. No hay APK compilada ni pruebas en dispositivo Android confirmadas. Consulta docs/ROADMAP.md, docs/FREIGHT_AND_CARGO.md y docs/ANDROID_BUILD.md.
