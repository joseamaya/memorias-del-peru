#!/usr/bin/env python3
"""Resume cuánto duró cada misión en un registro de sesión.

El juego escribe una línea por marca cuando se arranca con `--session <código>`
(ver `core/autoload/session_log.gd` y `scripts/world/session_marks.gd` de la
campaña). Cada misión va de su primera etapa a su final. Las pausas se descuentan.

Uso:
    python3 tools/session_duration.py PCH-DUR-1
    python3 tools/session_duration.py --file /ruta/sesion.log
    python3 tools/session_duration.py PCH-DUR-1 --json

Los registros viven en `user://sesiones`, que en Linux es
`~/.local/share/godot/app_userdata/Memorias del Perú/sesiones`.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass
from pathlib import Path

STAMP = re.compile(r"^\+(?P<minutes>\d{2,}):(?P<seconds>\d{2})\.(?P<millis>\d{3})$")

# Misiones en el orden de `data/missions/catalogo.tres`.
MISSIONS: tuple[tuple[str, str], ...] = (
    ("m01", "La mañana del arrabal"),
    ("m02", "Lo que trae el camino"),
    ("m03", "La partida"),
    ("m04", "La víspera"),
    ("m05", "Carmenca"),
)
# La fase 1 del mundo termina con M03.
PHASE_ONE = ("m01", "m03")
DECISIONS = ("m02_aviso", "m03_hermana", "s01_pirca", "s01_deposito")

DEFAULT_USER_DIR = Path.home() / ".local/share/godot/app_userdata/Memorias del Perú/sesiones"


@dataclass(frozen=True)
class Mark:
    """Una marca del registro, con su tiempo en milisegundos."""

    milliseconds: int
    event: str
    detail: str


def parse_log(text: str) -> list[Mark]:
    """Convierte el contenido de un registro en marcas ordenadas."""
    marks: list[Mark] = []
    for raw in text.splitlines():
        parts = raw.split("\t")
        match = STAMP.match(parts[0])
        if match is None or len(parts) < 2:
            continue
        milliseconds = (
            int(match.group("minutes")) * 60_000
            + int(match.group("seconds")) * 1_000
            + int(match.group("millis"))
        )
        marks.append(Mark(milliseconds, parts[1], parts[2] if len(parts) > 2 else ""))
    return marks


def without_pauses(marks: list[Mark]) -> tuple[list[Mark], int]:
    """Pasa las marcas a tiempo jugado. Devuelve también lo que duró la pausa."""
    result: list[Mark] = []
    paused = 0
    since: int | None = None
    for mark in marks:
        if mark.event == "pause" and since is None:
            since = mark.milliseconds
        now = since if since is not None else mark.milliseconds
        result.append(Mark(now - paused, mark.event, mark.detail))
        if mark.event == "resume" and since is not None:
            paused += mark.milliseconds - since
            since = None
    return result, paused


def first(marks: list[Mark], detail: str) -> int | None:
    """Momento en que una bandera tomó por primera vez ese valor."""
    for mark in marks:
        if mark.event == "flag" and mark.detail == detail:
            return mark.milliseconds
    return None


def summarize(marks: list[Mark]) -> dict[str, object]:
    """Duraciones de las misiones, decisiones, lugares y errores."""
    played, paused = without_pauses(marks)
    missions = []
    for slug, label in MISSIONS:
        start, end = first(played, f"{slug}_etapa=1"), first(played, f"{slug}_fin=1")
        seconds = None if start is None or end is None else (end - start) / 1000.0
        missions.append(
            {"id": slug, "label": label, "start_ms": start, "end_ms": end, "seconds": seconds}
        )
    start = first(played, f"{PHASE_ONE[0]}_etapa=1")
    end = first(played, f"{PHASE_ONE[1]}_fin=1")
    decisions = []
    errands = 0
    for mark in played:
        key, _, value = mark.detail.partition("=")
        if mark.event == "flag" and key in DECISIONS and value != "0":
            decisions.append({"id": key, "value": int(value), "at_ms": mark.milliseconds})
        if mark.event == "change" and key.startswith("encargo_"):
            errands += 1
    return {
        "missions": missions,
        "phase_one_seconds": None if start is None or end is None else (end - start) / 1000.0,
        "paused_seconds": paused / 1000.0,
        "decisions": decisions,
        "errands": errands,
        "places": [mark.detail for mark in played if mark.event == "poi"],
        "console": sum(1 for mark in marks if mark.event == "console"),
    }


def clock(value: float | None) -> str:
    """`MM:SS` redondeado al segundo, o un guion si falta el dato."""
    if value is None:
        return "—"
    total = int(round(value))
    return f"{total // 60:02d}:{total % 60:02d}"


def report(data: dict) -> str:
    """Resumen legible."""
    if data["missions"][0]["start_ms"] is None:
        return "El registro no contiene el comienzo de una partida nueva."
    lines = ["Misión\tEmpieza\tDura"]
    for item in data["missions"]:
        start = None if item["start_ms"] is None else item["start_ms"] / 1000.0
        lines.append(f"{item['label']}\t{clock(start)}\t{clock(item['seconds'])}")
    lines.append(f"Fase 1 completa\t\t{clock(data['phase_one_seconds'])}")
    lines.append(f"En pausa, sin contar arriba\t\t{clock(data['paused_seconds'])}")
    for item in data["decisions"]:
        lines.append(f"Decisión {item['id']} = {item['value']}\t{clock(item['at_ms'] / 1000.0)}")
    lines.append(f"Encargos entregados: {data['errands']}")
    lines.append(f"Lugares descubiertos: {len(data['places'])} ({', '.join(data['places'])})")
    lines.append(f"Avisos o errores del motor: {data['console']}")
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Duración por misión de una sesión.")
    parser.add_argument("code", nargs="?", help="código de sesión, por ejemplo PCH-DUR-1")
    parser.add_argument("--file", type=Path, help="ruta directa al registro")
    parser.add_argument("--dir", type=Path, default=DEFAULT_USER_DIR, help="carpeta de sesiones")
    parser.add_argument("--json", action="store_true", help="salida JSON")
    args = parser.parse_args(argv)
    if args.file is None and not args.code:
        parser.error("indica un código de sesión o --file")
    path = args.file if args.file is not None else args.dir / f"{args.code}.log"
    if not path.exists():
        print(f"No existe el registro {path}", file=sys.stderr)
        return 1
    data = summarize(parse_log(path.read_text(encoding="utf-8")))
    print(json.dumps(data, ensure_ascii=False, indent=2) if args.json else report(data))
    return 0


if __name__ == "__main__":
    sys.exit(main())
