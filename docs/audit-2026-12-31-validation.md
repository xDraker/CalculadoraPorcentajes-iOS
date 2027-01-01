# Validación de la auditoría de Porcentajes (31/12/2026)

El plan complementa la revisión 1.1.1 de `43d54ed` y el PR #15. No constituye una aprobación de CI ni una nueva versión.

## Cobertura y evidencia automatizada

| Área | Comprobación |
|---|---|
| Precisión | Valores no nulos, copia íntegra, resultados negativos y decimales 0/2/6/12 |
| Entrada y Atajos | Separadores ambiguos, orden de operandos, formatos chileno/internacional, equivalencia 180 y total 300 |
| Interfaz | Siete modos en claro y oscuro, resultados, orden y captura de cada operación |
| Dynamic Type | AX1, AX3 y AX5; acceso a resultado y acciones |
| iPhone/iPad | Rotación con operación completa y campo activo |
| Historial | Persistencia, favoritos, recuperación, ausencia de almacenamiento y grandes volúmenes |
| Resiliencia | Fallo inyectado del almacén primario y fallo total; cálculo sin guardar |
| Rendimiento | Métricas nativas de 1.000+ operaciones en siete modalidades y divisiones periódicas |
| Distribución | CI macOS, compilación simulador/dispositivo, comprobación de IPA y SHA-256 |

Los argumentos de fallo del almacenamiento solo actúan con `--ui-testing` en Debug. No borran ni dañan datos reales. La prueba de contingencia no sustituye probar un fallo real de almacenamiento en un dispositivo.

Las capturas de XCTest se exportan como artefactos del workflow `CI iOS`, incluidas ejecuciones manuales. Registrar el SHA del commit, el identificador del run, los modelos/runtimes y sus resultados. No reemplazar imágenes históricas con mockups ni declarar la auditoría cerrada si las pruebas no se ejecutaron.

## Matriz manual pendiente, antes de publicar

- iOS 17, 18 y 26 con dispositivo o simulador realmente disponible; indicar versión y modelo, sin atribuir cobertura a runtimes no instalados.
- iPhone compacto, estándar y grande; iPad vertical/horizontal y ventanas estrechas o multitarea; mantener valores y resultado durante cambios de tamaño.
- VoiceOver en los siete modos, campo activo, error, resultado, representación, acciones, ejemplos, historial y ajustes. Revisar contraste aumentado, texto en negrita, reducir transparencia y AX1/AX3/AX5.
- Teclados es_CL y en_US (incluido físico si está disponible): pegar 1.234,56 / 1,234.56 / 0.125, resolver ambigüedad, navegar anterior/siguiente y editar en medio de una cifra.
- Atajos: ejecutar los siete modos, verificar orden de campos y seleccionar explícitamente el formato al usar agrupaciones ambiguas. Confirmar que un valor ambiguo en automático se detiene y que los valores no ambiguos funcionan.
- Modo avión desde arranque en frío, Wi-Fi apagado: reproducir la tabla de `docs/final-validation.md`, copiar/pegar el valor mostrado y completo, registrar y recuperar favoritos, editar preferencias y probar los ejemplos. No considerar Siri un servicio con disponibilidad garantizada offline.
- Instruments: escritura continua, navegación, historial masivo, borrado, lanzamiento en frío; repetir la misma carga antes/después, registrar cifras, versión y hardware. Las métricas XCTest no demuestran por sí solas ausencia de fugas.

Usar [validación física](final-validation.md) y anexar resultados reales por escenario: aprobado / fallo / no ejecutado, más evidencia. No fusionar cambios que no superen las pruebas nativas acordadas. Una nueva publicación requiere autorización independiente.
