#!/usr/bin/env python3
"""Auditoría externa, completa y de una sola solicitud mediante OpenRouter.

El código de la aplicación se trata como solo lectura. El único archivo que este
script genera o reemplaza es AUDITORIA_EXTERNA.md en la raíz del proyecto.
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


ROOT = Path(__file__).resolve().parent.parent
REPORT = ROOT / "AUDITORIA_EXTERNA.md"
INVALID_RESPONSE_REPORT = ROOT / "AUDITORIA_EXTERNA_RESPUESTA_INVALIDA.txt"
OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions"
# Modelo gratuito activo de Poolside especializado en ingeniería de software.
# Las protecciones locales evitan respuestas repetitivas o incompletas.
DEFAULT_MODEL = "poolside/laguna-s-2.1:free"

# ADVERTENCIA: nunca pegues ni subas una API key real en este archivo.
# Configurala temporalmente en PowerShell con:
# $env:OPENROUTER_API_KEY = "tu_clave"
OPENROUTER_API_KEY = os.environ.get("OPENROUTER_API_KEY", "")

FLUTTER_CANDIDATES = (
    Path(r"C:\flutter\bin\flutter.bat"),
    Path(r"C:\src\flutter\bin\flutter.bat"),
)
EXCLUDED_PARTS = {
    ".git", ".dart_tool", "build", ".idea", ".vscode", ".gradle",
    "node_modules", "Pods", "ephemeral", "generated", ".plugin_symlinks",
}
TEXT_EXTENSIONS = {
    ".dart", ".yaml", ".yml", ".json", ".xml", ".kt", ".kts",
    ".gradle", ".properties", ".md", ".txt",
}
BINARY_ASSET_EXTENSIONS = {
    ".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".svg", ".ttf",
    ".otf", ".woff", ".woff2",
}
MAX_SINGLE_FILE_BYTES = 400_000
MAX_REQUEST_CHARS = 900_000
COMMAND_TIMEOUT_SECONDS = 300
REQUEST_TIMEOUT_SECONDS = 600
AI_MAX_TOKENS = 3_000
STREAM_PROGRESS_INTERVAL_SECONDS = 15
AI_REPORT_HEADING = "## Hallazgos de la IA"


def progress(step: int, message: str) -> None:
    print(f"[{step}/7] {message}", flush=True)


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


def run_diagnostic(command: list[str], timeout: int = COMMAND_TIMEOUT_SECONDS) -> str:
    """Ejecuta un diagnóstico fijo, sin shell y sin abortar la auditoría."""
    try:
        result = subprocess.run(
            command,
            cwd=ROOT,
            shell=False,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
        )
        return (
            f"Comando: {' '.join(command)}\n"
            f"Código de salida: {result.returncode}\n\n"
            f"{result.stdout.strip()}"
        )
    except FileNotFoundError:
        return f"No se encontró el comando: {' '.join(command)}"
    except subprocess.TimeoutExpired as error:
        partial = error.stdout if isinstance(error.stdout, str) else ""
        return f"El comando superó el límite de {timeout}s.\n\n{partial}"
    except OSError as error:
        return f"No se pudo ejecutar el diagnóstico: {error}"


def is_excluded(path: Path) -> bool:
    return any(part in EXCLUDED_PARTS for part in path.parts)


def is_relevant_text(path: Path) -> bool:
    if is_excluded(path) or path.suffix.lower() not in TEXT_EXTENSIONS:
        return False
    try:
        return path.stat().st_size <= MAX_SINGLE_FILE_BYTES
    except OSError:
        return False


def collect_source_files() -> list[Path]:
    files: list[Path] = []
    for base in (ROOT / "lib", ROOT / "test", ROOT / "android"):
        if base.exists():
            files.extend(
                path for path in base.rglob("*")
                if path.is_file() and is_relevant_text(path)
            )

    for relative in (
        "pubspec.yaml",
        "analysis_options.yaml",
        "assets/drawings/catalogo_dibujos.json",
    ):
        path = ROOT / relative
        if path.is_file() and is_relevant_text(path):
            files.append(path)

    return sorted(set(files), key=lambda path: path.as_posix().lower())


def collect_asset_inventory() -> list[str]:
    assets_root = ROOT / "assets"
    if not assets_root.exists():
        return []
    inventory: list[str] = []
    for path in assets_root.rglob("*"):
        if not path.is_file() or is_excluded(path):
            continue
        # Se inventarían las rutas de todos los assets, pero jamás sus bytes.
        if path.suffix.lower() in BINARY_ASSET_EXTENSIONS or path.suffix:
            inventory.append(path.relative_to(ROOT).as_posix())
    return sorted(inventory, key=str.lower)


def inspect_catalog_and_assets(asset_inventory: list[str]) -> str:
    """Genera evidencia determinística sin modificar el catálogo ni los assets."""
    catalog_path = ROOT / "assets" / "drawings" / "catalogo_dibujos.json"
    findings: list[str] = []
    if not catalog_path.is_file():
        return "ERROR: assets/drawings/catalogo_dibujos.json does not exist."

    try:
        raw_catalog = catalog_path.read_text(encoding="utf-8", errors="strict")
        catalog = json.loads(raw_catalog)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as error:
        return f"ERROR: the catalog is not valid UTF-8/JSON: {error}"

    suspicious = ("?", "�", "Ã", "Â", "â")

    def inspect_value(value: object, location: str) -> None:
        if isinstance(value, str) and any(marker in value for marker in suspicious):
            findings.append(f"Suspicious text at {location}: {value!r}")
        elif isinstance(value, dict):
            for key, nested in value.items():
                inspect_value(nested, f"{location}.{key}")
        elif isinstance(value, list):
            for index, nested in enumerate(value):
                inspect_value(nested, f"{location}[{index}]")

    inspect_value(catalog, "catalog")
    drawings = catalog.get("dibujos") if isinstance(catalog, dict) else None
    if not isinstance(drawings, list):
        findings.append("The root 'dibujos' field is not a list.")
        drawings = []

    ids: set[str] = set()
    real_assets = set(asset_inventory)
    expected_step_assets = 0
    for index, drawing in enumerate(drawings):
        if not isinstance(drawing, dict):
            findings.append(f"dibujos[{index}] is not an object.")
            continue
        drawing_id = drawing.get("id")
        if not isinstance(drawing_id, str) or not drawing_id:
            findings.append(f"dibujos[{index}] has no valid id.")
        elif drawing_id in ids:
            findings.append(f"Duplicate drawing id: {drawing_id}")
        else:
            ids.add(drawing_id)

        folder = drawing.get("assetFolder")
        steps = drawing.get("pasos")
        if folder is None:
            continue
        if not isinstance(folder, str) or not isinstance(steps, list) or not steps:
            findings.append(f"{drawing_id}: assetFolder/pasos have an invalid format.")
            continue
        for step_number in range(1, len(steps) + 1):
            expected_step_assets += 1
            expected = f"{folder}/paso_{step_number:02d}.png"
            if expected not in real_assets:
                findings.append(f"Referenced asset does not exist: {expected}")

    summary = (
        f"Valid UTF-8 JSON. Drawings: {len(drawings)}. Unique IDs: {len(ids)}. "
        f"Expected step images: {expected_step_assets}."
    )
    if not findings:
        return summary + "\nNo deterministic inconsistencies detected."
    return summary + "\n" + "\n".join(f"- {item}" for item in findings)


def render_sources(files: list[Path]) -> str:
    sections: list[str] = []
    for path in files:
        relative = path.relative_to(ROOT).as_posix()
        try:
            content = path.read_text(encoding="utf-8", errors="replace")
        except OSError as error:
            content = f"[READ ERROR: {error}]"
        sections.append(f"===== FILE: {relative} =====\n{content}")
    return "\n\n".join(sections)


SYSTEM_PROMPT = """You are a senior software reviewer specializing in Flutter,
Dart, Android, debugging, persistence, navigation, lifecycle, async/await, and
testing. Review the project as one complete system. Cross-check models against
services, pages against services, the catalog against the real asset inventory,
SharedPreferences against the reset flow, navigation against state, and tests
against the implementation.

