# Historial: paginación y validación

Seguimiento de P2-06, P2-07 y del rendimiento del historial en PR-06/08 de la auditoría nativa del 31/12/2026.

## Comportamiento

- Cada consulta devuelve como máximo 50 cálculos. Los favoritos se filtran antes de aplicar el desplazamiento y el límite. La consulta obtiene el número de coincidencias sin recuperar sus modelos.
- La fecha descendente y el UUID como desempate proporcionan un orden estable en un conjunto que no cambia. No se añade ningún campo al modelo ni se eliminan registros por antigüedad o cantidad.
- La página conserva las instantáneas ya decodificadas, no los modelos de SwiftData. Los cambios de formato, tema y composición no requieren decodificar de nuevo el JSON.
- El usuario puede ir a la página anterior, siguiente, primera o última. Cambiar el filtro vuelve a la primera página; eliminar un registro o quitar un favorito ajusta la página si ya no existe.
- Se actualiza al abrir Historial, al cambiar el filtro y tras guardar en el mismo contexto mientras Historial está abierto. Al salir de la pestaña se descartan las filas decodificadas de pantalla. Una consulta fallida muestra Reintentar en vez de afirmar que el historial está vacío.
- Las acciones de copiar, recuperar, marcar favorito, eliminar y limpiar todo siguen disponibles. Un registro ilegible no se elimina automáticamente. Limpiar todo requiere la misma confirmación, incluso cuando el filtro de favoritos está vacío.

## Pruebas

Las nuevas pruebas de `HistoryTests.swift` están preparadas para Xcode. **No se han ejecutado en iOS en esta revisión.**

1. Fechas idénticas, páginas completas e incompletas, identidades sin duplicados, favoritos y navegación repetida.
2. Eliminación y cambio de favoritos en la última página, ajuste de índice, borrado global y acción sobre un registro que ya no existe.
3. Historial con favoritos vacíos e instantáneas dañadas. La prueba comprueba que las filas siguen presentes hasta su eliminación explícita.
4. Store temporal en disco con 1.000 y 10.000 cálculos. Comprueba primera, intermedia y última página, el límite, el filtro y el recuento intacto.
5. Medición opcional de tiempo y memoria (XCTest Metrics) con 1.000, 10.000 o 50.000 registros. Configura `PORCENTAJES_HISTORY_STRESS` con `1000`, `10000` o `50000` en la acción Test de Xcode y ejecuta `testPagedHistoryPerformanceWithConfiguredSize`. La preparación del store queda fuera de la región medida. Se omite esta prueba en la CI normal, para no añadir un coste elevado e impredecible.

## Pendiente en Apple

- Ejecutar la suite nativa y comprobar que el backend SwiftData cumple OFFSET/LIMIT y el orden de UUID en los sistemas soportados.
- Comprobar que guardar desde Calcular, cambiar de pestaña, favoritos, recuperar y eliminar actualizan la lista. Recorrer los botones de página con VoiceOver y probar Dynamic Type AX5.
- Comparar con el PR #15 previo a esta intervención usando el mismo dispositivo, cuentas sintéticas y tamaño de muestra. Medir la carga inicial, navegar al final y volver, marcar favorito y limpiar. Registrar tiempo, memoria máxima y tiempos del hilo principal con Instruments. El límite de consulta no demuestra por sí solo una memoria máxima del proceso ni elimina el coste del desplazamiento en el store.
