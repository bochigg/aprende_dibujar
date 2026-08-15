#!/usr/bin/env python3
"""Auditoria local y de solo lectura para el proyecto Flutter.

Usa Ollama en localhost y genera AUDITORIA.md en la raiz del proyecto.
No modifica archivos de la aplicacion ni ejecuta comandos que escriban en ella.
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path
from typing import Iterable


ROOT = Path(__file__).resolve().parent.parent
REPORT = ROOT / "AUDITORIA.md"
OLLAMA_URL = "http://127.0.0.1:11434"
EXCLUDED_PARTS = {
    ".git", ".dart_tool", "build", ".idea", ".vscode", ".gradle",
    "node_modules", "Pods", "GeneratedPluginRegistrant", "ephemeral",
}
TEXT_EXTENSIONS = {
    ".dart", ".yaml", ".yml", ".json", ".xml", ".kt", ".kts",
    ".gradle", ".properties", ".md", ".txt",
}
MAX_FILE_BYTES = 260_000
MAX_BLOCK_CHARS = 42_000
OLLAMA_TIMEOUT_SECONDS = 240
FLUTTER_CANDIDATES = (
    Path(r"C:\flutter\bin\flutter.bat"),
    Path(r"C:\src\flutter\bin\flutter.bat"),
)


def console(step: int, total: int, message: str) -> None:
    print(f"[{step}/{total}] {message}", flush=True)


def find_flutter() -> str | None:
    found = shutil.which("flutter") or shutil.which("flutter.bat")
    if found:
        return found
    for candidate in FLUTTER_CANDIDATES:
        if candidate.is_file():
            return str(candidate)
    return None


def flutter_command(flutter: str, *arguments: str) -> list[str]:
    if os.name == "nt" and flutter.lower().endswith((".bat", ".cmd")):
        return ["cmd.exe", "/d", "/s", "/c", flutter, *arguments]
    return [flutter, *arguments]


def run_command(command: list[str], timeout: int = 300) -> str:
    """Ejecuta diagnosticos sin shell y devuelve siempre su salida."""
    try:
        result = subprocess.run(
            command, cwd=ROOT, text=True, encoding="utf-8", errors="replace",
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout,
            shell=False,
        )
        output = result.stdout.strip()
        return f"Comando: {' '.join(command)}\nCódigo de salida: {result.returncode}\n\n{output}"
    except FileNotFoundError:
        return f"No se pudo ejecutar {' '.join(command)}: no se encontró el comando en PATH."
    except subprocess.TimeoutExpired as error:
        partial = (error.stdout or "").strip() if isinstance(error.stdout, str) else ""
        return f"{' '.join(command)} superó el tiempo límite de {timeout}s.\n\n{partial}"
    except OSError as error:
        return f"No se pudo ejecutar {' '.join(command)}: {error}"


def http_json(path: str, payload: dict | None = None, timeout: int = 30) -> dict:
    data = json.dumps(payload).encode("utf-8") if payload is not None else None
    request = urllib.request.Request(
        OLLAMA_URL + path, data=data,
        headers={"Content-Type": "application/json"},
        method="POST" if data is not None else "GET",
    )
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return json.loads(response.read().decode("utf-8"))


def verify_ollama(model: str) -> None:
    try:
        tags = http_json("/api/tags")
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as error:
        raise RuntimeError(
            "Ollama no responde en http://127.0.0.1:11434. "
            "Iniciá Ollama y verificá que el servicio esté activo. "
            f"Detalle: {error}"
        ) from error
    installed = {item.get("name", "") for item in tags.get("models", [])}
    if model not in installed:
        raise RuntimeError(
            f"No está instalado el modelo '{model}'. Ejecutá: ollama pull {model}"
        )


def is_relevant(path: Path) -> bool:
    if any(part in EXCLUDED_PARTS for part in path.parts):
        return False
    if path.suffix.lower() not in TEXT_EXTENSIONS or path.stat().st_size > MAX_FILE_BYTES:
        return False
    return True


def read_file(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError as error:
        return f"[No se pudo leer: {error}]"


def relevant_files() -> list[Path]:
    candidates: list[Path] = []
    for base in (ROOT / "lib", ROOT / "test", ROOT / "android"):
        if base.exists():
            candidates.extend(path for path in base.rglob("*") if path.is_file() and is_relevant(path))
    for name in ("pubspec.yaml", "analysis_options.yaml"):
        path = ROOT / name
        if path.exists() and is_relevant(path):
            candidates.append(path)
    return sorted(set(candidates), key=lambda p: str(p).lower())


def split_large_text(text: str, limit: int = MAX_BLOCK_CHARS) -> Iterable[str]:
    """Parte solo por líneas y únicamente si un archivo supera el límite."""
    if len(text) <= limit:
        yield text
        return
    chunk: list[str] = []
    size = 0
    for line in text.splitlines(keepends=True):
        if chunk and size + len(line) > limit:
            yield "".join(chunk)
            chunk, size = [], 0
        chunk.append(line)
        size += len(line)
    if chunk:
        yield "".join(chunk)


def build_groups(files: list[Path]) -> list[tuple[str, list[Path]]]:
    def selected(*fragments: str, names: set[str] | None = None) -> list[Path]:
        return [
            path for path in files
            if any(fragment in path.as_posix() for fragment in fragments)
            or (names is not None and path.name in names)
        ]

    models = selected("lib/models/")
    services = selected("lib/services/")
    groups = [
        ("persistencia, modelos y restablecimiento", models + services),
        ("flujo completo de una lección", models + services + selected(
            "lib/pages/leccion_dibujo_page.dart", "lib/pages/terminar_dibujo_page.dart",
            "lib/pages/dibujo_finalizado_page.dart", "lib/widgets/tarjeta_dibujo.dart",
        )),
        ("inicio, navegación, galería y álbum", services + selected(
            "lib/pages/inicio_page.dart", "lib/pages/galeria_dibujos_page.dart",
            "lib/pages/mis_creaciones_page.dart", "lib/pages/proximamente_page.dart",
            "lib/widgets/", names={"main.dart"},
        )),
        ("catálogo, modelos, assets declarados y textos", models + selected(
            "lib/data/", names={"pubspec.yaml", "analysis_options.yaml"},
        )),
        ("pruebas relacionadas con el código real", selected("test/") + selected(
            "lib/pages/", "lib/widgets/", "lib/services/", "lib/models/", "lib/data/",
            names={"main.dart", "pubspec.yaml"},
        )),
        ("Android, arranque, pantalla completa y cierre", selected("android/") + selected(
            names={"main.dart", "pubspec.yaml"},
        )),
    ]
    groups = [(name, list(dict.fromkeys(paths))) for name, paths in groups]
    return [(name, paths) for name, paths in groups if paths]


AUDIT_RULES = """Sos un revisor técnico estricto de una app Flutter infantil. Revisá TODOS los archivos incluidos en este bloque y relacioná sus llamadas, datos y estados entre sí. Informá ÚNICAMENTE problemas demostrables por el código recibido: bugs lógicos, excepciones, estados inconsistentes, navegación, persistencia SharedPreferences, pérdida/corrupción de datos, async/await, encoding, assets/rutas, null safety, lifecycle, progreso, restablecimiento, Android o tests. No sugieras patrones, singletons, @immutable, arquitectura, LayoutBuilder, refactors estéticos ni mejoras genéricas. No consideres un comando ausente del PATH como un bug de la aplicación. Si no hay evidencia, no inventes un hallazgo.

