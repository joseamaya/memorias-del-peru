"""Texturas del terreno regional a partir del detalle del proyecto.

Terrain3D no usa el shader de superficies: pide para cada suelo un color con la
altura en alfa y una normal con la rugosidad en alfa. Se derivan de las tiras
CC0 de `shared_assets/textures` (ver su LICENSE.md), con el tinte de la sierra.

    python3 tools/build_terrain_textures.py
"""

from pathlib import Path

import numpy as np
from PIL import Image

FOLDER = Path(__file__).resolve().parent.parent / "shared_assets" / "textures"
SIZE = 1024
# Nombre: (capa de la tira, tinte sRGB, contraste del detalle).
GROUNDS = {
    "hierba": (5, (0.43, 0.41, 0.28), 1.0),
    "roca": (7, (0.45, 0.41, 0.36), 1.0),
}


def to_linear(value):
    return np.where(value <= 0.04045, value / 12.92, ((value + 0.055) / 1.055) ** 2.4)


def to_srgb(value):
    return np.where(value <= 0.0031308, value * 12.92, 1.055 * np.maximum(value, 1e-6) ** (1 / 2.4) - 0.055)


def layer(strip, index):
    return np.asarray(strip.crop((0, index * SIZE, SIZE, (index + 1) * SIZE)), dtype=np.float64) / 255.0


def save(name, rgb, alpha):
    data = np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)])
    image = Image.fromarray((data * 255 + 0.5).astype(np.uint8), "RGBA")
    image.save(FOLDER / name, quality=92, alpha_quality=95, exact=True)


def main():
    detail = Image.open(FOLDER / "superficies_detalle.webp").convert("RGBA")
    normal = Image.open(FOLDER / "superficies_normal.webp").convert("RGB")
    for name, (index, tint, contrast) in GROUNDS.items():
        source = layer(detail, index)
        factor = 1.0 + (source[..., :3] * 2.0 - 1.0) * contrast
        color = to_srgb(to_linear(np.array(tint)) * factor)
        light = source[..., :3].mean(axis=2)
        height = (light - light.min()) / max(np.ptp(light), 1e-6)
        save(f"terreno_{name}.webp", color, height)
        save(f"terreno_{name}_normal.webp", layer(normal, index), np.maximum(source[..., 3], 0.8))
        print(name, "listo")


if __name__ == "__main__":
    main()
