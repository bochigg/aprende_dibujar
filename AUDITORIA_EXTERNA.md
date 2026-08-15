# AUDITORÍA EXTERNA — APRENDE A DIBUJAR

## Problemas detectados por Flutter Analyze

```text
Comando: cmd.exe /d /s /c C:\flutter\bin\flutter.BAT analyze
Código de salida: 0

Analyzing aprende_dibujar...                                    
No issues found! (ran in 1.3s)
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
00:02 +4: muestra los vehiculos disponibles
00:02 +5: muestra dibujo finalizado y permite rehacer
00:02 +6: finalizar sin foto vuelve al inicio sin actualizar un widget desmontado
00:02 +7: (tearDownAll)
00:02 +7: All tests passed!
```

## Hallazgos de la IA

### Resumen ejecutivo

La IA informó 6 hallazgo(s) único(s): 0 crítico(s), 2 alto(s), 3 medio(s) y 1 bajo(s). Revisá la evidencia de cada uno antes de modificar el código.

### Problemas críticos

Sin hallazgos demostrables.

### Problemas altos

#### lib/services/progreso_dibujo_service.dart — ProgresoDibujoService.marcarCompletadoConFoto
- **Severidad:** alta
- **Área:** persistencia y estado
- **Descripción:** El método completar() siempre escribe ultimoPaso en totalPasos-1, pero en modo rehacer la lección no avanza pasos, por lo que marcarCompletadoConFoto persiste un ultimoPaso inconsistente con el progreso real del usuario.
- **Escenario real de fallo:** Un usuario completa un dibujo, toma foto y se marca completado; luego vuelve a rehacer y la app persiste ultimoPaso=totalPasos-1 aunque el usuario no haya navegado hasta el último paso, corrompiendo el estado de progreso.
- **Evidencia concreta:** marcarCompletadoConFoto llama a completar() que ejecuta prefs.setInt(_pasoKey(dibujo.id), dibujo.totalPasos - 1) sin considerar el paso actual ni el modoRehacer.
- **Recomendación:** Persistir el ultimoPaso actual del widget en lugar de forzar totalPasos-1, o no escribir ultimoPaso cuando modoRehacer es true.

#### lib/services/progreso_global_service.dart — ProgresoGlobalService.obtenerResumen
- **Severidad:** alta
- **Área:** persistencia y estado
- **Descripción:** El cálculo de puntosParaSiguienteNivel usa nivel.$5 - puntos, pero para el nivel máximo Diamante (maximo 999999) retorna 0, mientras que la UI muestra 'Nivel máximo alcanzado' solo cuando puntosParaSiguienteNivel==0, lo que es correcto, pero el nivel Diamante nunca se alcanza porque el rango es [200, 999999) y no hay forma de distinguirlo de Platino.
- **Escenario real de fallo:** Un usuario con 200+ puntos ve siempre el nivel Platino con '0 puntos para el siguiente nivel' en lugar de 'Nivel máximo alcanzado', porque el primerWhere encuentra Platino [120,200) antes que Diamante [200,999999).
- **Evidencia concreta:** Los niveles están ordenados [Bronce,Plata,Oro,Platino,Diamante] y firstWhere busca puntos>=n.$4 && puntos<n.$5; con 200 puntos coincide Platino [120,200) antes que Diamante [200,999999).
- **Recomendación:** Verificar el orden de los niveles o ajustar la lógica para que Diamante sea alcanzable y muestre correctamente 'Nivel máximo alcanzado'.

### Problemas medios

#### lib/services/progreso_dibujo_service.dart — ProgresoDibujoService.tomarFoto
- **Severidad:** media
- **Área:** persistencia y estado
- **Descripción:** tomarFoto copia la foto al directorio de documentos pero nunca elimina la imagen temporal original del picker, dejando archivos huérfanos en caché.
- **Escenario real de fallo:** Cada vez que un usuario toma una foto, el archivo temporal creado por ImagePicker permanece en el caché del dispositivo, consumiendo espacio con el tiempo.
- **Evidencia concreta:** tomarFoto llama a picker.pickImage() que crea un archivo temporal, luego lo copia con File(foto.path).copy(destino.path) pero nunca elimina foto.path.
- **Recomendación:** Eliminar el archivo temporal original después de copiarlo con await File(foto.path).delete().

#### lib/pages/terminar_dibujo_page.dart — TerminarDibujoPageState.completar
- **Severidad:** media
- **Área:** navegación y ciclo de vida
- **Descripción:** Cuando conFoto es false, completar() navega con popUntil(route.isFirst) sin marcar el dibujo como completado, pero el usuario visto en la galería sigue mostrando 'Finalizado 100%' si ya estaba completado, creando inconsistencia visual.
- **Escenario real de fallo:** Un usuario que ya completó un dibujo anteriormente vuelve a entrar, toma la lección hasta el final y elige 'Finalizar sin foto'; la app vuelve al inicio pero el estado persistido no cambia, lo cual es correcto, pero si el dibujo no estaba completado el usuario pierde el progreso de últimoPaso.
- **Evidencia concreta:** completar(conFoto:false) solo hace popUntil sin llamar a _service.completar() ni guardarPaso(), por lo que si el usuario llegó al último paso sin haberlo guardado, ese progreso se pierde.
- **Recomendación:** Guardar el último paso alcanzado antes de navegar, incluso cuando no se toma foto.