All human-readable values in your final tool call MUST be written in clear
Rioplatense Spanish. Do not reveal chain-of-thought, internal analysis, drafts,
or process commentary. Return only conclusions, evidence, and recommendations.

Report only concrete and demonstrable defects: logic bugs, crashes, exceptions,
null-safety failures, async/await mistakes, setState after dispose, lifecycle or
navigation inconsistencies, impossible states, incorrect progress, data loss or
corruption, incomplete persistence, SharedPreferences/reset defects, missing
assets, broken routes, catalog/asset mismatches, encoding issues, race conditions,
unreleased resources, behavior-changing duplication, relevant Android config,
and failures reported by Flutter analyze or tests.

Do not recommend singletons, service locators, dependency injection,
NavigationService, @immutable, LayoutBuilder, MediaQuery, design patterns,
cosmetic refactors, style changes, or abstractions unless a demonstrated defect
requires them. Omit anything you cannot prove. Do not inflate severity. An
outdated test is not automatically a production bug. Never report the same root
cause more than once. Do not invent paths that the current navigation or guards
make impossible.

Before reporting a finding, identify a reachable production call chain from a UI
action or application entry point to the cited code. Search all call sites. Omit
unused methods and hypothetical malformed data unless the app can actually
produce or load that data. Verify that the cited line causes the claimed outcome;
do not report a value when a surrounding branch intentionally bypasses it. Treat
overwriting a documented single canonical file as expected behavior unless it
causes proven data loss. Distinguish deliberate product rules from defects by
checking UI copy, tests, guards, and callers. If evidence is ambiguous, place the
candidate in possible_false_positives instead of findings.

