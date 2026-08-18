# HANDOFF COMPLETO — APRENDE A DIBUJAR

## Propósito de este documento

Este documento permite continuar el proyecto desde otra PC y desde un chat nuevo de Codex sin acceso a la conversación original. El repositorio actual es la fuente de verdad. Cuando una intención histórica difiere de la implementación, la diferencia se indica expresamente.

## 1. Objetivo general del proyecto

### Producto

**Aprende a Dibujar** es una aplicación Flutter para Android que enseña a dibujar en papel mediante tutoriales visuales progresivos. El niño observa una imagen por paso en el teléfono o tablet y reproduce el dibujo con lápiz sobre una hoja.

No es actualmente una aplicación de dibujo digital y no debe agregarse un lienzo táctil sin volver a consultarlo. Durante el proyecto se aclaró que el objetivo principal es aprender a dibujar físicamente en papel.

### Público y experiencia buscada

- Público principal: niños de aproximadamente 7 a 10 años.
- Interfaz infantil, alegre, clara y fácil de tocar, sin resultar excesivamente “de bebé”.
- Textos breves, botones grandes y una sola consigna visual por paso.
- Dibujos atractivos, de líneas redondeadas, simples de copiar y con progresión gradual.
- Cada paso debe incorporar una parte pequeña; deben evitarse saltos donde aparezca medio dibujo de una vez.
- Cantidad habitual: aproximadamente 8 a 15 pasos según la complejidad. Los últimos animales de prueba usan 12.
- La referencia conceptual/visual mencionada fue Simply Draw. Debe usarse solo como inspiración de calidad, claridad y progresión; no copiar recursos, personajes, pantallas ni identidad visual protegida.
- Aplicación gratuita y offline. Las lecciones, progreso, nombre y fotos se mantienen localmente.
- El niño puede fotografiar al final el dibujo realizado en papel para conservarlo como recuerdo.
- Solo una finalización con fotografía otorga puntos.

### Plataformas

- Objetivo actual confirmado: Android.
- Se probó en emulador Android 16/API 36 y en un teléfono Android físico.
- Flutter hace posible otras plataformas, pero no se han preparado ni validado como objetivo de producto.

### Categorías que deben preservarse

Mantener exclusivamente estas cuatro categorías:

1. Animales
2. Vehículos
3. Objetos
4. Espacio

No crear categorías nuevas sin autorización.

## 2. Estado actual del proyecto

### Resumen funcional

La aplicación contiene actualmente:

- pantalla principal desplazable y adaptable a pantallas bajas;
- saludo con nombre del usuario, pedido en el primer inicio y editable después;
- barra de nivel/puntos y resumen de dibujos terminados;
- las cuatro categorías establecidas;
- galería de dibujos por categoría para Animales y Vehículos;
- pantalla “Próximamente” para contenido sin pasos;
- lección paso a paso, adaptable a celular y tablet;
- guardado del último paso durante una realización normal;
- finalización con o sin foto;
- puntos únicamente al tomar una foto;
- foto local del dibujo terminado;
- pantalla de dibujo finalizado con “Ver mi dibujo” y “Rehacer el dibujo”;
- modo rehacer que conserva la finalización y la foto anterior si el nuevo intento se abandona;
- catálogo de contenido cargado desde JSON;
- Material 3;
- pie “Desarrollado por BochiGG” y diálogo “Acerca de”.

### Entry point

`lib/main.dart`:

1. inicializa bindings de Flutter;
2. carga `CatalogoDibujos` desde JSON antes de construir la UI;
3. ejecuta `AprendeADibujarApp`;
4. configura `MaterialApp`, Material 3, esquema naranja y `InicioPage` como home.

### Estructura relevante

```text
lib/
  app_metadata.dart
  main.dart
  data/
    catalogo_dibujos.dart
    dibujos.dart
  models/
    dibujo.dart
    nivel_progreso.dart
    progreso_dibujo.dart
  pages/
    inicio_page.dart
    galeria_dibujos_page.dart
    leccion_dibujo_page.dart
    terminar_dibujo_page.dart
    dibujo_finalizado_page.dart
    proximamente_page.dart
  services/
    progreso_dibujo_service.dart
    progreso_global_service.dart
    usuario_service.dart
  widgets/
    categoria.dart
    tarjeta_dibujo.dart

assets/
  drawings/
    catalogo_dibujos.json
  animales/
    perro_v3/
    gato/ y gato_v2/
    conejo/ y conejo_v2/
    pez/ y pez_v2/
    tortuga/
    leon/
    elefante/

test/
  widget_test.dart
```

### Dependencias principales

Según `pubspec.yaml`:

- `flutter`;
- `cupertino_icons: ^1.0.8`;
- `image_picker: ^1.2.0`, para abrir la cámara;
- `path_provider: ^2.1.5`, para obtener la carpeta privada de documentos;
- `shared_preferences: ^2.5.3`, para nombre, pasos, finalizaciones y puntos;
- `flutter_test` y `flutter_lints: ^6.0.0` como dependencias de desarrollo.

Versión declarada del paquete: `1.2.0+3`. La versión visible está separada en `lib/app_metadata.dart` como `1.2`; ambas deben actualizarse juntas en cambios futuros, porque el usuario pidió incrementar la versión al cambiar la app.

## 3. Arquitectura actual

### Responsabilidades por archivo

#### Datos y modelos

- `lib/models/dibujo.dart`
  - Define `CategoriaDibujo` con las cuatro categorías permitidas.
  - Define `Dibujo`: id, nombre, categoría, emoji, color, dificultad, edad, puntos, carpeta de assets y pasos.
  - `disponible` es verdadero si existen `assetFolder` y pasos.
  - `assetPaso(index)` construye la ruta `paso_XX.png`; no consulta el manifiesto de assets.
  - Define `PasoDibujo`, con `guia` obligatoria e `instruccion` opcional.

- `lib/models/progreso_dibujo.dart`
  - Representa último paso, estado completado y ruta opcional de foto.