Empezá la respuesta con una línea `ARCHIVOS_REVISADOS:` enumerando los archivos que efectivamente examinaste. Después respondé en Markdown, con un apartado por hallazgo y estos campos exactos: Severidad (crítica/alta/media/baja), Archivo, Ubicación, Descripción, Escenario de fallo, Evidencia (incluí un fragmento o identificadores exactos del código), Recomendación. Si no encontrás problemas concretos, después de ARCHIVOS_REVISADOS respondé exactamente: SIN HALLAZGOS DEMOSTRABLES."""


def query_ollama(model: str, prompt: str) -> tuple[str, dict]:
    started = time.monotonic()
    answer = http_json("/api/generate", {
        "model": model, "prompt": prompt, "stream": False,
        "options": {"temperature": 0.1, "num_ctx": 16384},
    }, timeout=OLLAMA_TIMEOUT_SECONDS)
    text = answer.get("response", "").strip()
    if not text:
        raise RuntimeError("Ollama respondió sin texto.")
    metrics = {
        "duration_seconds": round(time.monotonic() - started, 1),
        "prompt_chars": len(prompt),
        "prompt_tokens": answer.get("prompt_eval_count", "desconocido"),
        "response_chars": len(text),
        "response_tokens": answer.get("eval_count", "desconocido"),
    }
    return text, metrics


def query_with_retry(model: str, prompt: str) -> str:
    errors: list[str] = []
    for attempt in range(2):
        try:
            text, metrics = query_ollama(model, prompt)
            print(
                "  Ollama completó la consulta: "
                f"{metrics['duration_seconds']}s, "
                f"{metrics['prompt_tokens']} tokens leídos, "
                f"{metrics['response_tokens']} tokens generados.",
                flush=True,
            )
            return (
                f"<!-- Métricas: {json.dumps(metrics, ensure_ascii=False)} -->\n"
                f"{text}"
            )
        except (RuntimeError, urllib.error.URLError, TimeoutError, json.JSONDecodeError) as error:
            errors.append(str(error))
            if attempt == 0:
                print("  Reintentando consulta de Ollama...", flush=True)
    return "[BLOQUE SIN ANALIZAR: " + " | ".join(errors) + "]"


def group_content(paths: list[Path]) -> list[str]:
    chunks: list[str] = []
    current: list[str] = []
    current_size = 0
    for path in paths:
        relative = path.relative_to(ROOT).as_posix()
        source = read_file(path)
        sections = list(split_large_text(source))
        for index, section in enumerate(sections, start=1):
            suffix = f" (parte {index}/{len(sections)})" if len(sections) > 1 else ""
            rendered = f"\n\n===== ARCHIVO: {relative}{suffix} =====\n{section}"
            if current and current_size + len(rendered) > MAX_BLOCK_CHARS:
                chunks.append("".join(current))
                current, current_size = [], 0
            current.append(rendered)
            current_size += len(rendered)
    if current:
        chunks.append("".join(current))
    return chunks


def compact_for_consolidation(text: str, limit: int = 10_000) -> str:
    return text if len(text) <= limit else text[:limit] + "\n[Salida recortada para consolidación]"


def consolidate(model: str, findings: list[tuple[str, str]], analyze: str, tests: str) -> str:
    evidence = "\n\n".join(
        f"## Hallazgos del bloque: {name}\n{compact_for_consolidation(result)}"
        for name, result in findings
    )
    prompt = f"""Sos el revisor final de una auditoría Flutter. Consolidá los hallazgos de un modelo local: eliminá duplicados, contradicciones, recomendaciones genéricas y falsos positivos evidentes. Solo mantené problemas respaldados por un archivo, ubicación y evidencia exacta del código recibido. Priorizá los respaldados por diagnósticos. No inventes información. Un ejecutable ausente del PATH o un fallo del entorno de auditoría NO es un problema de la aplicación y no debe figurar como hallazgo.