Each finding must contain severity, file, exact location/class/function,
description, real failure scenario, concrete evidence, and recommendation.
Call the `submit_audit` tool exactly once. Do not output Markdown or any text
outside that tool call. Return at most eight unique findings; return an empty
array when none are demonstrable. Each finding field must be one sentence of at
most 35 words. Never repeat a sentence or pad the response. Python will generate
all summaries and Markdown sections locally."""


AUDIT_TOOL_PARAMETERS = {
    "type": "object",
    "properties": {
        "findings": {
            "type": "array",
            "description": "Up to eight unique, concrete, demonstrable defects.",
            "maxItems": 8,
            "items": {
                "type": "object",
                "properties": {
                    "severity": {
                        "type": "string",
                        "enum": ["critical", "high", "medium", "low"],
                    },
                    "area": {
                        "type": "string",
                        "enum": [
                            "persistence and state",
                            "navigation and lifecycle",
                            "catalog and assets",
                            "android",
                            "tests",
                            "other",
                        ],
                    },
                    "file": {"type": "string", "maxLength": 180},
                    "location": {"type": "string", "maxLength": 180},
                    "description": {"type": "string", "maxLength": 350},
                    "real_failure_scenario": {"type": "string", "maxLength": 350},
                    "evidence": {"type": "string", "maxLength": 450},
                    "recommendation": {"type": "string", "maxLength": 350},
                },
                "required": [
                    "severity",
                    "area",
                    "file",
                    "location",
                    "description",
                    "real_failure_scenario",
                    "evidence",
                    "recommendation",
                ],
                "additionalProperties": False,
            },
        },
        "possible_false_positives": {
            "type": "array",
            "maxItems": 5,
            "items": {"type": "string", "maxLength": 350},
        },
        "recommended_priorities": {
            "type": "array",
            "maxItems": 8,
            "items": {"type": "string", "maxLength": 350},
        },
    },
    "required": [
        "findings",
        "possible_false_positives",
        "recommended_priorities",
    ],
    "additionalProperties": False,
}

AUDIT_TOOL = {
    "type": "function",
    "function": {
        "name": "submit_audit",
        "description": "Submit the final structured audit without internal reasoning.",
        "strict": True,
        "parameters": AUDIT_TOOL_PARAMETERS,
    },
}


def build_user_prompt(
    sources: str,
    assets: list[str],
    deterministic_checks: str,
    analyze_output: str,
    test_output: str,
) -> str:
    inventory = "\n".join(assets) if assets else "[No assets found]"
    return f"""Perform a complete audit of the following Flutter project.