- `lib/models/nivel_progreso.dart`
  - Modelo de nivel existente pero actualmente no utilizado. El servicio global usa records hardcodeados en su lugar.

- `lib/data/catalogo_dibujos.dart`
  - Carga y decodifica `assets/drawings/catalogo_dibujos.json` mediante `rootBundle`.
  - Convierte strings de categoría a `CategoriaDibujo`.
  - Convierte colores hexadecimales a `Color`.
  - Expone todos los dibujos, filtro por categoría y búsqueda por id.
  - Mantiene una instancia estática que debe inicializarse antes de usar la app.

- `lib/data/dibujos.dart`
  - Fachada de getters para Animales, Vehículos, Objetos, Espacio y todos los dibujos.
  - Ya no contiene listas Dart duplicadas; delega al catálogo JSON.

#### Servicios

- `lib/services/usuario_service.dart`
  - Persiste `usuario.nombre` con `SharedPreferences`.

- `lib/services/progreso_dibujo_service.dart`
  - Lee y guarda último paso, completado y foto por id de dibujo.
  - Abre la cámara con `image_picker`.
  - Copia la fotografía a la carpeta privada `documentos/dibujos/<dibujoId>.jpg`.
  - Registra la primera finalización con foto en `progreso.dibujos.completados`.
  - Guarda los puntos obtenidos como `puntos.<dibujoId>`.
  - No vuelve a otorgar puntos al rehacer un dibujo ya puntuado.
  - `reiniciar()` existe, pero el flujo actual de rehacer no lo usa intencionalmente.

- `lib/services/progreso_global_service.dart`
  - Suma los puntos persistidos de los ids completados con foto.
  - Calcula el nivel y el progreso al siguiente nivel.
  - Cuenta dibujos disponibles desde el catálogo actual.
  - Niveles implementados:
    - Bronce: 0–29;
    - Plata: 30–59;
    - Oro: 60–119;
    - Platino: 120–199;
    - Diamante: 200 o más.

#### Pantallas y widgets

- `lib/pages/inicio_page.dart`
  - Carga nombre, nivel y resumen mediante tres `Future`.
  - Solicita nombre en el primer inicio y permite editarlo.
  - Usa `SingleChildScrollView`, de modo que saludo, progreso, categorías y pie se desplazan juntos.
  - Contiene las cuatro tarjetas de categorías hardcodeadas.
  - Animales y Vehículos abren galerías; Objetos y Espacio abren directamente `ProximamentePage`.
  - Incluye dos implementaciones del diálogo Acerca de: `_mostrarAcercaDe()` no se usa y `_mostrarAcercaDeBonito()` sí.

- `lib/widgets/categoria.dart`
  - Tarjeta visual reutilizable de categoría con emoji, nombre, color y callback.

- `lib/pages/galeria_dibujos_page.dart`
  - Recibe título y lista de dibujos.
  - Muestra un grid fijo de dos columnas mediante `TarjetaDibujo`.

- `lib/widgets/tarjeta_dibujo.dart`
  - Consulta progreso individual.
  - Muestra emoji, nombre, dificultad, edad y paso, o “Finalizado 100%”.
  - Si no hay pasos abre “Próximamente”.
  - Si está completado abre `DibujoFinalizadoPage`.
  - En otro caso abre `LeccionDibujoPage`.
  - La portada es actualmente el emoji; no se usa la imagen final como miniatura.

- `lib/pages/leccion_dibujo_page.dart`
  - Muestra una imagen del paso, contador e instrucción `guia`.
  - Permite Anterior/Siguiente; en el último paso muestra Inicio y Finalizar/Guardar.
  - En modo normal persiste cada cambio de paso.
  - En modo rehacer comienza en cero y no modifica el progreso anterior durante la lección.
  - Con ancho de al menos 700 px usa disposición horizontal; debajo usa disposición vertical.

- `lib/pages/terminar_dibujo_page.dart`
  - Ofrece “Tomar foto” y “Finalizar sin foto”/“Volver sin cambios”.
  - Sin foto vuelve al inicio sin marcar completado ni otorgar puntos.
  - Con foto guarda la imagen, completa el dibujo y vuelve al inicio.

- `lib/pages/dibujo_finalizado_page.dart`
  - Muestra “Finalizado 100%”.
  - Si existe foto ofrece “Ver mi dibujo”.
  - Permite rehacer sin borrar previamente el progreso o la foto.
  - La foto se muestra con `Image.file` desde almacenamiento privado.

- `lib/pages/proximamente_page.dart`
  - Pantalla genérica para dibujos/categorías sin contenido disponible.

### Flujo de información y navegación

```text
main
  -> inicializa catálogo JSON
  -> InicioPage
       -> categoría Animales/Vehículos
            -> GaleriaDibujosPage
                 -> TarjetaDibujo
                      -> sin contenido: ProximamentePage
                      -> no completado: LeccionDibujoPage
                           -> TerminarDibujoPage
                                -> sin foto: inicio, sin puntos
                                -> con foto: guardar/completar/puntos -> inicio
                      -> completado: DibujoFinalizadoPage
                           -> VerDibujoPage
                           -> LeccionDibujoPage(modoRehacer: true)
```

### Qué está desacoplado

- Dibujos, categoría de cada dibujo, metadata, puntos, instrucciones y cantidad de pasos vienen del JSON.
- La galería y lección son genéricas para cualquier `Dibujo` correctamente registrado.
- El número de pasos no está fijado en la UI; deriva de la lista JSON.
- Las rutas de imágenes se construyen a partir de `assetFolder` y el índice.
- El resumen global obtiene el total de dibujos disponibles del catálogo.

### Qué sigue hardcodeado

- Las cuatro tarjetas, sus emojis, colores y navegación están escritas en `InicioPage`.
- Objetos y Espacio no consultan sus getters: siempre van a “Próximamente”, aunque se agregue contenido JSON.
- Los niveles y umbrales están hardcodeados en `ProgresoGlobalService`.
- Las declaraciones de carpetas de assets se agregan manualmente en `pubspec.yaml`.
- La UI usa `guia`; el campo opcional `instruccion` está parseado pero no se muestra.
- La versión visible y la versión del paquete se mantienen en dos archivos.

