# PROJECT_CONTEXT — Aprende a Dibujar

Documento técnico de transferencia. Versión observada: **1.11.1+28**. Actualizado a partir del repositorio; no contiene secretos ni claves.

## 1. Objetivo

Aplicación Flutter infantil para aprender a dibujar mediante tutoriales visuales paso a paso. Está dirigida principalmente a niños de 7 a 10 años. La experiencia buscada es simple, colorida, táctil, motivadora y usable sin conexión; el niño elige un dibujo, sigue trazos progresivos, completa el dibujo, suma progreso y puede fotografiarlo para conservarlo y animarlo.

## 2. Funcionalidades actuales

- Inicio y registro de nombre: `lib/pages/inicio_page.dart`, `lib/services/usuario_service.dart`. Guarda el nombre localmente.
- Catálogo por categorías: `galeria_dibujos_page.dart`, `categoria.dart`, `tarjeta_dibujo.dart`, `data/catalogo_dibujos.dart` y `assets/drawings/catalogo_dibujos.json`.
- Tutorial paso a paso: `leccion_dibujo_page.dart`; cada `Dibujo` contiene pasos, edad, dificultad, puntos y carpeta de imágenes.
- Progreso: `progreso_dibujo_service.dart`, `progreso_global_service.dart`, `models/progreso_dibujo.dart`, `models/nivel_progreso.dart`. Usa SharedPreferences.
- Finalización y fotografía: `terminar_dibujo_page.dart` y `dibujo_finalizado_page.dart`; la cámara se obtiene mediante `image_picker`.
- Encuadre manual: `recortar_foto_page.dart` permite mover/ampliar la foto dentro de un marco antes de continuar.
- Contorno manual: `contorno_dibujo_page.dart` permite dibujar una línea sobre la imagen con mapeo de coordenadas exacto a píxeles reales, recorte a PNG transparente acelerado con `ui.Canvas.clipPath`, sombreado del área seleccionada y botones de Deshacer, Borrar y Omitir.
- Procesamiento local: `drawing_image_processor.dart` reduce tamaño, detecta papel, elimina fondo y usa `image_background_remover`/ONNX como intento inteligente con validación de confianza.
- Mis creaciones: `mis_creaciones_page.dart`, `creaciones_service.dart`, `models/creacion_guardada.dart`. Guarda imágenes locales, permite verlas ampliadas y abrir la animación.
- Dibujo vivo: `drawing_alive_page.dart` y `widgets/drawing_animation.dart`; usa `animationType` del catálogo (`walk`, `jump`, `swim`, `bounce`, `drive`).
- Restablecimiento total y salida: `restablecer_app_service.dart` y controles de inicio/configuración. Restablece datos locales; la salida depende de la plataforma.

## 3. Flujo del usuario

`main.dart` activa pantalla inmersiva, carga catálogo y abre `InicioPage`. Si corresponde, se solicita el nombre. Desde inicio se elige categoría y luego tarjeta de dibujo. `LeccionDibujoPage` muestra los pasos e imágenes; al terminar se puede finalizar sin foto o tomar una foto. La foto pasa por encuadre y luego por la pantalla de contorno. Después se guarda el progreso y una `CreacionGuardada`, se abre `DrawingAlivePage` y la creación puede consultarse desde Mis creaciones.

## 4. Arquitectura

`lib/pages` contiene pantallas y navegación mediante `Navigator`; `lib/widgets` componentes reutilizables; `lib/models` modelos inmutables/serializables; `lib/services` persistencia, cámara, procesamiento y reset; `lib/data` carga y adapta el catálogo. Los assets de tutoriales están organizados por categoría y carpeta de dibujo. La persistencia es local con SharedPreferences y archivos en el directorio de documentos de la aplicación. No hay backend.

## 5. Tecnologías

Flutter/Dart (SDK `^3.13.0`), versión de app `1.11.1+28`. Dependencias principales: `image_picker` (cámara/galería), `path_provider` (directorios locales), `shared_preferences` (estado y progreso), `image` (decodificación, resize, PNG/JPEG y máscaras), `image_background_remover` (segmentación ONNX local), `cupertino_icons`. Plataformas Android, iOS, Windows, Linux, macOS y web tienen estructura Flutter; la cámara/procesamiento local está orientado principalmente a móvil. `flutter_onnxruntime` genera una advertencia de compatibilidad futura con Built-in Kotlin.

## 6. Decisiones conocidas

