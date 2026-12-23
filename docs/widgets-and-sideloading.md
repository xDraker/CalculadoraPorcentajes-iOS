# Evaluación de widgets y sideloading

La aplicación base v1.0.0 incluye App Intents en el ejecutable principal, sin una extensión adicional ni grupo de App Group. El IPA sigue siendo una sola aplicación sin firma. El cálculo usa el motor Decimal local; el reconocimiento de voz de Siri y la disponibilidad de Atajos dependen de iOS y de la firma realizada por el usuario.

## Opciones evaluadas

- **Abrir una modalidad directamente:** viable mediante WidgetKit y enlace profundo, pero introduce un target de extensión, identificador y firma propios. Atajos ya permite seleccionar modalidad sin ese target.
- **Favoritos:** requeriría compartir los datos del historial con la extensión mediante App Group y configurar sus entitlements. Los perfiles de sideloading pueden no soportarlos. Se evita ampliar el acceso del historial en esta versión.
- **Último cálculo:** además de App Group, exige opción explícita de privacidad, apagada por defecto, y tratamiento de contenido sensible en pantalla bloqueada. No se muestra ninguno en v1.0.0.

Se pospone WidgetKit a una etapa opcional posterior al lanzamiento, sin bloquearlo. Si se añade, el proyecto debe conservar una variante sin extensiones ni App Groups, y verificar tanto la firma de cada target como el consentimiento para mostrar cálculos. No se añade servicio de red ni sincronización.

Referencia: [estrategia WidgetKit de Apple](https://developer.apple.com/documentation/widgetkit/developing-a-widgetkit-strategy/).