## 4. Categorías

Las únicas categorías válidas se definen como enum en `lib/models/dibujo.dart` y también se reconocen explícitamente en `_parseCategoria()` de `lib/data/catalogo_dibujos.dart`:

- `animales`;
- `vehiculos`;
- `objetos`;
- `espacio`.

El JSON asigna cada dibujo a una de esas strings. Una categoría desconocida causa `FormatException` al iniciar la app.

La pantalla principal no se genera desde metadata: crea cuatro widgets `Categoria` manualmente. Animales y Vehículos llaman a `dibujosAnimales`/`dibujosVehiculos`. Objetos y Espacio están conectados directamente a `ProximamentePage`.

Consecuencia:

- agregar un dibujo a Animales o Vehículos requiere contenido + JSON + `pubspec.yaml`, sin editar pantallas;
- agregar hoy un dibujo a Objetos o Espacio también requiere cambiar `InicioPage` para abrir `GaleriaDibujosPage` con `dibujosObjetos` o `dibujosEspacio`;
- no hay categorías antiguas adicionales en el enum ni en el catálogo.

La siguiente mejora arquitectónica razonable es hacer que las cuatro tarjetas abran siempre una galería genérica. Una galería vacía debería mostrar “Próximamente” o un estado vacío. No es necesario crear un sistema dinámico de categorías porque la decisión es mantener exactamente cuatro.

## 5. Sistema de dibujos y tutoriales

### Fuente de verdad

La metadata activa está en:

`assets/drawings/catalogo_dibujos.json`

Cada entrada admite:

```json
{
  "id": "animales_ejemplo",
  "nombre": "Ejemplo",
  "categoria": "animales",
  "emoji": "...",
  "color": "#RRGGBB",
  "dificultad": "Fácil",
  "edadSugerida": "7-10",
  "puntos": 12,
  "assetFolder": "assets/animales/ejemplo",
  "pasos": [
    {"guia": "Primera consigna."},
    {"guia": "Segunda consigna."}
  ]
}
```

`assetFolder` puede faltar y `pasos` puede estar vacío. En ese caso el dibujo figura en la galería pero se considera no disponible.

### Convención de assets

```text
assets/<categoria>/<slug>/
  paso_01.png
  paso_02.png
  ...
  paso_NN.png
```

Detalles:

- numeración desde 01 con dos dígitos;
- orden determinado por la posición de las entradas en `pasos` del JSON;
- para cada índice, `Dibujo.assetPaso()` deriva la ruta correspondiente;
- no se escanea la carpeta para descubrir pasos;
- cantidad de pasos = longitud de `pasos` en JSON;
- si JSON e imágenes difieren, la app puede fallar al cargar el paso faltante;
- no existe portada separada: la tarjeta usa emoji y la lección usa las imágenes de pasos;
- dificultad, edad y puntos son metadata libre del JSON; no existe validación de valores ni enum de dificultad.

### Cómo agregar hoy un dibujo

1. Elegir una de las cuatro categorías existentes.
2. Crear una carpeta estable, por ejemplo `assets/animales/zorro/`.
3. Agregar `paso_01.png` hasta `paso_NN.png`, sin huecos.
4. Agregar la carpeta a la sección `flutter/assets` de `pubspec.yaml`.
5. Agregar una entrada a `catalogo_dibujos.json` con id único, metadata, `assetFolder` e igual cantidad de consignas que de PNG.
6. Si pertenece a Animales o Vehículos, la UI lo mostrará automáticamente.
7. Si pertenece a Objetos o Espacio, primero corregir la navegación hardcodeada mencionada en la sección anterior.
8. Ejecutar `flutter pub get`, análisis, tests y una prueba manual de todos los pasos.

No debería ser necesario editar modelos, galería, tarjeta ni lección para otro dibujo normal.

## 6. Separación entre motor y contenido

### Implementado

- El catálogo pasó de listas Dart a un archivo JSON cargado antes de `runApp`.
- El modelo y las pantallas funcionan con una cantidad variable de pasos.
- Un dibujo disponible se describe por metadata y una carpeta de imágenes.
- El filtro por las cuatro categorías es genérico.
- Progreso y puntos utilizan el id estable del contenido.

### Falta

- Evitar editar `pubspec.yaml` por cada carpeta; se puede declarar una carpeta raíz por categoría si Flutter incluye recursivamente la estructura deseada, pero debe verificarse el comportamiento exacto antes de cambiarlo.
- Conectar Objetos y Espacio a galerías genéricas.
- Crear validación automática de catálogo: ids duplicados, categoría válida, color, puntos, cantidad/rutas de pasos y existencia de todos los PNG.
- Decidir una política para assets antiguos y eliminarlos solo después de confirmar que no se referencian.
- Opcional: mover metadata fija de las cuatro categorías a una estructura única, sin permitir categorías nuevas.

### Riesgos

- `CatalogoDibujos.inicializar()` no tiene pantalla de error: JSON inválido o asset faltante puede impedir el arranque.
- El nombre de carpeta y cantidad de archivos no se validan contra el JSON.
- Cambiar un id rompe la asociación con progreso/foto local previa.
- Los puntos se guardan como snapshot al completar. Cambiar `puntos` en el JSON no recalcula automáticamente puntos ya otorgados.
- Los JSON no tienen esquema/versionado de migraciones.

## 7. Tutoriales de dibujo

La lección muestra exactamente una imagen con `BoxFit.contain`, una consigna y `Paso X de N`.

Controles:

- Anterior: deshabilitado en el primer paso;
- Siguiente: avanza un paso;
- Inicio: aparece en el último paso y vuelve al primero;
- Finalizar: aparece en el último paso normal;
- Guardar: texto utilizado al finalizar en modo rehacer.

Responsive:

- celular/menos de 700 px: consigna arriba e imagen debajo;
- tablet/ancho desde 700 px: imagen a la izquierda y panel de guía a la derecha;
- controles permanecen abajo;
- la pantalla principal se desplaza completa;
- la galería mantiene dos columnas fijas, por lo que todavía merece pruebas en tablet grande, landscape y accesibilidad con fuentes grandes.

Persistencia:

- una lección normal restaura `ultimoPaso` y guarda al avanzar/retroceder;
- rehacer comienza en cero y no guarda pasos intermedios;
- abandonar rehacer conserva el estado 100% y la foto anterior;
- completar rehacer con foto reemplaza el archivo `<id>.jpg`, conserva los puntos originales y mantiene completado;
- finalizar sin foto no otorga puntos ni marca completado.

No hay animaciones entre pasos, zoom, audio, narración ni canvas. El campo JSON `instruccion` no se utiliza visualmente.

## 8. Dibujos existentes

### Registrados en el catálogo

| Dibujo | Categoría | Pasos | Assets activos | Puntos | Estado UI |
|---|---:|---:|---|---:|---|
| Perro | Animales | 12 | `assets/animales/perro_v3` | 14 | Disponible |
| Gato | Animales | 10 | `assets/animales/gato_v2` | 10 | Disponible |
| Conejo | Animales | 12 | `assets/animales/conejo_v2` | 12 | Disponible |
| Pez | Animales | 12 | `assets/animales/pez_v2` | 12 | Disponible |
| Tortuga | Animales | 12 | `assets/animales/tortuga` | 12 | Disponible |
| León | Animales | 12 | `assets/animales/leon` | 14 | Disponible |
| Elefante | Animales | 12 | `assets/animales/elefante` | 14 | Disponible |
| Auto | Vehículos | 0 | Sin `assetFolder` | 12 | Tarjeta “Próximamente” |

Objetos y Espacio no tienen dibujos registrados.

### Assets antiguos coexistentes

Siguen presentes y declarados en `pubspec.yaml`, pero no son usados por el catálogo:

- `assets/animales/perro_v3/` (12 pasos);
- `assets/animales/gato/` (10 pasos);
- `assets/animales/conejo/` (10 pasos);
- `assets/animales/pez/` (10 pasos).

Las versiones activas son las carpetas `*_v2` indicadas en la tabla. Esto aumenta el tamaño del APK y crea confusión. No eliminarlas automáticamente: primero confirmar visualmente y verificar referencias con `rg`.

### Calidad visual conocida

- El conejo de 12 pasos fue aprobado explícitamente por el usuario y debe tomarse como referencia de estilo/progresión.
- El paso 6 del gato se corrigió porque antes saltaba desde una imagen incompleta a un gato casi completo.
- Los primeros pasos del perro se revisaron y el paso inicial fue corregido.
- Pez, tortuga, león y elefante se generaron como contenido de prueba de 12 pasos usando el conejo como referencia.
- Durante la generación, el paso 4 de tortuga y elefante salió con fondo negro y fue regenerado antes de copiar los assets activos.
- Aun así, las secuencias generadas deben probarse completas en el dispositivo. La revisión visual fue por muestras y no reemplaza una evaluación pedagógica paso por paso con un niño.

## 9. Trabajo realizado durante la conversación

Resumen cronológico funcional, reconstruido del chat y del repositorio:

1. Se partió de una pantalla infantil básica con Material 3 y cuatro categorías.
2. Se implementó el flujo inicial Animales → Perro → lección paso a paso con assets `paso_XX.png`.
3. Se agregaron más dibujos de animales y un Auto no disponible para verificar galerías y “Próximamente”.
4. Se corrigió un `RenderFlex overflow` en tarjetas pequeñas y se avanzó hacia layouts adaptables.
5. Se comprobó ejecución en teléfono Android físico. Un error ADB `INSTALL_FAILED_USER_RESTRICTED` correspondía a una instalación cancelada/no autorizada en el dispositivo, no a compilación Flutter.
6. Se adaptó la lección para celular y tablet con `LayoutBuilder`, umbral de 700 px y `BoxFit.contain`.
7. Se agregó progreso por dibujo, restauración del último paso y estado finalizado.
8. Se agregó toma de fotografía, almacenamiento privado y visualización posterior.
9. Se implementó “Rehacer” sin borrar inmediatamente el resultado anterior. Si se abandona el proceso, el dibujo continúa finalizado al 100%.
10. Se estableció que solo la foto otorga puntos; “Finalizar sin foto” vuelve al inicio sin completar.
11. Se agregó progreso global con niveles Bronce, Plata, Oro, Platino y Diamante.
12. Se agregó nombre del usuario, solicitud inicial y edición desde Inicio.
13. Se hizo desplazable toda la pantalla principal, desde el saludo hasta el pie, para evitar poco espacio y desbordes.
14. Se agregó autor, versión y diálogo Acerca de.
15. Se reemplazó el contenido Dart estático por `catalogo_dibujos.json` + `CatalogoDibujos`; `data/dibujos.dart` quedó como fachada compatible.
16. Se corrigió un error de compilación “Not a constant expression” causado por pasar listas dinámicas dentro de construcciones `const`.
17. Se rediseñaron progresivamente gato y perro con una estética infantil más cuidada; se corrigieron pasos con saltos.
18. Se generó y registró `conejo_v2` de 12 pasos; fue aprobado como nueva referencia visual.
19. Se generaron pez v2, tortuga, león y elefante con 12 pasos para ampliar las pruebas de la aplicación.
20. La versión actual quedó en `1.2.0+3` y visible como `1.2`.

No se implementó un canvas porque la definición posterior del producto priorizó dibujar en papel.

## 10. Problemas, bugs y deuda técnica

### Resueltos

