# Registro de cambios

## En desarrollo — objetivo v1.0.0

### PR-01: estructura base

- Proyecto SwiftUI universal para iOS 17+, generado mediante XcodeGen.
- Identidad de paquete, versión y configuración es-CL.
- Pantalla provisional en español.
- Estructura para cálculo, formato, persistencia, historial y ajustes.
- CI macOS para compilar, probar en simulador y verificar el producto ARM64 sin firma.

Sin funciones de cálculo ni publicación en esta etapa.

### PR-02: motor de cálculo

- Siete modalidades porcentuales con operaciones Decimal comprobadas.
- Restante y porcentaje restante para coberturas; diferencias de aumento y descuento.
- Entrada y salida es-CL, estilo internacional explícito, precisión y errores de rango.
- Pruebas de fórmulas, signos, valores grandes, cero, separadores y redondeo visual.

### PR-03: interfaz nativa

- Siete modalidades, campos dinámicos y resultado instantáneo con información complementaria.
- Porcentajes rápidos, teclado decimal y cierre, signo, copiar y limpiar.
- SwiftUI adaptable con etiquetas de accesibilidad, colores de sistema y estilos Liquid Glass disponibles desde iOS 26.
- Pruebas de modelo y de cobertura desde la interfaz.