Write every human-readable tool argument in Spanish. English is allowed only for
proper names, packages, paths, functions, and technical keys that must remain
unchanged. Do not add introductions, apologies, or internal reasoning. Call
`submit_audit` exactly once; the program will render its arguments as Spanish
Markdown. Do not repeat root causes or invent failure paths blocked by current
guards or navigation.

=== FLUTTER ANALYZE ===
{analyze_output}

=== FLUTTER TEST ===
{test_output}

=== DETERMINISTIC CATALOG AND ASSET CHECKS ===
These checks were computed locally. Treat them as evidence and do not contradict
them unless you cite concrete source code proving otherwise.
{deterministic_checks}

=== REAL ASSET INVENTORY (paths only; no binary content) ===
{inventory}

=== SOURCE CODE AND CONFIGURATION ===
{sources}
"""


def request_openrouter(
    api_key: str,
    model: str,
    user_prompt: str,
    *,
    verbose_stream: bool = False,
) -> tuple[str, dict]:
    """Realiza exactamente una solicitud HTTP. No contiene lógica de reintento."""
    payload = {
        "model": model,
        "stream": True,
        "stream_options": {"include_usage": True},
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": user_prompt},
        ],
        "tools": [AUDIT_TOOL],
        "tool_choice": {
            "type": "function",
            "function": {"name": "submit_audit"},
        },
        "temperature": 0.0,
        "frequency_penalty": 0.35,
        "repetition_penalty": 1.1,
        # Laguna S ya demostró que con razonamiento bajo puede consumir toda la
        # salida sin emitir la herramienta. Se desactiva para obtener directamente
        # el informe estructurado, como en las ejecuciones exitosas anteriores.
        "reasoning": {"effort": "none", "exclude": True},
        "max_tokens": AI_MAX_TOKENS,
    }
    request = urllib.request.Request(
        OPENROUTER_URL,
        data=json.dumps(payload, ensure_ascii=False).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
            "HTTP-Referer": "https://github.com/aprende-a-dibujar",
            "X-Title": "Auditoría externa - Aprende a Dibujar",
        },
        method="POST",
    )

    started = time.monotonic()
    content_parts: list[str] = []
    tool_argument_parts: dict[int, list[str]] = {}
    tool_names: dict[int, str] = {}
    reported_model = "No informado"
    usage: dict = {}
    received_events = 0
    finish_reason: str | None = None
    last_progress = started
    try:
        with urllib.request.urlopen(request, timeout=REQUEST_TIMEOUT_SECONDS) as response:
            for raw_line in response:
                line = raw_line.decode("utf-8", errors="replace").strip()
                if not line.startswith("data:"):
                    continue
                payload_text = line[5:].strip()
                if payload_text == "[DONE]":
                    break
                try:
                    event = json.loads(payload_text)
                except json.JSONDecodeError as error:
                    raise RuntimeError(
                        "OpenRouter devolvió un fragmento de streaming inválido."
                    ) from error
                if event.get("error"):
                    raise RuntimeError(f"OpenRouter devolvió un error: {event['error']}")
                reported_model = event.get("model") or reported_model
                event_usage = event.get("usage")
                if isinstance(event_usage, dict):
                    usage = event_usage
                choices = event.get("choices") or []
                if choices:
                    choice = choices[0]
                    delta = choice.get("delta") or {}
                    piece = delta.get("content")
                    if isinstance(piece, str):
                        content_parts.append(piece)
                    for tool_call in delta.get("tool_calls") or []:
                        tool_index = int(tool_call.get("index", 0))
                        function = tool_call.get("function") or {}
                        name = function.get("name")
                        if isinstance(name, str) and name:
                            tool_names[tool_index] = name
                        arguments = function.get("arguments")
                        if isinstance(arguments, str):
                            tool_argument_parts.setdefault(tool_index, []).append(arguments)
                    if choice.get("finish_reason"):
                        finish_reason = str(choice["finish_reason"])
                received_events += 1
                now = time.monotonic()
                if now - last_progress >= STREAM_PROGRESS_INTERVAL_SECONDS:
                    content_characters = sum(len(part) for part in content_parts)
                    tool_characters = sum(
                        len(part)
                        for parts in tool_argument_parts.values()
                        for part in parts
                    )
                    characters = tool_characters or content_characters
                    streamed_text = (
                        "".join(
                            part
                            for parts in tool_argument_parts.values()
                            for part in parts
                        )
                        if tool_characters
                        else "".join(content_parts)
                    )
                    recent_sentences = [
                        sentence.strip()
                        for sentence in streamed_text[-8_000:].split(".")
                        if len(sentence.strip()) >= 60
                    ]
                    if any(
                        recent_sentences.count(sentence) >= 4
                        for sentence in set(recent_sentences)
                    ):
                        raise RuntimeError(
                            "La IA entró en un bucle de repetición. Se canceló "
                            "la respuesta para no seguir perdiendo tiempo ni tokens."
                        )
                    elapsed = round(now - started)
                    detail = f"; {received_events} eventos" if verbose_stream else ""
                    print(
                        f"  IA en curso: {elapsed}s; informe recibido: "
                        f"{characters} caracteres{detail}...",
                        flush=True,
                    )
                    last_progress = now
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"OpenRouter respondió HTTP {error.code}: {detail}") from error
    except urllib.error.URLError as error:
        raise RuntimeError(f"No se pudo conectar con OpenRouter: {error.reason}") from error
    except TimeoutError as error:
        raise RuntimeError(
            f"OpenRouter superó el tiempo límite de {REQUEST_TIMEOUT_SECONDS}s."
        ) from error

    duration = round(time.monotonic() - started, 1)
    tool_payloads = {
        index: "".join(parts).strip()
        for index, parts in tool_argument_parts.items()
        if "".join(parts).strip()
    }
    valid_tool_indexes = [
        index
        for index in sorted(tool_payloads)
        if tool_names.get(index) == "submit_audit"
    ]
    content = (
        tool_payloads[valid_tool_indexes[0]]
        if valid_tool_indexes
        else "".join(content_parts).strip()
    )
    if not content:
        raise RuntimeError("OpenRouter devolvió una auditoría vacía.")

    print(
        f"  Respuesta recibida en {duration}s: {len(content)} caracteres de informe.",
        flush=True,
    )

    return content, {
        "reported_model": reported_model,
        "usage": usage,
        "request_duration": duration,
        "finish_reason": finish_reason,
        "output_mode": "tool" if valid_tool_indexes else "content",
    }


def parse_and_render_audit(
    audit: str,
    finish_reason: str | None,
    output_mode: str,
) -> str:
    if finish_reason == "length":
        raise RuntimeError(
            "La respuesta estructurada alcanzó el límite de tokens y quedó "
            "incompleta. El archivo anterior se conserva sin cambios."
        )
    if output_mode != "tool":
        raise RuntimeError(
            "La IA no utilizó la herramienta estructurada requerida. "
            "El archivo anterior se conserva sin cambios."
        )

    try:
        data = json.loads(audit)
    except json.JSONDecodeError as error:
        raise RuntimeError(
            "La IA devolvió argumentos JSON inválidos para la auditoría. "
            "El archivo anterior se conserva sin cambios."
        ) from error
    if not isinstance(data, dict):
        raise RuntimeError("La auditoría estructurada no es un objeto JSON.")

    required_keys = set(AUDIT_TOOL_PARAMETERS["required"])
    missing = sorted(required_keys.difference(data))
    if missing:
        raise RuntimeError(
            "La auditoría estructurada está incompleta; faltan: "
            + ", ".join(missing)
            + "."
        )

    findings = data.get("findings")
    if not isinstance(findings, list) or len(findings) > 8:
        raise RuntimeError("La IA no respetó el máximo de ocho hallazgos.")

    finding_fields = {
        "severity", "area", "file", "location", "description",
        "real_failure_scenario", "evidence", "recommendation",
    }
    unique_findings: list[dict] = []
    seen: set[tuple[str, str, str]] = set()
    for index, finding in enumerate(findings):
        if not isinstance(finding, dict) or not finding_fields.issubset(finding):
            raise RuntimeError(f"El hallazgo {index + 1} tiene campos incompletos.")
        if finding["severity"] not in {"critical", "high", "medium", "low"}:
            raise RuntimeError(f"El hallazgo {index + 1} tiene severidad inválida.")
        if finding["area"] not in {
            "persistence and state",
            "navigation and lifecycle",
            "catalog and assets",
            "android",
            "tests",
            "other",
        }:
            raise RuntimeError(f"El hallazgo {index + 1} tiene un área inválida.")
        key = (
            str(finding["file"]).strip().casefold(),
            str(finding["location"]).strip().casefold(),
            str(finding["description"]).strip().casefold(),
        )
        if key not in seen:
            seen.add(key)
            unique_findings.append(finding)

    severity_counts = {
        severity: sum(1 for item in unique_findings if item["severity"] == severity)
        for severity in ("critical", "high", "medium", "low")
    }
    if unique_findings:
        summary = (
            f"La IA informó {len(unique_findings)} hallazgo(s) único(s): "
            f"{severity_counts['critical']} crítico(s), "
            f"{severity_counts['high']} alto(s), "
            f"{severity_counts['medium']} medio(s) y "
            f"{severity_counts['low']} bajo(s). Revisá la evidencia de cada uno "
            "antes de modificar el código."
        )
    else:
        summary = "La IA no informó problemas concretos y demostrables."
    sections = [
        AI_REPORT_HEADING,
        "### Resumen ejecutivo",
        summary,
    ]
    severity_titles = (
        ("critical", "crítica", "### Problemas críticos"),
        ("high", "alta", "### Problemas altos"),
        ("medium", "media", "### Problemas medios"),
        ("low", "baja", "### Problemas bajos"),
    )
    area_translations = {
        "persistence and state": "persistencia y estado",
        "navigation and lifecycle": "navegación y ciclo de vida",
        "catalog and assets": "catálogo y recursos gráficos",
        "android": "Android",
        "tests": "pruebas",
        "other": "otra",
    }
    for severity, spanish_severity, title in severity_titles:
        sections.append(title)
        matching = [item for item in unique_findings if item["severity"] == severity]
        if not matching:
            sections.append("Sin hallazgos demostrables.")
            continue
        for finding in matching:
            spanish_area = area_translations.get(
                str(finding["area"]),
                str(finding["area"]),
            )
            sections.append(
                f"#### {finding['file']} — {finding['location']}\n"
                f"- **Severidad:** {spanish_severity}\n"
                f"- **Área:** {spanish_area}\n"
                f"- **Descripción:** {finding['description']}\n"
                f"- **Escenario real de fallo:** {finding['real_failure_scenario']}\n"
                f"- **Evidencia concreta:** {finding['evidence']}\n"
                f"- **Recomendación:** {finding['recommendation']}"
            )

    area_sections = (
        ("### Persistencia y estado", "persistence and state"),
        ("### Navegación y lifecycle", "navigation and lifecycle"),
        ("### Catálogo y assets", "catalog and assets"),
        ("### Android", "android"),
        ("### Tests", "tests"),
        ("### Otros", "other"),
    )
    severity_spanish = {
        "critical": "crítica",
        "high": "alta",
        "medium": "media",
        "low": "baja",
    }
    for title, area in area_sections:
        sections.append(title)
        matching = [item for item in unique_findings if item["area"] == area]
        sections.append(
            "\n".join(
                f"- `{item['file']}` — {item['location']} "
                f"({severity_spanish[item['severity']]})"
                for item in matching
            )
            if matching else "Sin hallazgos demostrables."
        )

    false_positives = data.get("possible_false_positives")
    priorities = data.get("recommended_priorities")
    if not isinstance(false_positives, list) or len(false_positives) > 5:
        raise RuntimeError("La sección de falsos positivos tiene formato inválido.")
    if not isinstance(priorities, list) or len(priorities) > 8:
        raise RuntimeError("La prioridad recomendada tiene formato inválido.")

    sections.append("### Posibles falsos positivos")
    sections.append(
        "\n".join(f"- {item}" for item in false_positives)
        if false_positives else "Sin hallazgos demostrables."
    )
    sections.append("### Prioridad recomendada")
    sections.append(
        "\n".join(f"{index}. {item}" for index, item in enumerate(priorities, 1))
        if priorities else "Sin acciones prioritarias."
    )
    return "\n\n".join(sections)


def flutter_diagnostics_report(analyze_output: str, test_output: str) -> str:
    analyze_clean = analyze_output.strip() or "Sin salida."
    test_clean = test_output.strip() or "Sin salida."
    return f"""## Problemas detectados por Flutter Analyze

