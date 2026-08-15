# Herramientas de auditoría del proyecto

Este directorio contiene dos herramientas independientes para revisar el proyecto
Flutter **Aprende a Dibujar** sin modificar el código de la aplicación:

- `auditar_proyecto.py`: auditoría con una IA local mediante Ollama.
- `auditar_proyecto_externo.py`: auditoría con un modelo remoto mediante
  OpenRouter.

Los scripts pueden ejecutar diagnósticos de Flutter y generar informes Markdown,
pero no deben corregir automáticamente los problemas que sugiera una IA.

## Contexto del proyecto al documentar esta herramienta

- Aplicación: Aprende a Dibujar.
- Flutter: 3.47.0 estable.
- Versión de la aplicación: `1.7.1+17`.
- Catálogo actual: 10 dibujos disponibles.
- Archivos enviados habitualmente a la auditoría externa: 38.
- Assets inventariados habitualmente: 149.
- Pruebas Flutter actuales: 7, todas aprobadas.
- `flutter analyze`: sin problemas al momento de esta documentación.

Estos valores son una fotografía del estado actual y pueden cambiar a medida que
crezca el proyecto.

## Auditoría local

Archivo: `tools/auditar_proyecto.py`

Utiliza Ollama y, por defecto, el modelo `qwen2.5-coder:7b`. Genera
`AUDITORIA.md` en la raíz del proyecto.

Ejemplo:

```powershell
python tools/auditar_proyecto.py
```

Opciones:

```powershell
python tools/auditar_proyecto.py --model qwen2.5-coder:7b
python tools/auditar_proyecto.py --skip-tests
```

Esta variante no envía el proyecto a un servicio externo, pero la calidad del
análisis depende del modelo instalado, su contexto disponible y la configuración
local de Ollama.

## Auditoría externa

Archivo: `tools/auditar_proyecto_externo.py`

Realiza una sola solicitud a OpenRouter y genera `AUDITORIA_EXTERNA.md` en la
raíz. Antes de consultar la IA:

1. Ejecuta `flutter analyze`.
2. Ejecuta `flutter test`, salvo que se use `--skip-tests`.
3. Recopila el código relevante de `lib`, `test` y `android`.
4. Incluye `pubspec.yaml`, `analysis_options.yaml` y el catálogo de dibujos.
5. Inventaría las rutas de assets sin enviar sus bytes.
6. Comprueba localmente el JSON, IDs duplicados, encoding y pasos inexistentes.
7. Envía el contexto y solicita hasta ocho hallazgos estructurados.

El modelo predeterminado actual es:

```text
poolside/laguna-s-2.1:free
```

Configuración importante:

- Razonamiento: desactivado (`none`).
- Salida máxima: 3.000 tokens.
- Salida mediante la herramienta estructurada `submit_audit`.
- Contenido humano solicitado en español rioplatense.
- Instrucciones y esquema enviados a la IA en inglés.
- Máximo de ocho hallazgos, cinco falsos positivos y ocho prioridades.
- Detector local de frases repetidas.
- Validación del JSON y de todos los campos antes de reemplazar el informe.

Python genera localmente los encabezados, el resumen, la clasificación por
severidad y las secciones temáticas. La IA no controla la estructura final del
Markdown.

## Configuración de OpenRouter

La API key se lee exclusivamente desde la variable de entorno
`OPENROUTER_API_KEY`. Nunca debe escribirse dentro del script ni subirse al
repositorio.

En PowerShell:

```powershell
$env:OPENROUTER_API_KEY = "tu_clave"
python tools/auditar_proyecto_externo.py
```

Opciones:

```powershell
python tools/auditar_proyecto_externo.py --skip-tests
python tools/auditar_proyecto_externo.py --verbose-stream
python tools/auditar_proyecto_externo.py --model proveedor/modelo:free
```

`--verbose-stream` agrega la cantidad de eventos recibidos. No mejora el informe;
solo sirve para diagnosticar el streaming.

## Archivos generados

### `AUDITORIA_EXTERNA.md`

Solo se reemplaza cuando la IA entrega una respuesta completa, válida y con el
formato esperado. Contiene por separado:

- Problemas detectados por Flutter Analyze.
- Problemas detectados por Flutter Test.
- Hallazgos propuestos por la IA.
- Datos técnicos de la ejecución.

