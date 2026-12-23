# Hoja de ruta de ALEXOR TRUCK SIMULATOR

## Fase 1 — Prototipo de conducción
- [x] Proyecto Godot y escena inicial.
- [x] Camión provisional, ruedas visibles y tres cámaras.
- [x] HUD y controles táctiles básicos.
- [ ] Validación de física y ejecución headless.\n- [x] Perfiles de conductor múltiples con nombre, sexo del personaje, avatar, empresa, logotipo y camión preferido.

## Fase 2 — Conducción y vehículo
- [x] Base VehicleBody3D / VehicleWheel3D.
- [ ] Afinar transmisión, torque, frenado, dirección y suspensión mediante pruebas.
- [ ] Sonidos de motor, neumáticos, aire y ambiente.
- [ ] Daño, mantenimiento y desgaste.

## Fase 3 — Mundo de Estados Unidos
- [x] Carretera procedural de prueba y señalización básica.
- [x] Vegetación y tráfico provisional.
- [x] Tres zonas regionales provisionales: Washington, Oregon y California.\n- [x] Áreas urbanas visuales de Seattle, Portland y Sacramento.\n- [x] Señalización regional, áreas de servicio visuales y vegetación de carretera.\n- [ ] Cruces, rampas de salida y carreteras secundarias transitables.
- [x] Áreas de servicio y descanso representadas visualmente (sin interacción todavía).\n- [x] Repostaje y descanso básicos en áreas de servicio.\n- [ ] Peajes, básculas y controles de peso funcionales.
- [ ] Carga y descarga de regiones por sectores para rendimiento móvil; la versión actual mantiene el mapa cargado.

## Fase 4 — Fletes y mercancías
- [x] Mercado inicial de tres contratos.
- [x] Recogida automática al llegar al patio de carga.
- [x] Carga visible provisional y entrega con recompensa.
- [ ] Remolques articulados con acoplamiento/desacoplamiento físico.
- [ ] Más tipos de carga, remolques compatibles y animaciones de carga.
- [ ] Daño de mercancía, penalizaciones, multas y contratos especiales.
- [x] Perfil de empresa con contratación básica de conductores y compra de garajes/camiones.\n- [x] Experiencia, niveles y puntos de habilidad por entregas.\n- [ ] Asignación de conductores a camiones y simulación de ingresos automáticos.

## Fase 5 — Simulación de carretera
- [x] GPS básico con distancia, indicación y tiempo estimado para contratos activos.\n- [ ] Navegación con rutas alternativas, cruces y red secundaria.
- [ ] Normas de tráfico, semáforos, límites, multas y peajes.
- [x] Fatiga básica por distancia y reinicio al descansar.\n- [ ] Ciclo de descanso, reloj de simulación y sanciones configurables.
- [ ] Clima dinámico, lluvia, niebla y superficies variables.
- [ ] IA de tráfico con adelantamientos y comportamiento por carril.

## Fase 6 — Android y calidad
- [x] Orientación horizontal y controles táctiles iniciales.
- [ ] UI adaptable y ajustes gráficos.
- [x] Primera optimización: MultiMesh para vegetación, marcas viales y edificios; menos tráfico y sombras desactivadas.\n- [ ] Perfil de rendimiento seleccionable para Android modestos y medición FPS/memoria.
- [ ] Modelos finales, cabina interactiva, texturas y audio con licencias.
- [ ] Exportación APK ARM64.
- [ ] Pruebas en dispositivos Android reales y corrección de errores.

## Criterio de finalización
Una casilla solo se marca como terminada cuando el sistema está integrado y validado. Una APK no se considera lista hasta que se exporte correctamente y se pruebe en un dispositivo.
