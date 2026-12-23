#!/usr/bin/env python3
"""Monta el avance corto a partir de los planos grabados (docs/avance_corto.md).

    python3 tools/avance_montar.py --planos build/avance/planos_v --formato vertical

Los planos salen de `tests/scenes/capture_avance.tscn`. Escribe en `build/avance/`
la versión larga y la corta del formato pedido. Necesita ffmpeg y Pillow.
"""

import argparse
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "shared_assets/audio"
FONT = ROOT / "shared_assets/ui/fonts/EBGaramond-Variable.ttf"
OUT = ROOT / "build/avance"
FPS = 30
CREAM = (246, 236, 214, 255)
SIZES = {"vertical": (1080, 1920), "horizontal": (1920, 1080)}

# Plano, fotogramas que se usan, rótulo y traducción. "\n" parte la línea.
LONG = [
    ("1", 90, "No eres el Inca.", "You are not the Inca."),
    ("2", 90, "Eres Yauri.\nLevantas muros.", "You are Yauri. You build walls."),
    ("3", 90, "", ""),
    ("4a", 40, "Cusco, siglo XV.", "Cusco, 15th century."),
    ("4b", 40, "Todavía no es\nun imperio.", "Not yet an empire."),
    ("4c", 40, "Todavía no es\nun imperio.", "Not yet an empire."),
    ("5", 90, "«No hay refuerzos.»", "“No help is coming.”"),
    ("6", 120, "Los chancas\nestán al oeste.", "The Chancas are camped to the west."),
    ("7", 90, "El inca se va.\nMuchos se van detrás.", "The Inca leaves. Many follow."),
    ("8", 150, "«Dicen que hay\nsitio para tu hermana.\nPara ella sola.»", "“They have room for your sister. Only for her.”"),
    ("9", 90, "Me quedo.", "I'm staying."),
    ("10", 150, "", ""),
]
SHORT = [
    ("1", 66, "No eres el Inca.", "You are not the Inca."),
    ("2", 72, "Eres Yauri.\nLevantas muros.", "You are Yauri. You build walls."),
    ("5", 66, "«No hay refuerzos.»", "“No help is coming.”"),
    ("6", 84, "Los chancas\nestán al oeste.", "The Chancas are camped to the west."),
    ("9", 66, "Me quedo.", "I'm staying."),
    ("10", 96, "", ""),
]
# Sonidos: archivo, plano, segundos dentro del plano, duración, volumen.
# Un volumen de 0 dB deja el archivo como suena en el juego.
SOUNDS = [
    ("telar_golpe.wav", "1", 0.0, 0.3, 2),
    ("telar_golpe.wav", "1", 1.0, 0.3, -2),
    ("telar_golpe.wav", "1", 2.0, 0.3, -2),
    ("pasos_piedra_01.wav", "3", 0.6, 0.4, 4),
    ("pasos_piedra_02.wav", "3", 1.4, 0.4, 4),
    ("pasos_piedra_03.wav", "3", 2.2, 0.4, 4),
    ("murmullo_plaza.wav", "4a", 0.0, 4.0, -4),
    ("ofrenda_grano.wav", "4b", 0.2, 1.7, -6),
    ("pututu_caracola.wav", "5", 0.2, 4.3, 0),
    ("tambor_defensa.wav", "6", 0.6, 3.4, -4),
    ("pasos_tierra_01.wav", "7", 0.3, 0.35, 2),
    ("pasos_tierra_02.wav", "7", 0.9, 0.35, -1),
    ("pasos_tierra_03.wav", "7", 1.5, 0.35, -4),
    ("pasos_tierra_01.wav", "7", 2.1, 0.35, -8),
    ("respiracion.wav", "8", 0.8, 2.2, -6),
    ("respiracion.wav", "8", 3.0, 2.0, -9),
    ("honda_impacto.wav", "9", 0.3, 0.25, 4),
    ("honda_impacto.wav", "10", 0.0, 0.25, 6),
]
# Rótulos verticales fuera de su sitio: altura y cuerpo. El 8 deja libre la cara
# de la madre; el 9, el techo de la casa; los del 4, los tejados del mercado.
TALL_PLACES = {
    "4a": (1330, 112),
    "4b": (1330, 112),
    "4c": (1330, 112),
    "8": (1190, 86),
    "9": (235, 112),
}
# El viento calla en la conversación y en la respuesta.
WIND_OFF = ("8", "9")