Diagnóstico flutter analyze:\n{compact_for_consolidation(analyze, 8_000)}

Diagnóstico flutter test:\n{compact_for_consolidation(tests, 8_000)}

Hallazgos previos:\n{evidence}

Respondé en Markdown siguiendo exactamente esta estructura:
## Resumen ejecutivo
## Problemas críticos
## Problemas altos
## Problemas medios
## Problemas bajos
## Riesgos potenciales
## Tests recomendados
## Posibles falsos positivos
## Prioridad recomendada
En cada problema conservado incluí Severidad, Archivo, Ubicación, Descripción, Escenario de fallo, Evidencia y Recomendación. Si una sección no tiene contenido, escribí 'Sin hallazgos demostrables'."""
    result = query_with_retry(model, prompt)
    if not result.startswith("[BLOQUE SIN ANALIZAR:"):
        return result
    return f"""## Resumen ejecutivo

La consolidación con Ollama no pudo completarse. El informe conserva los resultados objetivos de Flutter; ejecutá nuevamente la herramienta para obtener la revisión por IA.

## Problemas críticos

Sin hallazgos demostrables: consolidación no disponible.

## Problemas altos

Sin hallazgos demostrables: consolidación no disponible.

## Problemas medios

Sin hallazgos demostrables: consolidación no disponible.

## Problemas bajos

Sin hallazgos demostrables: consolidación no disponible.

## Riesgos potenciales

Sin evaluación consolidada.

## Tests recomendados

