# Sistema de carga y transporte

ALEXOR implementa mecánicas originales inspiradas en simuladores de transporte de larga distancia. No utiliza código, marcas, mapas ni recursos propietarios de American Truck Simulator.

## Bucle de trabajo
1. Consultar ofertas de empresas de transporte.
2. Aceptar un contrato con origen, destino, mercancía y pago estimado.
3. Conducir hasta el patio de recogida.
4. Cargar mercancía visible en el remolque.
5. Transportarla hasta el destino.
6. Completar la entrega y cobrar según distancia, tipo de carga y estado.

## Primera implementación
- Mercado local de tres contratos de prueba.
- Estados de contrato: libre, camino a recogida, carga a bordo y camino a entrega.
- Carga visible temporal mediante cajas 3D.
- Recompensa por distancia y multiplicador de mercancía.
- Guardado de saldo, combustible y odómetro ya existente.

## Sistemas siguientes
- Remolques articulados con física y acoplamiento/desacoplamiento real.
- Empresas y terminales por región.
- Catálogo de remolques, tipos de carga y compatibilidad.
- Daño de mercancía, multas, peajes, descanso y fatiga opcional.
- GPS, navegación, rutas, pesaje y estacionamiento de precisión.
- IA de tráfico avanzada, economía dinámica y progresión de empresa.

Los contratos, ubicaciones y distancias actuales son datos de prototipo sobre una carretera de prueba, no un mapa completo de Estados Unidos. La física articulada, el mapa regional y la validación Android siguen pendientes.