#### lib/services/progreso_dibujo_service.dart — ProgresoDibujoService.reiniciar
- **Severidad:** media
- **Área:** persistencia y estado
- **Descripción:** El método reiniciar() solo borra ultimoPaso y completado, pero no elimina la fotoPath persistida, dejando una referencia a un archivo que puede haber sido borrado por restablecerTodo().
- **Escenario real de fallo:** Después de restablecer la app, las fotos se borran del disco pero las claves fotoPath permanecen en SharedPreferences; al cargar progreso, la app intenta mostrar una foto inexistente.
- **Evidencia concreta:** reiniciar() ejecuta setInt y setBool pero no remove(_fotoKey(dibujoId)), y restablecerTodo() borra archivos pero clear() de SharedPreferences sí los elimina, sin embargo reiniciar() no es llamado por restablecerTodo().
- **Recomendación:** Eliminar también la clave fotoPath en reiniciar() para mantener consistencia.

### Problemas bajos

#### lib/pages/leccion_dibujo_page.dart — _LeccionDibujoPageState.cambiarPaso
- **Severidad:** baja
- **Área:** persistencia y estado
- **Descripción:** cambiarPaso no clampea el paso resultante, permitiendo valores negativos o mayores al total si se llama con diferencias inesperadas.
- **Escenario real de fallo:** Si cambiarPaso se llama con diferencia negativa cuando pasoActual es 0, pasoActual se vuelve -1, causando un RangeError al acceder a dibujo.pasos[-1] en el siguiente build.
- **Evidencia concreta:** cambiarPaso ejecuta setState(() => pasoActual = nuevoPaso) sin validar límites, aunque los botones deshabilitan onAnterior cuando esPrimero.
- **Recomendación:** Clampear pasoActual entre 0 y dibujo.totalPasos-1 antes de setState y guardar.

### Persistencia y estado

- `lib/services/progreso_dibujo_service.dart` — ProgresoDibujoService.marcarCompletadoConFoto (alta)
- `lib/services/progreso_global_service.dart` — ProgresoGlobalService.obtenerResumen (alta)
- `lib/services/progreso_dibujo_service.dart` — ProgresoDibujoService.tomarFoto (media)
- `lib/services/progreso_dibujo_service.dart` — ProgresoDibujoService.reiniciar (media)
- `lib/pages/leccion_dibujo_page.dart` — _LeccionDibujoPageState.cambiarPaso (baja)

### Navegación y lifecycle

- `lib/pages/terminar_dibujo_page.dart` — TerminarDibujoPageState.completar (media)

### Catálogo y assets

Sin hallazgos demostrables.

### Android

Sin hallazgos demostrables.

### Tests

Sin hallazgos demostrables.

### Otros

Sin hallazgos demostrables.

### Posibles falsos positivos

- El cálculo de niveles en ProgresoGlobalService podría ser intencional: el test 'la pantalla principal muestra el nivel de progreso' verifica Plata con 30 puntos, lo que confirma el comportamiento esperado para niveles intermedios.
- El método reiniciar() no es llamado directamente desde la UI; restablecerTodo() usa SharedPreferences.clear() que elimina todas las claves incluyendo fotoPath, por lo que la inconsistencia de fotoPath podría no ser alcanzable en producción.

### Prioridad recomendada

1. Corregir el cálculo de niveles en ProgresoGlobalService para que Diamante sea alcanzable y muestre correctamente 'Nivel máximo alcanzado'.
2. Persistir el último paso alcanzado en TerminarDibujoPage.completar antes de navegar, incluso sin foto.
3. Eliminar el archivo temporal de ImagePicker después de copiarlo en tomarFoto.
4. Clampear pasoActual en cambiarPaso para prevenir accesos fuera de rango.
5. Eliminar fotoPath en reiniciar() para mantener consistencia entre progreso y archivos.

## Datos técnicos

- Fecha: 2026-08-15 15:30:13 -0300
- Modelo solicitado: `poolside/laguna-s-2.1:free`
- Modelo informado por OpenRouter: `poolside/laguna-s-2.1:free`
- Formato de respuesta de la IA: `herramienta estructurada`
- Cantidad de requests a OpenRouter: 1
- Archivos enviados: 38
- Assets inventariados: 149
- Tokens de entrada: 33068
- Tokens de salida: 1984
- Tokens totales: 35052
- Duración de la request: 38.3 segundos
- Duración total: 49.4 segundos
- Versión de Flutter:

```text
Comando: cmd.exe /d /s /c C:\flutter\bin\flutter.BAT --version
Código de salida: 0

Flutter 3.47.0 • channel stable • https://github.com/flutter/flutter.git
Framework • revision 4cf2416426 (4 days ago) • 2026-08-11 11:53:49 -0700
Engine • hash 59d54a2b2896a6bbf356c94b7fac7b9e235bdacd (revision 5f77625673) (4 days ago) • 2026-08-11 16:38:36.000Z
Tools • Dart 3.13.0 • DevTools 2.60.0
```

## Transparencia

Esta auditoría fue generada por una IA y puede contener falsos positivos. Los
problemas críticos o altos deben verificarse contra el código y reproducirse
antes de realizar modificaciones.