Sin evaluación consolidada.

## Posibles falsos positivos

No se pudo consolidar la respuesta del modelo: {result}

## Prioridad recomendada

1. Resolver cualquier error objetivo mostrado por `flutter analyze` o `flutter test`.
2. Reintentar la auditoría con Ollama disponible."""


def report_markdown(
    model: str, files: list[Path], analyze: str, tests: str,
    consolidated: str, findings: list[tuple[str, str]],
    flutter_version: str, started: float,
) -> str:
    duration = round(time.monotonic() - started, 1)
    raw_findings = "\n\n".join(
        f"### {name}\n\n{result}" for name, result in findings
    )
    return f"""# AUDITORÍA LOCAL — APRENDE A DIBUJAR

{consolidated}

## Resultado de Flutter Analyze

```text
{analyze}
```

## Resultado de Flutter Test

```text
{tests}
```

## Análisis detallado de Ollama por bloque

Esta sección conserva las respuestas originales del modelo antes de la consolidación.

{raw_findings}

## Datos técnicos

- Fecha de auditoría: {datetime.now().astimezone().strftime('%Y-%m-%d %H:%M:%S %z')}
- Modelo utilizado: `{model}`
- Archivos revisados: {len(files)}
- Duración aproximada: {duration} segundos
- Flutter:

```text
{flutter_version}
```

## Transparencia

Este análisis fue realizado localmente con un modelo de 7B mediante Ollama. Puede contener falsos positivos; verificá los problemas críticos antes de modificar código. La herramienta es de solo lectura respecto de la aplicación: este informe es el único archivo que genera.
"""


def main() -> int:
    parser = argparse.ArgumentParser(description="Audita el proyecto Flutter usando Ollama local.")
    parser.add_argument("--model", default="qwen2.5-coder:7b", help="Modelo de Ollama a usar.")
    parser.add_argument("--skip-tests", action="store_true", help="No ejecutar flutter test.")
    args = parser.parse_args()
    started = time.monotonic()
    total_steps = 8

    try:
        console(1, total_steps, "Comprobando Ollama y el modelo local...")
        verify_ollama(args.model)
    except RuntimeError as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 2

    flutter = find_flutter()
    if flutter is None:
        analyze = "No se encontró Flutter en PATH ni en las ubicaciones conocidas."
        tests = "No se ejecutó porque no se encontró Flutter."
        flutter_version = "Flutter no encontrado."
        console(2, total_steps, "Flutter no encontrado; se continúa con la auditoría de Ollama...")
        console(3, total_steps, "Pruebas de Flutter omitidas por falta del ejecutable...")
    else:
        console(2, total_steps, f"Ejecutando flutter analyze con {flutter}...")
        analyze = run_command(flutter_command(flutter, "analyze"), timeout=300)
        console(3, total_steps, "Ejecutando flutter test..." if not args.skip_tests else "Omitiendo flutter test...")
        tests = "Omitido mediante --skip-tests." if args.skip_tests else run_command(flutter_command(flutter, "test"), timeout=300)
        flutter_version = run_command(flutter_command(flutter, "--version"), timeout=60)

    files = relevant_files()
    groups = build_groups(files)
    findings: list[tuple[str, str]] = []
    for position, (name, paths) in enumerate(groups, start=1):
        stage = min(3 + position, 7)
        console(stage, total_steps, f"Analizando {name} ({len(paths)} archivos)...")
        partial_results = []
        contents = group_content(paths)
        for part, content in enumerate(contents, start=1):
            suffix = f" — bloque {part}/{len(contents)}" if len(contents) > 1 else ""
            print(f"  Consultando Ollama: {name}{suffix}...", flush=True)
            partial_results.append(query_with_retry(args.model, f"{AUDIT_RULES}\n\nGRUPO: {name}{suffix}\n{content}"))
        findings.append((name, "\n\n".join(partial_results)))

    console(7, total_steps, "Consolidando hallazgos con Ollama...")
    consolidated = consolidate(args.model, findings, analyze, tests)
    console(8, total_steps, "Generando AUDITORIA.md...")
    REPORT.write_text(
        report_markdown(
            args.model, files, analyze, tests, consolidated, findings,
            flutter_version, started,
        ),
        encoding="utf-8-sig",
    )
    print(f"Auditoría terminada: {REPORT}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