- Overflow de contenido dentro de tarjetas/pantallas bajas.
- Pantalla principal con cabecera fija y poco espacio: ahora todo el contenido se desplaza junto.
- “Finalizar sin foto” sin efecto aparente: ahora vuelve al inicio y explícitamente no otorga puntos.
- Rehacer borraba conceptualmente el logro anterior demasiado pronto: ahora el modo rehacer no persiste pasos ni reinicia el completado hasta una nueva foto.
- Error Dart “Not a constant expression” con listas dinámicas.
- Saltos visuales concretos en gato y perro.
- Pasos con fondo negro durante generación de tortuga/elefante: regenerados.

### Parcialmente resueltos o riesgos actuales

- **Tests desactualizados:** `test/widget_test.dart` todavía espera cuatro tarjetas animales con `Paso 1/10`, perro de 10 pasos y textos antiguos. El catálogo actual tiene siete animales, la mayoría con 12 pasos. Es altamente probable que varios tests fallen y deben actualizarse antes de usar CI como señal.
- **Validación CLI pendiente:** durante la última sesión `flutter analyze` quedó esperando/bloqueado y agotó tiempo; no se obtuvo un resultado actual fiable. No se registró un error de código, pero análisis y tests deben ejecutarse de nuevo en un entorno limpio.
- **Progreso sin foto:** al llegar al último paso en modo normal, ese paso queda guardado. Si se elige “Finalizar sin foto”, el dibujo no se completa, pero al reabrir probablemente comienza en el último paso. Definir si esto es deseado; si no, reiniciar solo el paso al finalizar sin foto.
- **Archivo de foto ausente:** `DibujoFinalizadoPage` usa `Image.file` sin manejo explícito de archivo borrado/corrupto.
- **Cámara:** cancelarla deja al usuario en la pantalla final, correctamente, pero no hay mensaje explicativo.
- **Niveles:** `NivelProgreso` está sin uso y duplica conceptualmente la lista de records del servicio.
- **Acerca de:** hay dos funciones; una está muerta.
- **Campo `instruccion`:** se carga pero no se consume.
- **`reiniciar()`:** está sin uso y es incompleto para un reset total: no elimina foto, lista global ni puntos. No llamarlo sin revisar su semántica.
- **Puntos históricos:** se persiste el valor al completar. Cambiar puntos en JSON no modifica puntos ya ganados.
- **IDs:** no hay migraciones si se renombra un dibujo.
- **Catálogo:** no hay esquema ni validación automatizada de PNG faltantes.
- **Assets legacy:** cuatro secuencias antiguas se incluyen innecesariamente en el bundle.
- **Categorías:** Objetos/Espacio todavía no están realmente desacopladas del Inicio.
- **Galería responsive:** dos columnas fijas pueden desperdiciar espacio o producir tarjetas demasiado grandes en tablets.
- **Versión duplicada:** `pubspec.yaml` y `app_metadata.dart` pueden divergir.
- **Android:** `applicationId` sigue siendo `com.example.aprende_dibujar`, label `aprende_dibujar`, icono por defecto y release está firmado con clave debug. Debe resolverse antes de distribución.
- **Calidad pedagógica:** assets generados por IA pueden variar ligeramente entre pasos. Revisar los 12 pasos completos de cada dibujo antes de considerarlo contenido final.

## 11. Decisiones que el próximo Codex no debe cambiar automáticamente

- Trabajar sobre el código existente; no reescribir la aplicación completa.
- Hacer cambios pequeños, explicados y verificables.
- Mantener solo Animales, Vehículos, Objetos y Espacio.
- No agregar categorías por conveniencia técnica.
- Mantener Material 3 y una interfaz simple, grande y clara.
- Priorizar niños de 7–10 años y evitar estética excesivamente infantil.
- El niño dibuja en papel; no introducir canvas como supuesto requisito vigente.
- Una imagen por paso y progresión gradual de aproximadamente 8–15 pasos.
- Usar el conejo aprobado como referencia para nuevas secuencias.
- Simply Draw es solo referencia conceptual/visual; no copiar contenido propietario.
- Aplicación gratuita y offline.
- Solo una foto final otorga puntos.
- Rehacer no debe borrar el resultado anterior si no se completa.
- Rehacer completado puede reemplazar la foto anterior, sin duplicar puntos.
- Separar progresivamente motor y contenido para escalar a muchos dibujos.
- No romper progreso, cámara, fotos, nombre ni navegación que ya funcionan.
- No eliminar assets legacy ni datos persistidos sin comprobar referencias y pedir autorización cuando corresponda.
- Subir la versión con los cambios y mantener sincronizados `pubspec.yaml` y `app_metadata.dart`.
- No hacer commit ni push sin pedido explícito.

## 12. Git y estado del repositorio

Estado verificado antes de crear este documento:

- Rama: `main`.
- Último commit: `5b0425cf67bb7966e8097f34224cc2c7e37f02ea`.
- Resumen: `latest v1.0`.
- Fecha: `2026-08-14 18:39:54 -0300`.
- Remote fetch/push: `https://github.com/bochigg/aprende_dibujar.git`.
- Upstream: `origin/main`.
- `main` estaba sincronizada con `origin/main` y el working tree estaba limpio.

Después de crear este handoff, el único cambio esperado es este archivo Markdown nuevo sin commit. Verificar con:

```powershell
git status -sb
```

El mensaje del último commit dice “v1.0”, pero el código actual declara versión `1.2.0+3`/`1.2`. El commit sí contiene el estado actual; el mensaje es simplemente poco descriptivo.

No se hizo commit ni push como parte del handoff.

## 13. Configuración necesaria del entorno

Entorno conocido de desarrollo original:

- Windows 10;
- VS Code;
- proyecto en `C:\aprende_dibujar`;
- Flutter 3.47.0 según la configuración informada por el usuario;
- Dart 3.13.0 verificado desde el SDK local;
- Android SDK 36;
- emulador Android 16/API 36;
- dispositivo físico usado anteriormente: id ADB `8cda28ad`;
- Java objetivo del proyecto: 17 (`build.gradle.kts`);
- Gradle wrapper: 9.3.1;
- Android Gradle Plugin: 9.1.0;
- Kotlin plugin: 2.4.0.

