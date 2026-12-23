# Validación previa a v1.0.0

## Automatizada

CI macOS prueba la aplicación en iPhone y la rotación con cálculo en iPad; compila para iphoneos ARM64 y verifica estructura Payload, Info.plist, versión, identificador, icono, manifiesto de privacidad, metadatos de Atajos, ausencia de firma y SHA-256. Las pruebas cubren el motor Decimal, los siete modos, errores y precisión, formato, historial local, favoritos, persistencia entre relanzamientos, copia y accesibilidad. El resultado de cada ejecución se consulta en Actions; esta lista no sustituye el resultado real del CI.

## Prueba física (pendiente, a cargo del usuario)

1. Descarga el artefacto `Porcentajes-ipa` de CI de main; comprueba SHA-256 con el archivo adjunto.
2. Firma e instala el IPA de dispositivo con tu herramienta de sideloading y una cuenta/perfil válidos. No es un IPA firmado para instalación directa.
3. Activa modo avión y desactiva Wi-Fi si sigue habilitado. Abre Porcentajes y comprueba los casos de la tabla usando formato chileno.
4. Copia un resultado y pégalo en Notas; verifica Limpiar, porcentajes rápidos, signo, coma decimal y cierre del teclado.
5. Guarda un cálculo, márcalo favorito, cierra completamente la app y ábrela; recupera el registro. Desactiva el historial y comprueba que no registra cálculos nuevos; reactivarlo no borra los anteriores.
6. Cambia a modo oscuro y claro, verifica contraste, rota el iPhone y prueba los tamaños de texto y VoiceOver. Si tienes iPad, repite allí.
7. En Atajos busca «Calcular porcentajes» y prueba uno de los casos; la ejecución de la acción no requiere red, aunque los servicios de voz y registro de Siri dependen de iOS. Comprueba disponibilidad con la firma elegida.
8. Informa cualquier problema antes de publicar la versión estable.

| Modalidad | Valores | Resultado esperado |
|---|---|---|
| Porcentaje de cantidad | 200; 19 | 38 |
| Qué porcentaje representa | 100.000; 90.000 | 90%; restante 10.000; porcentaje restante 10% |
| Cantidad total | 90; 30 | 300 |
| Descuento | 200; 19 | 162 |
| Aumento | 200; 19 | 238 |
| Variación porcentual | 80; 100 | 25% |
| Equivalencia | 100; 20; 30 | 150 |

## Límites de evidencia

La auditoría estática no detecta conexiones de red explícitas en el código de ejecución; no equivale a una medición física en modo avión. El enlace opcional a GitHub requiere acción explícita. La compilación tiene destino mínimo iOS 17; el CI utiliza los simuladores disponibles de Xcode, no todos los sistemas compatibles. El funcionamiento en hardware, VoiceOver, firma, instalación y registro de Atajos deben verificarse físicamente. Los widgets opcionales no se incluyen en esta versión. No se ha publicado el tag ni GitHub Release definitiva.