```text
{analyze_clean}
```

## Problemas detectados por Flutter Test

```text
{test_clean}
```"""


def technical_appendix(
    requested_model: str,
    response_data: dict,
    file_count: int,
    asset_count: int,
    flutter_version: str,
    total_duration: float,
) -> str:
    usage = response_data["usage"]
    output_mode = (
        "herramienta estructurada"
        if response_data["output_mode"] == "tool"
        else "texto libre"
    )
    return f"""

## Datos técnicos

- Fecha: {datetime.now().astimezone().strftime('%Y-%m-%d %H:%M:%S %z')}
- Modelo solicitado: `{requested_model}`
- Modelo informado por OpenRouter: `{response_data['reported_model']}`
- Formato de respuesta de la IA: `{output_mode}`
- Cantidad de requests a OpenRouter: 1
- Archivos enviados: {file_count}
- Assets inventariados: {asset_count}
- Tokens de entrada: {usage.get('prompt_tokens', 'No informado')}
- Tokens de salida: {usage.get('completion_tokens', 'No informado')}
- Tokens totales: {usage.get('total_tokens', 'No informado')}
- Duración de la request: {response_data['request_duration']} segundos
- Duración total: {round(total_duration, 1)} segundos
- Versión de Flutter:

```text
{flutter_version}
```