En la sesión del handoff `java` y `adb` no estaban en el `PATH` de la shell, aunque Flutter había compilado previamente usando sus rutas configuradas. En la PC nueva, ejecutar `flutter doctor -v` y configurar Android Studio/SDK/JDK correctamente.

### Proxy corporativo del entorno original

```text
http://10.1.14.89:3128
```

Configuración usada:

- Flutter/Dart: `http_proxy` y `https_proxy`;
- Gradle/Java: `JAVA_TOOL_OPTIONS` con `-Dhttp.proxyHost`, `-Dhttp.proxyPort`, `-Dhttps.proxyHost` y `-Dhttps.proxyPort`;
- exclusión local: `NO_PROXY=localhost,127.0.0.1`.

Ejemplo de sesión PowerShell, ajustable a la red de la PC nueva:

```powershell
$env:http_proxy = 'http://10.1.14.89:3128'
$env:https_proxy = 'http://10.1.14.89:3128'
$env:NO_PROXY = 'localhost,127.0.0.1'
$env:JAVA_TOOL_OPTIONS = '-Dhttp.proxyHost=10.1.14.89 -Dhttp.proxyPort=3128 -Dhttps.proxyHost=10.1.14.89 -Dhttps.proxyPort=3128'
```

No hay secretos ni credenciales en esa configuración. Confirmar si el proxy sigue vigente antes de reutilizarlo.

### Puesta en marcha en otra PC

```powershell
git clone https://github.com/bochigg/aprende_dibujar.git
Set-Location aprende_dibujar
flutter doctor -v
flutter pub get
flutter devices
flutter run
```

Para un teléfono físico: habilitar opciones de desarrollador y depuración USB, aceptar la clave RSA y autorizar la instalación. El error `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user` significa que Android/usuario bloqueó o canceló la instalación; no indica un fallo del APK.

## 14. Comandos útiles

```powershell
# Dependencias
flutter pub get

# Diagnóstico del entorno
flutter doctor -v

# Listar dispositivos
flutter devices

# Ejecutar eligiendo dispositivo
flutter run -d <device-id>

# Ejemplo del teléfono usado en la PC original
flutter run -d 8cda28ad

# Análisis estático
flutter analyze

# Tests
flutter test

# APK debug
flutter build apk --debug

# APK release (actualmente firma debug; no distribuir así)
flutter build apk --release

# Ver estado Git
git status -sb

# Buscar referencias a una carpeta antes de eliminarla
rg "assets/animales/perro_v3/" .
```

Si Flutter queda esperando un lock, comprobar que no haya otro `flutter analyze`, `flutter test` o compilación ejecutándose. No finalizar procesos del IDE a ciegas.

## 15. Próximos pasos recomendados

---

# ACTUALIZACIÓN VIGENTE — 2026-08-18

Esta sección actualiza la información histórica anterior. Si existe una contradicción, prevalecen el repositorio actual y esta sección.

## Estado actual

Aprende a Dibujar sigue siendo una aplicación Flutter Android, offline y orientada a niños de 7 a 10 años. Enseña a dibujar en papel mediante imágenes progresivas; no es una app de dibujo digital y no debe agregarse un canvas táctil sin autorización.

Se mantienen exactamente cuatro categorías: Animales, Vehículos, Objetos y Espacio.

La progresión de niveles actual: Bronce 0–59, Plata 60–119, Oro 120–199, Platino 200–279 y Diamante desde 280 puntos. El catálogo actual suma 343 puntos posibles y 23 dibujos disponibles.

Versión actual: `1.11.16+43` en `pubspec.yaml` y `1.11.16` en `lib/app_metadata.dart`.

Contenido agregado actualmente:

- Animales (9): Perro (`perro_v3`, 12 pasos), Gato (`gato_v3`, 12 pasos), Conejo (`conejo_v2`, 12 pasos), Pez (`pez_v2`, 12 pasos), Tortuga (12 pasos), León (12 pasos), Elefante (12 pasos), Dinosaurio (12 pasos) y Jirafa (12 pasos).
- Vehículos (3): Auto (9 pasos), Camión (12 pasos) y Tractor (12 pasos).
- Objetos (5): TunTunSahur (11 pasos), Jarrón con flor (6 pasos), PC de escritorio (6 pasos), Globo aerostático (12 pasos) y Bicicleta (12 pasos).
- Espacio (6): Cohete (12 pasos), Luna (12 pasos), Saturno (12 pasos), OVNI (`espacio_ovni`, 12 pasos), Astronauta (`espacio_astronauta`, 12 pasos) y Meteorito (`espacio_meteorito`, 8 pasos, assets en `assets/espacio/meteorito`).

Objetos y Espacio tienen sus galerías completamente conectadas y funcionales.

## Sistema de Mascotas y Evolución por Nivel

Se implementó el sistema de compañeros elegibles con evolución automática ligada al nivel global del niño:
- **Mascotas disponibles (5):** Dragón (`dragon`), Gato (`gato`), Perro (`perro`), Robot (`robot`) y Capibara (`capibara`).
- **5 Etapas de Evolución por Mascota:**
  - *Bronce (0–59 pts):* Evolución 1 (Forma inicial).
  - *Plata (60–119 pts):* Evolución 2 (Forma ágil).
  - *Oro (120–199 pts):* Evolución 3 (Forma fuerte/guardián).
  - *Platino (200–279 pts):* Evolución 4 (Forma mística/héroe).
  - *Diamante (280+ pts):* Evolución 5 (Forma suprema/leyenda).
