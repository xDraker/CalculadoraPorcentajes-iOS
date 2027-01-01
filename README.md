<p align="center"><img src="Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="140" alt="Icono de Porcentajes"></p>

# Porcentajes para iOS

![iOS](https://img.shields.io/badge/iOS-17%2B-blue?logo=apple) ![Swift](https://img.shields.io/badge/Swift-6-orange?logo=swift) ![Offline](https://img.shields.io/badge/Offline-100%25-34A853) [![CI iOS](https://github.com/xDraker/CalculadoraPorcentajes-iOS/actions/workflows/ci.yml/badge.svg)](https://github.com/xDraker/CalculadoraPorcentajes-iOS/actions/workflows/ci.yml)


Calculadora de porcentajes nativa, sin publicidad y completamente offline. Las siete modalidades están disponibles con resultados instantáneos y diseño nativo.

## Requisitos

- iPhone y iPad con iOS/iPadOS 17 o posterior.
- SwiftUI y Swift 6.0. Xcode 26 o posterior y XcodeGen 2.42.0 o posterior para desarrollo.
- Nombre: Porcentajes · identificador: `com.xdraker.porcentajes` · versión: `1.1.2` (compilación 4).
- Formato predeterminado: español de Chile (`es_CL`).

## Compilación en Mac

```sh
brew install xcodegen
xcodegen generate --spec project.yml
open Porcentajes.xcodeproj
```

Selecciona el esquema Porcentajes y un simulador iPhone o iPad; pulsa Run. Para ejecutar pruebas selecciona Product > Test. La compilación de CI usa un simulador disponible y verifica además una app ARM64 de dispositivo sin firma. CI también valida el producto IPA de dispositivo sin firma; no lo publica como release automáticamente al fusionar.

## Organización

- **App:** punto de entrada y configuración.
- **Core:** cálculo Decimal, formato y persistencia.
- **Features:** calculadora, historial y ajustes.
- **Resources:** recursos gráficos propios.
- **Tests / UITests:** pruebas de unidad e interfaz.
- **scripts:** herramientas de compilación y validación.

`project.yml` es la fuente del proyecto Xcode. No se versionan proyectos generados, productos de compilación, certificados ni secretos. No se agregan dependencias de ejecución ni comunicaciones de red.

## Plan

1. Estructura y CI preliminar.
2. Motor Decimal y pruebas para siete modalidades.
3. Pantallas nativas y accesibilidad.
4. Historial local (SwiftData) y preferencias (AppStorage).
5. Identidad visual.
6. IPA ARM64 sin firma, automatización de CI y releases.
7. Atajos y evaluación de widgets opcionales.
8. Auditoría y optimización.
9. Pruebas finales y validación del IPA en iPhone real.

Cada etapa se revisa y fusiona únicamente después de las pruebas y autorización; la release definitiva requiere aprobación adicional.

## Motor de cálculo

- Entradas Decimal sin conversión a Double; formato chileno predeterminado (`100.000,25`) o internacional explícito (`100,000.25`).
- Hasta 38 cifras significativas y 38 posiciones fraccionarias en entrada; validación completa de separadores y signos. No se acepta notación científica en campos de usuario.
- Las siete modalidades aceptan valores negativos y porcentajes superiores a 100. El motor detecta divisiones por cero y errores de rango; conserva la precisión Decimal y marca pérdida de precisión detectada. El redondeo visual es independiente.

## Uso de la calculadora

Selecciona una modalidad y completa los campos de la frase. Usa las flechas del teclado para recorrer los campos en orden de lectura. La barra también permite cambiar el signo e insertar el separador decimal. Si un número admite dos interpretaciones, la app muestra la lectura activa y ofrece la otra. Por ejemplo, en formato chileno `0.125` significa 125. Toca «Usar 0,125» si querías una fracción.

Cada modalidad conserva su borrador durante la sesión. Puedes deshacer una limpieza antes de editar o cambiar de modalidad. «Ejemplo de cálculo» muestra los datos, la fórmula y los pasos. Cargar sus valores pide confirmación si hay un borrador actual y no guarda el ejemplo en el historial.

En ventanas de 900 puntos o más, los detalles y las acciones se sitúan junto al formulario. Los tamaños de accesibilidad conservan una columna y muestran la referencia, la cantidad y el porcentaje como texto. La regla gráfica mantiene la flecha en la cantidad y marca el 100% cuando se supera la referencia. Las barras de navegación y pestañas usan los materiales del sistema, incluido Liquid Glass en iOS 26.

«Copiar» usa el valor mostrado. Si la precisión elegida lo redondearía a cero, se muestran todos los decimales disponibles. Para otros resultados redondeados, «Copiar con más decimales» conserva las cifras del motor. Una división periódica sigue siendo aproximada.

## Historial y ajustes

Guardar o copiar registra el cálculo completo si el historial está activo; escribir no guarda registros. El historial puede recuperar resultados, marcar favoritos, copiar o eliminar individualmente, o limpiarse previa confirmación. SwiftData usa un contenedor local sin CloudKit. AppStorage conserva apariencia, separadores, decimales, háptica y porcentajes rápidos personalizados. Desactivar historial no elimina registros anteriores.

## Identidad visual

Icono original de porcentaje geométrico en azul, con variantes oscura y tintada para iOS. No utiliza imágenes de terceros. Las capturas de la interfaz provienen de las pruebas de simulador de GitHub Actions, no de maquetas.

## Capturas

Capturas históricas de iPhone 17 (iOS 26.5), anteriores a la interfaz actual: [calculadora e historial (auditoría)](https://github.com/xDraker/CalculadoraPorcentajes-iOS/actions/runs/51211265859) y [ajustes (identidad visual)](https://github.com/xDraker/CalculadoraPorcentajes-iOS/actions/runs/51199340516).

<p align="center">
  <img src="docs/screenshots/porcentajes-calcular.png" width="250" alt="Calcular cobertura del 90 por ciento, restante 10.000 y 10 por ciento">
  <img src="docs/screenshots/porcentajes-historial.png" width="250" alt="Historial con registro favorito">
  <img src="docs/screenshots/porcentajes-ajustes.png" width="250" alt="Ajustes de apariencia, formato numérico e historial">
</p>

## Generar o instalar el IPA preliminar

En **Actions → Build IPA sin firma → Run workflow**, selecciona la rama deseada. Al aprobar, descarga el artefacto `Porcentajes-ipa`: contiene `CalculadoraPorcentajes-iOS-v1.1.2.ipa` y su SHA-256. El flujo CI de cada PR también produce un artefacto verificable del candidato si todas las pruebas pasan.

Verifica la integridad antes de firmar (en Mac: `shasum -a 256 -c CalculadoraPorcentajes-iOS-v1.1.2.ipa.sha256`; en Windows, `Get-FileHash CalculadoraPorcentajes-iOS-v1.1.2.ipa -Algorithm SHA256` y compara el resultado). El paquete corresponde a `iphoneos` ARM64, no a simulador, y **no está firmado**. Necesitarás firmarlo e instalarlo usando una herramienta de sideloading compatible con tu cuenta y tu iPhone, respetando los requisitos de iOS. No se incluyen certificados ni perfiles. La validación física la realiza el usuario.

### Releases (solo tras autorización explícita)

El workflow **Release autorizada** se ejecuta al empujar un tag canónico de un commit de main o manualmente desde Actions, seleccionando `main` e indicando el tag exacto (p. ej., `v1.1.2`). Valida que coincida con la versión del proyecto y repite CI y empaquetado. En la ejecución manual crea el tag solo después de superar las pruebas, en el commit validado. Publica IPA, SHA-256, icono y notas; no publica al hacer merge ni sustituye una release existente. Ejecutar únicamente con autorización del lanzamiento.

## Siri y Atajos

En Atajos, busca la acción **Calcular porcentajes** de Porcentajes. Selecciona la modalidad y completa la frase con valores de texto. Los atajos anteriores conservan sus parámetros en el orden de la tabla. El resultado principal se devuelve como texto reutilizable en otras acciones y la respuesta hablada/mostrada incluye detalles complementarios cuando existen. El resultado utiliza los separadores y decimales de Ajustes. El campo **Formato de entrada** permite elegir Chileno, Internacional o Automático (predeterminado). En Automático, si un texto admite dos valores distintos (por ejemplo, `0.125`), el atajo se detiene indicando ambas interpretaciones; elige un formato explícito o escribe un valor inequívoco. No registra el cálculo en el historial al ejecutarse en segundo plano.

| Modalidad | Primer valor | Segundo valor | Tercero |
|---|---|---|---|
| Porcentaje de cantidad | Cantidad | Porcentaje | — |
| Qué porcentaje representa | Total | Parcial | — |
| Cantidad total | Parcial | Porcentaje | — |
| Descuento / aumento | Cantidad original | Porcentaje | — |
| Variación porcentual | Inicial | Final | — |
| Equivalencia | Cantidad conocida | Porcentaje conocido | Nuevo porcentaje |

Ejemplo: qué porcentaje representa, `100.000`, `90.000` con formato de entrada Chileno devuelve `90%` y explica el restante. Si usas Automático, escribe `100000` y `90000`. Los atajos existentes que reciben números agrupados ambiguos deben seleccionar explícitamente el formato de entrada. La app calcula localmente; la disponibilidad del reconocimiento de voz de Siri depende de iOS y del dispositivo, y la aparición de Atajos tras sideload debe verificarse en el iPhone real.

Los widgets se han evaluado y pospuesto para no condicionar v1.0.0 a la firma de extensiones. Véase [decisión técnica](docs/widgets-and-sideloading.md).

## Privacidad y calidad

La app no recopila ni transmite datos ni usa un SDK externo. Conserva cálculos en SwiftData local sin CloudKit, preferencias en UserDefaults del propio contenedor y copia local al portapapeles. El enlace a GitHub solo se abre al tocarlo. iOS controla la copia de seguridad del dispositivo y las funciones de Siri; no son sincronizaciones implementadas por Porcentajes. El [informe técnico de auditoría](docs/audit-v1.0.0.md) explica comprobaciones y límites.

## Validación final

El CI incluye la rotación en simuladores iPhone e iPad, persistencia entre relanzamientos, copia local y verificación del producto ARM64. Sigue la [lista de comprobación en iPhone real](docs/final-validation.md) antes de autorizar la versión candidata.
