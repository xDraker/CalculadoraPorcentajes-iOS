# Registro de cambios

## v1.1.2 (compilación 4)

- Precisión Decimal, redondeo sin falsos ceros y copia con más decimales.
- Confirmación explícita de separadores ambiguos en calculadora y Atajos; borradores por modalidad y deshacer.
- Historial paginado con SwiftData, favoritos y recuperación de datos; cálculo disponible incluso si falla el almacenamiento local.
- Interfaz adaptativa, contraste y accesibilidad, representación proporcional y confirmación al cargar ejemplos; porcentajes rápidos preservados.
- Validación automatizada de los siete modos en claro y oscuro, Dynamic Type, rotación iPhone/iPad, almacenamiento y paquete IPA ARM64 sin firma.
- No añade dependencias de ejecución ni comunicaciones de red. Compatible con iOS/iPadOS 17+; la instalación, VoiceOver y Atajos en dispositivos físicos requieren comprobación manual.

## v1.1.1 (compilación 3)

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

### PR-04: historial, favoritos y ajustes

- Pestañas Calcular, Historial y Ajustes con SwiftData local, sin CloudKit.
- Registro explícito al guardar/copiar, deduplicación consecutiva, recuperación, favoritos, borrado individual y limpieza confirmada.
- AppStorage: apariencia, decimales, formato, miles, háptica, historial y porcentajes rápidos personalizados.
- Copia local y manejo de indisponibilidad del almacenamiento sin bloquear el cálculo.

### PR-05: identidad visual

- Icono de porcentaje original azul de 1024 × 1024, opaco; variantes oscura y tintada.
- Catálogo de assets y verificación de icono integrado en la compilación.
- README con icono y badges; capturas de la interfaz obtenidas de XCUI.

### PR-06: CI, IPA y releases

- Workflow de compilación de dispositivo reutilizable, ejecución manual y empaquetado Payload de iphoneos ARM64 sin firma.
- Validación de ZIP, binario, versión, Bundle ID, estructura, firma ausente, icono y SHA-256.
- CI simulado y empaquetado real; pruebas negativas de paquete.
- Release exclusivamente mediante tag canónico autorizado perteneciente a main y CI aprobado; permisos mínimos, sin duplicados.

### PR-07: Siri y Atajos

- App Intent en el target principal para las siete modalidades, salida textual Decimal y respuesta complementaria.
- Respeta preferencias numéricas, funciona sin abrir la app ni guardar historial, no añade conexiones ni extensiones.
- Widgets evaluados y pospuestos por compatibilidad de firma y privacidad.

### PR-08: auditoría y optimización

- Manifiesto de privacidad local CA92.1 y auditoría automatizada de APIs de red, dependencias y credenciales.
- Verificación del manifiesto y App Intents incluidos en IPA.
- Detección de fracciones periódicas sin depender del redondeo de Foundation y comprobaciones de rangos; optimización de verificaciones de orden.
- Contraste reforzado, controles SwiftUI y prueba de accesibilidad; medición de cálculo y memoria.

### PR-09: validación final previa a v1.0.0

- Pruebas automatizadas de rotación iPhone e iPad, persistencia real entre relanzamientos, favoritos, apariencia oscura y copia local.
- Capturas de la interfaz auditada, lista de verificación de instalación y pruebas offline.
- IPA preliminar generado por CI y verificable; lanzamiento definitivo pendiente de autorización y prueba física.

### PR-10: ejemplos interactivos

- Ejemplo original para cada una de las siete modalidades, con campos, operación, resultado y detalles.
- Vista nativa compacta: consultar sin modificar el cálculo; cargar de forma explícita, sin guardar el historial.
- Pruebas de carga y formato para todos los ejemplos y regresión de interfaz.

### PR-11: ejemplos directos y representación

- Ejemplo integrado debajo de los controles, sin botón de navegación ni hoja modal.
- Representación proporcional en vivo y en cada ejemplo, escala real, etiquetas y marcador de referencia para valores superiores al 100%; no dibuja barras inválidas para valores negativos o referencias cero.
- Pruebas de representación, cambio de modalidad, carga de ejemplo y regresiones de la interfaz.

### PR-12: representación gráfica con flecha

- Regla visual con flecha en la cantidad exacta, escala de 0 al total y porcentaje dentro del tramo coloreado; transfiere la etiqueta fuera del tramo cuando no cabe.
- Marca del 100% para cantidades superiores a la referencia; pruebas de posiciones, extremos y tamaños.


### PR-13: interfaz de frases editables y v1.1.0

- El menú y los campos siguen la secuencia funcional de las siete calculadoras de referencia; los ejemplos utilizan los mismos campos.
- Se mantienen los índices canónicos, las operaciones Decimal, las preferencias, el historial, los atajos y la gráfica sobre las acciones.
- Regresiones de orden de campos, resultados de las siete modalidades y restauración de snapshots.
- Descripción breve y frase editable para cada modalidad, con resultado instantáneo azul dentro de la frase y sin repetirlo debajo. Diseño adaptativo, etiquetas VoiceOver, teclado y regla visual conservados.
- Versión de desarrollo 1.1.0, build 2, mismo Bundle ID, persistencia local y reglas de publicación (sin release automático).
- Los campos numéricos crecen con el contenido y Dynamic Type; la prueba de iPad espera el arranque del simulador antes de ejecutar las pruebas.

### PR-14: ejemplo desplegable

- «Ejemplo de cálculo» se inicia contraído debajo de las acciones; el encabezado completo alterna entre mostrar y ocultar el contenido.
- Conserva la fórmula, los datos, la gráfica y la carga explícita del ejemplo, sin modificar el cálculo actual ni guardar historial al abrir o cerrar.
- Pruebas de ambos estados, accesibilidad y conservación del cálculo. Versión 1.1.1 (compilación 3).