- **Arquitectura y Modelos:**
  - `lib/models/mascota.dart`: Definición inmutable de las 5 mascotas y sus 5 etapas evolutivas con descripciones, emojis temáticos y rutas de assets previstas.
  - `lib/services/mascota_service.dart`: Manejo de selección y detección de subida real de nivel (evita falsas celebraciones al cambiar de mascota en niveles avanzados).
  - `lib/widgets/mascota_avatar.dart`: Renderizado seguro que carga el asset si está disponible (`assets/mascotas/<slug>/<nivel>.png`) o hace fallback automático al placeholder estilizado.
  - `lib/pages/seleccionar_mascota_page.dart`: Pantalla *“Elegí tu compañero”* / *“Cambiar mascota”*.
  - `lib/pages/mascota_page.dart`: Pantalla *“Mi mascota”* con avatar grande, progreso al siguiente nivel y las 5 etapas con candado/silueta misteriosa para las etapas futuras.
- **Assets de mascotas completos (25/25 imágenes activas):**
  - **Bronce (5/5):** `dragon/bronce.png`, `gato/bronce.png`, `perro/bronce.png`, `robot/bronce.png` y `capibara/bronce.png`.
  - **Plata (5/5):** `dragon/plata.png`, `gato/plata.png`, `perro/plata.png`, `robot/plata.png` y `capibara/plata.png`.
  - **Oro (5/5):** `dragon/oro.png`, `gato/oro.png`, `perro/oro.png`, `robot/oro.png` y `capibara/oro.png`.
  - **Platino (5/5):** `dragon/platino.png`, `gato/platino.png`, `perro/platino.png`, `robot/platino.png` y `capibara/platino.png`.
  - **Diamante (5/5):** `dragon/diamante.png`, `gato/diamante.png`, `perro/diamante.png`, `robot/diamante.png` y `capibara/diamante.png`.
- **Persistencia (SharedPreferences):**
  - `'mascota.seleccionada'`: ID de la mascota activa.
  - `'mascota.nivel_celebrado'`: Nivel de la última evolución notificada.
- **Secuencia de Celebración:**
  - Tras completar un dibujo con foto se encadenan ordenadamente: 1) Celebración del dibujo → 2) Nuevos logros → 3) Evolución de mascota (`✨ ¡Tu mascota evolucionó!`) → 4) Pantalla final lista para interactuar.

## Sistema de Logros / Medallas

Se implementó un sistema de logros centralizado y offline:
- **Modelos y Servicios:** `lib/models/logro.dart` y `lib/services/logros_service.dart`.
- **9 Logros iniciales:**
  1. *Primer artista:* completar 1 dibujo.
  2. *En marcha:* completar 5 dibujos.
  3. *Gran dibujante:* completar 10 dibujos.
  4. *Maestro del lápiz:* completar 20 dibujos.
  5. *Amigo de los animales:* completar 5 dibujos de Animales.
  6. *Sobre ruedas:* completar todos los dibujos disponibles de Vehículos (calculado dinámicamente desde el catálogo).
  7. *Coleccionista:* tener al menos 5 fotos guardadas en Mis creaciones.
  8. *Explorador espacial:* completar 3 dibujos de Espacio.
  9. *Maestro del espacio:* completar todos los dibujos disponibles de Espacio (calculado dinámicamente).
- **Persistencia:** Guarda los IDs desbloqueados en `SharedPreferences` (`'logros.desbloqueados'`). No repite notificaciones ni duplica logros al rehacer dibujos.
- **Celebración encadenada:** `CelebracionOverlay` soporta secuencias; al completar un dibujo con foto se dispara la celebración del dibujo seguida ordenadamente de las celebraciones de los nuevos logros desbloqueados (`🏅 ¡Nuevo logro!`).
- **Pantalla "Mis logros":** `lib/pages/logros_page.dart` muestra todas las medallas con su progreso `X / N`, barra visual y medallas conseguidas.
- **Acceso:** Botón visible *"Mis logros"* en la pantalla principal junto a *"Mis creaciones"*.

## Celebración al completar dibujo

Se implementó el componente `CelebracionOverlay` (`lib/widgets/celebracion_dibujo.dart`) utilizando 100% Flutter nativo (`CustomPainter` y `AnimationController` con curvas de rebote):
- **Partículas:** Confeti rectangular giratorio en 3D, estrellas doradas de 5 puntas y destellos circulares en una paleta multicolor infantil.
- **Cartel festivo:** Banner flotante con animación de escala/rebote que muestra `¡Muy bien!`, `¡<Nombre> completado!` y los puntos sumados (`+X puntos`), con soporte para secuencias de logros.
- **Duración y comportamiento:** 2.4 segundos de animación fluida por elemento; se reproduce una sola vez al completar la foto y entrar a `DibujoFinalizadoPage(celebrarAlIniciar: true)`. Se desvanece de forma suave y no bloquea la pantalla (permite toque para descarte rápido o interacción posterior). Sin sonido y sin dependencias externas.

## Assets y recorte

Los tutoriales usan PNG con la convención `paso_01.png`, `paso_02.png`, etc. Se eliminaron las carpetas antiguas no utilizadas `assets/animales/conejo/`, `assets/animales/gato/` y `assets/animales/pez/`. Las carpetas con `v2` o `v3` que permanecen son activas y están referenciadas por el catálogo; no eliminarlas sin reemplazo validado.

Para todos los recortes se debe usar exclusivamente `tools/recortar_tutorial.py`. Las nuevas plantillas deben tener cuadros visibles, iguales, alineados, preferentemente 1:1, con el dibujo centrado y sin texto, números ni etiquetas.

Modo preferido para plantillas regulares:

```powershell
python tools/recortar_tutorial.py imagen.png --filas X --columnas Y --salida assets/<categoria>/<slug> --margen-x N --margen-y N --espacio-x N --espacio-y N
```

El script admite `--borde-interno N` para retirar pequeños bordes de plantilla y `--auto-grilla` como respaldo para imágenes antiguas o imperfectas. El modo automático detecta separadores grises largos, pero siempre se deben revisar visualmente los recortes.

Al agregar un dibujo: detectar filas/columnas, ejecutar el script, revisar pasos iniciales/intermedios/finales, regenerar si hay cortes, agregar la carpeta a `pubspec.yaml`, registrar id único, metadata, `animationType`, `assetFolder` y una guía por paso en `catalogo_dibujos.json`, y conectar la categoría a la galería si aún mostraba “Próximamente”.