def font(size: int, weight: int = 600) -> ImageFont.FreeTypeFont:
    result = ImageFont.truetype(str(FONT), size)
    result.set_variation_by_axes([weight])
    return result


def write_lines(canvas: Image.Image, text: str, size: int, top: int, weight: int = 600) -> int:
    """Texto centrado con sombra blanda; devuelve dónde acaba."""
    width = canvas.width
    face = font(size, weight)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    front = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    y = top
    for line in text.split("\n"):
        for layer, color in ((shadow, (0, 0, 0, 235)), (front, CREAM)):
            ImageDraw.Draw(layer).text((width / 2, y), line, font=face, fill=color, anchor="ma")
        y += round(size * 1.12)
    soft = shadow.filter(ImageFilter.GaussianBlur(size / 7))
    for layer in (soft, soft, front):
        canvas.alpha_composite(layer)
    return y


def caption(shot: str, text: str, english: str, tall: bool, target: Path) -> None:
    size = SIZES["vertical" if tall else "horizontal"]
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    # En vertical, las redes tapan la franja de abajo y la de arriba.
    top, body = TALL_PLACES.get(shot, (330, 112)) if tall else (90, 92)
    bottom = write_lines(canvas, text, body, top) if text else top
    if tall and english:
        write_lines(canvas, english, 44, bottom + 40, 500)
    canvas.save(target)


def end_card(tall: bool, target: Path) -> None:
    size = SIZES["vertical" if tall else "horizontal"]
    canvas = Image.new("RGBA", size, (12, 10, 8, 110))
    y = 640 if tall else 300
    y = write_lines(canvas, "Memorias del Perú", 122 if tall else 132, y, 700)
    y = write_lines(canvas, "Pachacútec — El despertar del Sol", 56 if tall else 60, y + 16, 500)
    y = write_lines(canvas, "En desarrollo", 64, y + 70, 600)
    note = "Ficción dentro de un tiempo documentado.\nLa ciudad y la ropa son una reconstrucción."
    write_lines(canvas, note, 36, 1420 if tall else 900, 500)
    canvas.save(target)


def run(command: list[str]) -> None:
    subprocess.run(["ffmpeg", "-y", "-v", "error", *command], check=True)


def build_audio(cut: list[tuple], target: Path) -> None:
    starts: dict[str, float] = {}
    ends: dict[str, float] = {}
    clock = 0.0
    for shot, frames, *_ in cut:
        starts[shot] = clock
        clock += frames / FPS
        ends[shot] = clock
    mute = "+".join(
        f"between(t,{starts[shot]:.2f},{ends[shot]:.2f})" for shot in WIND_OFF if shot in starts
    )
    inputs = ["-i", str(AUDIO / "ambiente_viento_andes.ogg")]
    chains = [f"[0:a]atrim=0:{clock:.3f},volume=10dB,volume='if({mute},0.25,1)':eval=frame[a0]"]
    labels = ["[a0]"]
    for name, shot, offset, length, gain in SOUNDS:
        if shot not in starts:
            continue
        length = min(length, clock - starts[shot] - offset)
        index = len(labels)
        inputs += ["-i", str(AUDIO / name)]
        fade = min(0.6, length * 0.4)
        delay = round((starts[shot] + offset) * 1000)
        chains.append(
            f"[{index}:a]aformat=channel_layouts=stereo,atrim=0:{length:.3f},"
            f"afade=t=out:st={length - fade:.3f}:d={fade:.3f},volume={gain}dB,"
            f"adelay={delay}:all=1[a{index}]"
        )
        labels.append(f"[a{index}]")
    chains.append(
        f"{''.join(labels)}amix=inputs={len(labels)}:duration=longest:normalize=0,"
        f"afade=t=out:st={clock - 1.2:.3f}:d=1.2,loudnorm=I=-16:TP=-1.5:LRA=14,"
        f"aresample=48000,apad,atrim=0:{clock:.3f}[out]"
    )
    run([*inputs, "-filter_complex", ";".join(chains), "-map", "[out]", str(target)])


