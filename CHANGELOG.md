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