## Trabajo en Windows

Flutter puede bloquearse dentro del sandbox. Usar `C:\flutter\bin\flutter.bat` y pedir ejecución fuera del sandbox si no responde; no insistir con reintentos prolongados dentro del sandbox. Aplicar la misma regla a Python al ejecutar el script de recorte o `py_compile`.

Validaciones habituales:

```powershell
C:\flutter\bin\flutter.bat analyze
C:\flutter\bin\flutter.bat test
python -m py_compile tools/recortar_tutorial.py
```

## Firma Android y builds release

La aplicación ya está configurada para firmar builds release con una upload key propia, en lugar de usar la clave debug.

- Keystore local: `C:\Users\Seba\upload-keystore.jks`
- Archivo local de credenciales: `android/key.properties`
- Alias: `upload`
- `key.properties` está excluido por `.gitignore`; nunca subirlo a GitHub ni compartir la contraseña.
- Configuración Gradle: `android/app/build.gradle.kts`
- `buildTypes.release` usa `signingConfigs.release`.

El archivo `android/key.properties` contiene las contraseñas reales y no debe imprimirse, copiarse al chat ni incluirse en commits. En otra PC hay que copiar el keystore de forma segura y recrear ese archivo con la ruta local correspondiente.

Comandos para un APK release firmado:

```powershell
C:\flutter\bin\flutter.bat clean
C:\flutter\bin\flutter.bat pub get
C:\flutter\bin\flutter.bat build apk --release
```

Salida verificada:

```text
build\app\outputs\flutter-apk\app-release.apk
```

Para Google Play se recomienda generar un App Bundle:

```powershell
C:\flutter\bin\flutter.bat build appbundle --release
```

La misma upload key debe conservarse para futuras versiones. Perderla o cambiarla puede impedir actualizar la aplicación distribuida. La estrategia prevista para Google Play es conservar esta upload key y usar Play App Signing para la clave final.

El build release verificado generó un APK de aproximadamente 262 MB. Flutter mostró la advertencia conocida de `flutter_onnxruntime`, que aplica un Kotlin Gradle Plugin que podría dejar de ser compatible en futuras versiones de Flutter. No impidió la compilación.

## Decisión actual sobre fotografías y animaciones

El flujo visible de recorte, contorno y “Cobrar vida” fue retirado porque no funcionaba correctamente.

Actualmente, al finalizar un dibujo:

- el niño puede tomar una fotografía;
- la foto se guarda directamente, sin recorte ni contorno;
- se conserva el progreso, los puntos y la creación guardada;
- la aplicación vuelve al inicio después de guardar.

En `Mis creaciones` se mantiene el álbum y la posibilidad de ampliar las fotos, pero ya no aparece el botón “Cobrar vida”. Los archivos y dependencias internas del procesamiento/animación quedaron conservados para una posible etapa futura, pero no están conectados al flujo visible.

## Reglas vigentes

- Hacer cambios pequeños y verificables; no refactors generales.
- No crear categorías nuevas.
- Si el usuario entrega un reemplazo, reemplazar la versión anterior después de verificar la nueva.
- No dejar carpetas de versiones sin uso.
- No borrar carpetas activas referenciadas por catálogo o `pubspec.yaml`.
- No eliminar datos persistidos sin autorización.
- No hacer commit ni push sin pedido explícito.
- Actualizar este handoff cuando cambie de forma importante la funcionalidad o el flujo de trabajo.

### Tarea inmediata

1. Abrir la app en el teléfono y recorrer los 12 pasos completos de Pez, Tortuga, León y Elefante.
2. Registrar cualquier salto visual, cambio de escala, parte adelantada o instrucción que no coincida con la imagen.
3. Corregir únicamente los pasos defectuosos, usando el anterior como referencia.
4. Actualizar `test/widget_test.dart` para cantidades y textos del catálogo actual.
5. Ejecutar `flutter analyze` y `flutter test` hasta obtener resultados limpios.

### Corto plazo

1. Conectar Objetos y Espacio a la galería genérica, con estado vacío, para completar la separación motor/contenido.
2. Crear tests de catálogo que verifiquen ids únicos, cantidad de pasos y existencia de cada asset.
3. Decidir y limpiar carpetas antiguas `_v1`/sin sufijo solo después de confirmar que no se usan.
4. Probar Inicio, galería y lección en celular pequeño, tablet, landscape y fuente grande.
5. Agregar manejo amigable si una foto guardada ya no existe.
6. Definir el comportamiento deseado al “Finalizar sin foto”: conservar último paso o reiniciar al primero.

### Más adelante

1. Agregar contenido de Vehículos, Objetos y Espacio sin crear categorías nuevas.
2. Incorporar dibujos de mayor dificultad y asignarles más puntos siguiendo el esquema existente.
3. Refinar previews de galería, posiblemente usando la imagen final en vez de solo emoji.
4. Preparar identidad Android real: `applicationId`, nombre visible, icono y firma release.
5. Evaluar migraciones/versionado del catálogo y de datos locales si aumenta el contenido.
6. Considerar mejoras discutidas para el futuro, como progreso más rico, siempre sin sacrificar uso offline ni simplicidad.

# PROMPT DE CONTINUACIÓN

Estoy continuando el proyecto Flutter Android **Aprende a Dibujar** desde otra PC. Leé primero `HANDOFF_COMPLETO_APRENDE_A_DIBUJAR.md` y verificá el repositorio actual antes de actuar. Trabajá en cambios pequeños y verificables, sin reescribir la app, sin agregar categorías nuevas y preservando el flujo de dibujo en papel, progreso, cámara, fotos y puntos. La tarea inmediata es probar y revisar paso a paso Pez, Tortuga, León y Elefante, corregir solamente las inconsistencias visuales encontradas, actualizar los widget tests desactualizados y dejar `flutter analyze`/`flutter test` funcionando. Antes de cambios grandes, explicá brevemente qué modificarás.