- Catálogo y tutoriales son assets locales para funcionar offline.
- Se prioriza procesamiento local y gratuito; no se observan APIs remotas en la app.
- Las imágenes se generan como secuencias progresivas y el número de pasos varía según el dibujo.
- La segmentación inteligente tiene fallback porque fotos reales pueden producir máscaras incorrectas.
- La app usa pantalla inmersiva y una interfaz grande, táctil y orientada a niños.
- No determinado en el repositorio: criterios exactos de diseño de cada asset, fuente original de imágenes y métricas de calidad de segmentación.

## 7. Estado actual

### Terminado

Catálogo de animales, vehículos, TunTunSahur y Jarrón con flor (categoría Objetos); tutoriales; progreso local; cámara; recorte por encuadre y contorno manual con transparencia y mapeo de coordenadas; álbum Mis creaciones; ampliación; animaciones; reset total; pantalla inmersiva; iconos y configuración básica.

### En desarrollo

Recorte inteligente (ONNX/heurística) para fotos reales complejas.

### Pendiente

Mejorar precisión del recorte en fotos reales, revisar textos con codificación rota, resolver advertencia de `flutter_onnxruntime`, ampliar tests y validar todos los dispositivos/plataformas.

## 8. Problemas conocidos y deuda técnica

- Hay textos y emojis que aparecen con mojibake (`Ã`, `ðŸ`) en algunos archivos/entornos; revisar UTF-8 real de catálogo y strings.
- El plugin ONNX aplica Kotlin Gradle Plugin antiguo; futuras versiones de Flutter podrían exigir migración.
- El procesamiento de imagen puede ser lento en el primer uso por inicialización del modelo.
- `AUDITORIA.md` y `AUDITORIA_EXTERNA.md` son informes auxiliares, no fuente de verdad funcional.

## 9. Próximos pasos recomendados

1. Probar encuadre + contorno en un teléfono con fotografías variadas.
2. Normalizar todos los archivos a UTF-8 y verificar textos en Android.
3. Añadir tests del flujo de creación, persistencia y recorte.
4. Revisar/actualizar el plugin ONNX cuando exista versión compatible.

## 10. Ejecución

```bash
flutter pub get
flutter devices
flutter run
flutter analyze
flutter test
flutter build apk --debug
```

Para cámara y ONNX se recomienda probar en dispositivo físico Android. No se requieren variables de entorno ni claves para la app; la configuración sensible de herramientas de auditoría externas, si se usa, debe permanecer fuera del repositorio.

## 11. Archivos para leer primero

1. `PROJECT_CONTEXT.md`
2. `pubspec.yaml`
3. `lib/main.dart`
4. `lib/data/catalogo_dibujos.dart`
5. `assets/drawings/catalogo_dibujos.json`
6. `lib/pages/inicio_page.dart`
7. `lib/pages/leccion_dibujo_page.dart`
8. `lib/pages/terminar_dibujo_page.dart`
9. `lib/pages/recortar_foto_page.dart` y `contorno_dibujo_page.dart`
10. `lib/services/drawing_image_processor.dart` y `creaciones_service.dart`

## 12. Mapa funcional

`Inicio → categoría → catálogo → lección → finalizar → cámara → encuadre → contorno → procesamiento → progreso/creación → animación → Mis creaciones`.

## 13. Convenciones

Nombres y clases en español, archivos snake_case, páginas terminadas en `_page.dart`, servicios en `services`, modelos en `models`. Para agregar un dibujo: crear carpeta de assets, registrar todos los pasos en `catalogo_dibujos.json`, añadir la carpeta a `pubspec.yaml`, definir categoría/dificultad/puntos y, si corresponde, `animationType`. Para una pantalla nueva, crear página separada y conectar navegación desde la página responsable; evitar dependencias globales innecesarias.

## INSTRUCCIONES PARA LA IA QUE CONTINÚE EL PROYECTO

1. Leer este documento completo antes de modificar código.
2. Inspeccionar archivos relacionados antes de cambiar una función.
3. Mantener la arquitectura salvo razón importante y explicada.
4. No eliminar funcionalidades sin autorización.
5. No agregar dependencias innecesarias.
6. Priorizar soluciones gratuitas, locales y offline cuando sea razonable.
7. Mantener la experiencia simple y apropiada para niños.
8. Ejecutar `flutter analyze` después de cambios importantes y tests proporcionales.
9. Informar antes de una modificación arquitectónica grande.
10. Actualizar `PROJECT_CONTEXT.md` cuando cambie una funcionalidad importante o la arquitectura.

## Información no disponible en el repositorio

No están documentados de forma verificable el dispositivo objetivo principal, una matriz de versiones Android/iOS soportadas, los criterios de aceptación visual de cada tutorial, el origen/licencia de todos los assets, ni decisiones comerciales fuera del código. Deben agregarse manualmente si son relevantes.