### `AUDITORIA_EXTERNA_RESPUESTA_INVALIDA.txt`

Se crea o reemplaza cuando OpenRouter devuelve una respuesta estructuralmente
inválida. Guarda el modelo, `finish_reason`, modo de salida y respuesta cruda para
diagnóstico. Se elimina automáticamente después de una auditoría exitosa.

## Experimentos y problemas ya encontrados

### NVIDIA Nemotron 3 Super

Modelo probado: `nvidia/nemotron-3-super-120b-a12b:free`.

Consumió todo el presupuesto de salida en razonamiento repetitivo y no llegó al
informe final. Ocultar el razonamiento mediante OpenRouter no solucionó su
comportamiento para este proyecto.

### Cohere North Mini Code

Modelo probado: `cohere/north-mini-code:free`.

Entró repetidamente en bucles dentro de una misma sección o campo JSON. Llegó a
repetir decenas de veces la misma supuesta evidencia y produjo respuestas
truncadas o JSON inválido.

### Poolside Laguna M.1

Slug probado: `poolside/laguna-m.1:free`.

OpenRouter respondió HTTP 404 porque ya no existía un endpoint gratuito activo,
aunque algunas páginas indexadas todavía mostraban información del modelo.

### Poolside Laguna S 2.1

Modelo actual: `poolside/laguna-s-2.1:free`.

Con razonamiento `none` completó correctamente auditorías estructuradas. Con
razonamiento `low` consumió la respuesta internamente y devolvió una auditoría
vacía. Por eso no debe activarse razonamiento para este modelo sin volver a
validar su comportamiento.

## Calidad real de los hallazgos

Una auditoría estructuralmente exitosa no garantiza que sus conclusiones sean
correctas. En ejecuciones anteriores, Laguna S produjo varios falsos positivos:

- Supuso que se podía tomar una foto antes del último paso, aunque la UI lo
  impide.
- Reportó un paso 10 inexistente para un dibujo de 9 pasos, aunque la navegación
  termina correctamente en el paso 9.
- Interpretó el reemplazo intencional de una foto por dibujo como corrupción.
- Reportó métodos no utilizados y escenarios basados en botones futuros.
- Supuso cachés de progreso en servicios que realmente vuelven a leer
  SharedPreferences.

El prompt actual exige una ruta de ejecución alcanzable desde la UI, revisión de
callers, diferenciación entre reglas de producto y errores, y omisión de código
sin uso. Aun así, cada hallazgo debe contrastarse manualmente contra el código.

Regla práctica:

- Flutter Analyze y Flutter Test son evidencia directa.
- Las comprobaciones determinísticas locales son evidencia fuerte.
- Los hallazgos de la IA son hipótesis que deben reproducirse antes de corregir.

## Último problema real confirmado

Una auditoría señaló de forma imprecisa un problema alrededor de
`Navigator.popUntil`. La revisión manual encontró el riesgo real: una tarjeta podía
intentar ejecutar `setState` después de que la galería fuera desmontada.

Se corrigió agregando una comprobación de `mounted` en
`lib/widgets/tarjeta_dibujo.dart`, y se agregó una prueba del flujo "Finalizar sin
foto". Las siete pruebas quedaron aprobadas.

## Cómo continuar el trabajo

1. Confirmar que el modelo configurado sigue teniendo un endpoint gratuito
   activo antes de cambiar `DEFAULT_MODEL`.
2. Ejecutar la herramienta una vez sin `--verbose-stream`.
3. Si falla, revisar `AUDITORIA_EXTERNA_RESPUESTA_INVALIDA.txt` antes de modificar
   prompts o aumentar tokens.
4. No aumentar el límite de salida para resolver repeticiones; eso solo hace el
   bucle más largo.
5. Verificar manualmente cada caller, guard, estado persistido y prueba asociada.
6. Reproducir el escenario real antes de tocar la aplicación.
7. Después de cualquier corrección, ejecutar `flutter analyze` y `flutter test`.

Si los modelos gratuitos continúan produciendo demasiados falsos positivos, el
siguiente paso razonable no es agregar más prompt, sino usar un modelo de código
más capaz o dividir la auditoría en lotes y realizar una segunda fase de
consolidación. Esto aumentaría la cantidad de solicitudes y debe decidirse de
forma explícita antes de cambiar el diseño actual de una sola request.
