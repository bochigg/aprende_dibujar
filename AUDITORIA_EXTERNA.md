# AUDITORÍA EXTERNA — APRENDE A DIBUJAR

## Problemas detectados por Flutter Analyze

```text
Comando: cmd.exe /d /s /c C:\flutter\bin\flutter.BAT analyze
Código de salida: 0

Analyzing aprende_dibujar...                                    
No issues found! (ran in 1.7s)
```

## Problemas detectados por Flutter Test

```text
Comando: cmd.exe /d /s /c C:\flutter\bin\flutter.BAT test
Código de salida: 0

00:00 +0: loading C:/aprende_dibujar/test/widget_test.dart
00:00 +0: (setUpAll)
00:00 +0: las tarjetas de galeria entran en pantallas bajas
00:01 +1: la pantalla principal muestra el nivel de progreso
00:01 +2: la leccion funciona en celular y permite volver al inicio
00:01 +3: la leccion se adapta a tablet
00:01 +4: muestra los vehiculos disponibles
00:02 +5: muestra dibujo finalizado y permite rehacer
00:02 +6: el catálogo define animaciones extensibles
00:02 +7: una creación conserva sus metadatos al persistirse
00:02 +8: el procesador separa el dibujo de la mesa y la hoja
00:02 +9: finalizar sin foto vuelve al inicio sin actualizar un widget desmontado
00:02 +10: muestra los objetos disponibles y permite abrir jarron con flor
00:03 +11: (tearDownAll)
00:03 +11: All tests passed!
```

## Hallazgos de la IA

### Resumen ejecutivo

La IA informó 8 hallazgo(s) único(s): 0 crítico(s), 3 alto(s), 3 medio(s) y 2 bajo(s). Revisá la evidencia de cada uno antes de modificar el código.

### Problemas críticos

Sin hallazgos demostrables.

### Problemas altos

#### lib/services/creaciones_service.dart — CreacionesService._migrarFotosAnteriores
- **Severidad:** alta
- **Área:** persistencia y estado
- **Descripción:** La migración lee las fotos guardadas con la clave progreso.<dibujoId>.fotoPath, pero ProgresoDibujoService.completar nunca escribe esa clave cuando se completa con foto.
- **Escenario real de fallo:** Un usuario que completa un dibujo con foto en versiones anteriores y luego actualiza no ve su foto migrada al álbum, perdiéndose el historial de creaciones.
- **Evidencia concreta:** ProgresoDibujoService.completar escribe _pasoKey, _completadoKey y _fotoKey, pero marcarCompletadoConFoto llama a completar(dibujo, fotoPath: fotoPath) y la migración busca prefs.getString('progreso.${dibujo.id}.fotoPath') que nunca se persiste.
- **Recomendación:** Persistir explícitamente la fotoPath en completar o en marcarCompletadoConFoto usando _fotoKey antes de que la migración intente leerla.

#### lib/pages/terminar_dibujo_page.dart — TerminarDibujoPage.completar (conFoto: false)
- **Severidad:** alta
- **Área:** navegación y ciclo de vida
- **Descripción:** Al finalizar sin foto se ejecuta popUntil(route.isFirst) sin marcar el dibujo como completado, por lo que el progreso y los puntos no se actualizan.
- **Escenario real de fallo:** Un usuario pulsa Finalizar sin foto, vuelve al inicio y la tarjeta del dibujo sigue mostrando el último paso en lugar de reflejar que se completó la lección.
- **Evidencia concreta:** completar(conFoto: false) solo navega con popUntil y no llama a _service.completar ni a marcarCompletadoConFoto, a diferencia de la rama conFoto que sí persiste el progreso.
- **Recomendación:** Llamar a _service.completar(dibujo) en la rama sin foto para registrar el progreso del último paso y mantener la coherencia con la UI.