## Transparencia

Esta auditoría fue generada por una IA y puede contener falsos positivos. Los
problemas críticos o altos deben verificarse contra el código y reproducirse
antes de realizar modificaciones.
"""


def validate_api_key() -> str:
    key = OPENROUTER_API_KEY.strip()
    if not key:
        raise ValueError(
            "Falta la variable de entorno OPENROUTER_API_KEY. En PowerShell "
            "ejecutá: $env:OPENROUTER_API_KEY = 'tu_clave'. No guardes la clave "
            "dentro del proyecto ni la publiques en GitHub."
        )
    return key


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Audita el proyecto completo con una única request a OpenRouter."
    )
    parser.add_argument("--model", default=DEFAULT_MODEL, help="Modelo de OpenRouter.")
    parser.add_argument("--skip-tests", action="store_true", help="Omite flutter test.")
    parser.add_argument(
        "--verbose-stream",
        action="store_true",
        help="Muestra también la cantidad de eventos recibidos durante el streaming.",
    )
    args = parser.parse_args()
    total_started = time.monotonic()

    progress(1, "Comprobando configuración de OpenRouter...")
    try:
        api_key = validate_api_key()
    except ValueError as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 2

    flutter = find_flutter()
    if flutter is None:
        progress(2, "Flutter no encontrado; se continúa con el diagnóstico indicado...")
        analyze_output = "Flutter no encontrado en PATH ni en las ubicaciones conocidas."
        progress(3, "flutter test no disponible por falta de Flutter...")
        test_output = "Flutter no encontrado; no se ejecutaron tests."
        flutter_version = "Flutter no encontrado."
    else:
        progress(2, "Ejecutando flutter analyze...")
        analyze_output = run_diagnostic(flutter_command(flutter, "analyze"))
        progress(3, "Omitiendo flutter test..." if args.skip_tests else "Ejecutando flutter test...")
        test_output = (
            "Omitido mediante --skip-tests."
            if args.skip_tests
            else run_diagnostic(flutter_command(flutter, "test"))
        )
        flutter_version = run_diagnostic(flutter_command(flutter, "--version"), timeout=60)

    progress(4, "Recopilando código e inventario de assets...")
    files = collect_source_files()
    assets = collect_asset_inventory()
    sources = render_sources(files)
    deterministic_checks = inspect_catalog_and_assets(assets)

    progress(5, "Preparando auditoría completa...")
    user_prompt = build_user_prompt(
        sources,
        assets,
        deterministic_checks,
        analyze_output,
        test_output,
    )
    total_characters = len(SYSTEM_PROMPT) + len(user_prompt)
    estimated_tokens = (total_characters + 3) // 4
    print(f"  Archivos: {len(files)}", flush=True)
    print(f"  Assets inventariados: {len(assets)}", flush=True)
    print(f"  Caracteres aproximados: {total_characters}", flush=True)
    print(f"  Tokens estimados: {estimated_tokens}", flush=True)
    if total_characters > MAX_REQUEST_CHARS:
        print(
            "ERROR: el contenido supera el límite preventivo de "
            f"{MAX_REQUEST_CHARS} caracteres. No se envió ninguna request.",
            file=sys.stderr,
        )
        return 3

    progress(6, f"Consultando {args.model}...")
    print("  Se realizará UNA sola request a OpenRouter.", flush=True)
    try:
        audit, response_data = request_openrouter(
            api_key,
            args.model,
            user_prompt,
            verbose_stream=args.verbose_stream,
        )
    except RuntimeError as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 4

    progress(7, "Generando AUDITORIA_EXTERNA.md...")
    try:
        audit_body = parse_and_render_audit(
            audit,
            response_data["finish_reason"],
            response_data["output_mode"],
        )
    except RuntimeError as error:
        diagnostic = (
            f"Modelo: {response_data['reported_model']}\n"
            f"Finish reason: {response_data['finish_reason']}\n"
            f"Modo de salida: {response_data['output_mode']}\n"
            f"Caracteres: {len(audit)}\n\n"
            f"{audit}\n"
        )
        INVALID_RESPONSE_REPORT.write_text(diagnostic, encoding="utf-8")
        print(f"ERROR: {error}", file=sys.stderr)
        print(
            "  La respuesta inválida se guardó para diagnóstico en "
            f"{INVALID_RESPONSE_REPORT}.",
            file=sys.stderr,
        )
        return 5
    total_duration = time.monotonic() - total_started
    report = (
        "# AUDITORÍA EXTERNA — APRENDE A DIBUJAR\n\n"
        + flutter_diagnostics_report(analyze_output, test_output)
        + "\n\n"
        + audit_body
        + technical_appendix(
            args.model,
            response_data,
            len(files),
            len(assets),
            flutter_version,
            total_duration,
        )
    )
    REPORT.write_text(report, encoding="utf-8-sig")
    if INVALID_RESPONSE_REPORT.exists():
        INVALID_RESPONSE_REPORT.unlink()
    print(f"Auditoría externa terminada: {REPORT}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
