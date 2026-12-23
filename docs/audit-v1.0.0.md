# Auditoría técnica previa a v1.0.0

Base de revisión: main tras PR-07 (`f20f3d2acf6a8648949317a2212cc8d64dacdc8fe1ed095529d4c7827268b76e`). Revisados los fuentes Swift de App, Core y Features, project.yml y workflows.

| Área | Hallazgo y control |
|---|---|
| Precisión | Decimal sin Double en cálculo; la representación Double se limita al indicador visual 0–100. Entrada estricta con límites documentados; división/rango comprobados. Se añade comprobación de fracciones periódicas con mantisas enteras para detectar redondeos aunque Foundation no los indique. |
| Datos | SwiftData local, CloudKit desactivado, dedup por acción, no por pulsación; rollback en fallos de escritura y alternativa sin historial si el almacenamiento no abre. |
| Privacidad | Sin telemetría, anuncios ni SDK de red. Manifiesto: sin seguimiento ni datos recogidos, razón CA92.1 para UserDefaults propios; copia local, enlace GitHub únicamente voluntario. OS backup, Siri y herramientas de usuario quedan fuera de la lógica de red del software. |
| Seguridad | Sin credenciales o certificados versionados; CI estático revisa tipos de archivo/patrones y dependencias. App sin permisos sensibles ni App Groups. GitHub Actions de lectura para CI/build; escritura limitada a publicación condicionada a tag de versión existente en main. |
| Rendimiento | Se evitan comprobaciones de magnitud donde no son necesarias; cálculo puntual sin red. XCTest mide 1.000 cálculos y diferencia de memoria en simulador. Medidas son de laboratorio, no métricas de iPhone físico. |
| Accesibilidad | Etiquetas descriptivas, Dynamic Type, tamaños táctiles, colores adaptativos, navegación nativa y prueba de auditoría de la calculadora. Se refuerza el contraste de etiquetas y el espacio de los controles. |
| Distribución | IPA iphoneos ARM64, estructura/Payload, versión, plataforma Mach-O, ausencia de firma/perfil, checksum, manifest y metadatos de Atajos verificados. La release definitiva no se publica todavía. |

## Límites de validación

La inspección estática comprueba que el código propio no abre conexiones de red por iniciativa propia; no equivale a una traza de paquetes del dispositivo. Falta modo avión en iPhone real firmado, verificación de VoiceOver real y disponibilidad de Atajos tras sideload. El mínimo iOS 17 se verifica en metadatos/compilación; los runtimes reales 17/18 no están cubiertos por la prueba en iOS 26.5. Los widgets se posponen por el riesgo de firma de extensiones y privacidad. La versión final requiere aprobación explícita.

Razón de UserDefaults: [documentación de Apple](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons).

La primera auditoría automática detectó contraste de tres botones nativos deshabilitados (Guardar, Copiar, Limpiar). Se comprueba explícitamente su estado para esa excepción específica de controles inactivos; el caso con cálculo válido vuelve a auditarse sin excepción. Además, se crea el directorio padre del almacén en primera ejecución, sin cambiar su URL o borrar historial.

La auditoría con resultado activo detectó área táctil aparente del indicador visual de proporción (no interactivo) y contraste de Copiar/Limpiar con estilos translúcidos. Se expone la proporción dentro de la etiqueta accesible del resultado y se retira el foco duplicado del indicador. Acciones de texto con fondos sólidos y área de 48 puntos; Liquid Glass se mantiene nativo en barras de navegación/pestañas. No se excluye ningún hallazgo de acciones activas de la prueba.

Evidencia de captura real, run 51209398601: los botones activos Copiar (blanco #FFFFFF sobre azul #004299) y Limpiar (negro #000000 sobre blanco #FFFFFF) tienen contraste calculado de los píxeles 9,38:1 y 21:1 respectivamente. Los hallazgos posteriores fueron textos detrás de la barra de navegación translúcida y un chip parcialmente fuera de pantalla durante desplazamiento. Se audita tanto la portada vacía (incluye chips visibles) como la consulta de cobertura completa, con acciones activas visibles y sin exclusiones en la segunda; no se afirma certificación de todas las posiciones durante scroll o VoiceOver real.

La auditoría de la consulta de cobertura detectó una etiqueta aislada `10.000` sin contexto lingüístico. Las filas complementarias ahora se exponen como un único elemento con etiqueta descriptiva (Restante / Porcentaje restante) y valor numérico separado, preservando la visualización. La prueba UI valida ambas parejas accesibles.