#### lib/services/progreso_global_service.dart — ProgresoGlobalService.obtenerResumen
- **Severidad:** alta
- **Área:** persistencia y estado
- **Descripción:** El cálculo de puntosParaSiguienteNivel usa nivel.$5 - puntos, pero puntosNivelSiguiente se asigna a nivel.$4 (el mínimo del nivel actual) en lugar del mínimo del siguiente nivel.
- **Escenario real de fallo:** Un usuario en nivel Plata (30-60 pts) con 45 puntos ve '15 puntos para el siguiente nivel' en lugar de '15 puntos para Oro', mostrando información de progreso inconsistente.
- **Evidencia concreta:** puntosNivelSiguiente = nivel.$5 == 999999 ? nivel.$4 : nivel.$5 asigna el mínimo del nivel actual (30) en lugar del mínimo del siguiente nivel (60), y la UI muestra puntosParaSiguienteNivel que sí es correcto pero el campo puntosNivelSiguiente es confuso.
- **Recomendación:** Asignar puntosNivelSiguiente al mínimo del siguiente nivel (nivel.$5 cuando no es máximo) para mantener coherencia semántica con el nombre del campo.

### Problemas medios

#### lib/services/creaciones_service.dart — CreacionesService.obtenerTodas
- **Severidad:** media
- **Área:** persistencia y estado
- **Descripción:** obtenerTodas filtra creaciones cuyo archivo original no existe, pero no verifica ni limpia la ruta procesada, dejando metadatos huéfanos tras restablecer.
- **Escenario real de fallo:** Después de restablecer la app, las creaciones migradas con imageProcessedPath apuntan a archivos borrados, y al abrirse se muestra una imagen rota o se reprocesa innecesariamente.
- **Evidencia concreta:** obtenerTodas filtra por File(creacion.imageOriginalPath).existsSync() pero no valida imageProcessedPath, y RestablecerAppService borra la carpeta dibujos sin limpiar SharedPreferences de creaciones.
- **Recomendación:** Limpiar imageProcessedPath en obtenerTodas cuando el archivo no exista, o borrar la clave de creaciones durante restablecerTodo.

#### lib/pages/terminar_dibujo_page.dart — TerminarDibujoPage.completar (cierre de sesión)
- **Severidad:** media
- **Área:** navegación y ciclo de vida
- **Descripción:** Si el usuario cancela la toma de foto (originalPath == null) se retorna sin avisar, dejando la UI en estado guardando bloqueado visualmente.
- **Escenario real de fallo:** El usuario pulsa Tomar foto, la cámara se abre y lo cancela, la pantalla queda conglazada con el indicador de guardado activo y sin retroalimentación.
- **Evidencia concreta:** completar establece guardando = true al inicio, pero cuando tomarFoto devuelve null se hace setState(() => guardando = false) solo dentro del while, y el return temprano no restablece guardando en todos los caminos.
- **Recomendación:** Restablecer guardando = false en el return temprano cuando originalPath es null, o mover el setState de guardando al final de cada rama de salida.

#### lib/data/catalogo_dibujos.dart — CatalogoDibujos._parseDibujo
- **Severidad:** media
- **Área:** catálogo y recursos gráficos
- **Descripción:** El catálogo declara 13 dibujos pero el assetFolder de 'animales_perro' apunta a assets/animales/perro_v3, que no está en el inventario real de assets.
- **Escenario real de fallo:** Al abrir la lección del perro, Image.asset falla con AssetManifestException porque la carpeta perro_v3 no existe en los assets declarados.
- **Evidencia concreta:** El JSON define assetFolder assets/animales/perro_v3 pero el inventario de assets y pubspec.yaml solo incluyen assets/animales/conejo, conejo_v2, gato_v3, pez, pez_v2, tortuga, leon, elefante, dinosaurio.
- **Recomendación:** Verificar si perro_v3 existe físicamente; si no, corregir el assetFolder en el JSON o agregar la carpeta faltante a pubspec.yaml y al inventario.

### Problemas bajos

#### lib/pages/contorno_dibujo_page.dart — ContornoDibujoPage._save
- **Severidad:** baja
- **Área:** navegación y ciclo de vida
- **Descripción:** Al guardar el contorno, si la imagen tiene menos de 3 puntos el botón está deshabilitado, pero no hay validación de que el polígono sea convexo o no se auto-intersecte.
- **Escenario real de fallo:** Un usuario traza un polígono auto-intersectado y el recorte produce un área inesperada, recortando partes del dibujo que no deseaba conservar.
- **Evidencia concreta:** El clipPath se construye con lineTo secuencial sin validar auto-intersección, y canvas.clipPath aplica el polígono tal cual, lo que puede producir recortes inesperados.
- **Recomendación:** Considerar validar o simplificar el polígono antes de aplicar el recorte, o documentar el comportamiento esperado al usuario.