def build(cut: list[tuple], frames_dir: Path, tall: bool, name: str) -> None:
    work = OUT / "trabajo"
    work.mkdir(parents=True, exist_ok=True)
    (OUT / ".gdignore").touch()
    clips = []
    for shot, frames, text, english in cut:
        overlay = work / f"{name}_{shot}.png"
        if shot == "10":
            end_card(tall, overlay)
        else:
            # En horizontal la caja de diálogo del juego ya se lee.
            shown = text if tall or shot != "8" else ""
            caption(shot, shown, english, tall, overlay)
        clip = work / f"{name}_{shot}.mp4"
        # El segundo corte del mismo rótulo no vuelve a aparecer desde cero.
        fade = "" if shot == "4c" else "fade=t=in:st=0.1:d=0.25:alpha=1,"
        blur = "gblur=sigma=5," if shot == "10" else ""
        run([
            "-framerate", str(FPS), "-i", str(frames_dir / f"plano_{shot}_%04d.jpg"),
            "-loop", "1", "-framerate", str(FPS), "-i", str(overlay),
            "-filter_complex",
            f"[0:v]{blur}setsar=1[b];[1:v]{fade}format=rgba[t];[b][t]overlay=0:0:shortest=1,"
            "format=yuv420p[v]",
            "-map", "[v]", "-frames:v", str(frames),
            "-c:v", "libx264", "-crf", "16", "-preset", "fast", str(clip),
        ])
        clips.append(clip)
    listing = work / f"{name}.txt"
    listing.write_text("".join(f"file '{clip}'\n" for clip in clips), encoding="utf-8")
    sound = work / f"{name}.wav"
    build_audio(cut, sound)
    seconds = sum(item[1] for item in cut) / FPS
    target = OUT / f"{name}.mp4"
    run([
        "-f", "concat", "-safe", "0", "-i", str(listing), "-i", str(sound),
        "-vf", f"fade=t=out:st={seconds - 0.6:.3f}:d=0.6",
        "-c:v", "libx264", "-crf", "23", "-preset", "medium", "-pix_fmt", "yuv420p",
        "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", str(target),
    ])
    write_subtitles(cut, OUT / f"{name}_en.srt")
    print(target)


def stamp(seconds: float) -> str:
    whole, milli = divmod(round(seconds * 1000), 1000)
    return f"00:{whole // 60:02d}:{whole % 60:02d},{milli:03d}"


def write_subtitles(cut: list[tuple], target: Path) -> None:
    blocks: list[list] = []
    clock = 0.0
    for _, frames, _, english in cut:
        end = clock + frames / FPS
        if english and blocks and blocks[-1][2] == english:
            blocks[-1][1] = end
        elif english:
            blocks.append([clock, end, english])
        clock = end
    lines = [
        f"{index}\n{stamp(start)} --> {stamp(end)}\n{text}\n"
        for index, (start, end, text) in enumerate(blocks, 1)
    ]
    target.write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--planos", type=Path, required=True)
    parser.add_argument("--formato", choices=sorted(SIZES), required=True)
    options = parser.parse_args()
    tall = options.formato == "vertical"
    for cut, seconds in ((LONG, "largo"), (SHORT, "corto")):
        build(cut, options.planos, tall, f"avance_{options.formato}_{seconds}")


if __name__ == "__main__":
    main()