#### lib/services/progreso_dibujo_service.dart — ProgresoDibujoService.guardarPaso
- **Severidad:** baja
- **Área:** persistencia y estado
- **Descripción:** guardarPaso no valida que el paso esté dentro del rango permitido, permitiendo valores negativos o mayores al total de pasos.
- **Escenario real de fallo:** Si cambiarPaso se llama con un valor que excede totalPasos, el progreso persistido es inconsistente y al recargar la lección se accede a un índice fuera de rango.
- **Evidencia concreta:** cambiarPaso en LeccionDibujoPage suma diferencia a pasoActual sin clamp, y guardarPaso persiste el valor directamente sin validación.
- **Recomendación:** Aplicar clamp(0, dibujo.totalPasos - 1) en cambiarPaso antes de persistir, o validar en guardarPaso.

### Persistencia y estado

- `lib/services/creaciones_service.dart` — CreacionesService._migrarFotosAnteriores (alta)
- `lib/services/progreso_global_service.dart` — ProgresoGlobalService.obtenerResumen (alta)
- `lib/services/creaciones_service.dart` — CreacionesService.obtenerTodas (media)
- `lib/services/progreso_dibujo_service.dart` — ProgresoDibujoService.guardarPaso (baja)

### Navegación y lifecycle

- `lib/pages/terminar_dibujo_page.dart` — TerminarDibujoPage.completar (conFoto: false) (alta)
- `lib/pages/terminar_dibujo_page.dart` — TerminarDibujoPage.completar (cierre de sesión) (media)
- `lib/pages/contorno_dibujo_page.dart` — ContornoDibujoPage._save (baja)

### Catálogo y assets

- `lib/data/catalogo_dibujos.dart` — CatalogoDibujos._parseDibujo (media)

### Android

Sin hallazgos demostrables.

### Tests

Sin hallazgos demostrables.

### Otros

Sin hallazgos demostrables.

### Posibles falsos positivos

- La coherencia de puntosNivelSiguiente podría ser intencional si el campo se usa solo para cálculos internos y no se muestra directamente al usuario.
- El posible faltante de perro_v3 podría resolverse si la carpeta existe físicamente pero no fue incluida en el inventario de assets proporcionado.

### Prioridad recomendada

1. Persistir fotoPath en completar/marcarCompletadoConFoto para que la migración de fotos funcione correctamente.
2. Marcar el dibujo como completado en la rama sin foto de TerminarDibujoPage para mantener coherencia de progreso.
3. Corregir el cálculo de puntosNivelSiguiente en ProgresoGlobalService para reflejar el mínimo del siguiente nivel.
4. Verificar y corregir el assetFolder perro_v3 en el catálogo o agregar la carpeta faltante.
5. Limpiar imageProcessedPath huéfano en obtenerTodas o durante restablecerTodo.

## Datos técnicos

- Fecha: 2026-08-17 12:55:47 -0300
- Modelo solicitado: `poolside/laguna-s-2.1:free`
- Modelo informado por OpenRouter: `poolside/laguna-s-2.1:free`
- Formato de respuesta de la IA: `herramienta estructurada`
- Cantidad de requests a OpenRouter: 1
- Archivos enviados: 45
- Assets inventariados: 172
- Tokens de entrada: 50568
- Tokens de salida: 2311
- Tokens totales: 52879
- Duración de la request: 64.1 segundos
- Duración total: 77.0 segundos
- Versión de Flutter:

```text
Comando: cmd.exe /d /s /c C:\flutter\bin\flutter.BAT --version
Código de salida: 0

Flutter 3.47.0 • channel stable • https://github.com/flutter/flutter.git
Framework • revision 4cf2416426 (6 days ago) • 2026-08-11 11:53:49 -0700
Engine • hash 59d54a2b2896a6bbf356c94b7fac7b9e235bdacd (revision 5f77625673) (5 days ago) • 2026-08-11 16:38:36.000Z
Tools • Dart 3.13.0 • DevTools 2.60.0
```

## Transparencia

Esta auditoría fue generada por una IA y puede contener falsos positivos. Los
problemas críticos o altos deben verificarse contra el código y reproducirse
antes de realizar modificaciones.
