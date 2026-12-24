"""Relieve de las montañas que rodean la región de la campaña 01.

Calcula la forma que deja el agua en una sierra: cada punto baja hacia el vecino
más empinado, los cauces que recogen más agua son más tendidos y las laderas no
pasan de su pendiente de reposo. De ahí salen crestas, contrafuertes y quebradas.

Los caminos, los sectores y el río son suelo fijo: ahí el relieve no cambia. La
forma es una reconstrucción aproximada, no la topografía real de la zona.

    python3 tools/build_mountain_relief.py
"""

import heapq
import re
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
CAMPAIGN = ROOT / "campaigns" / "01_pachacutec"
OUT = CAMPAIGN / "assets" / "terrain"
SEED = 1438
NEAR_HALF, NEAR_CELLS = 2048.0, 512
FAR_HALF, FAR_CELLS = 8192.0, 512
# Suelo fijo alrededor de rutas, río y sectores, y ancho de la transición.
KEEP_ROUTE, KEEP_RIVER, KEEP_SECTOR = 70.0, 120.0, 40.0
BLEND = 160.0
# Lo que vale cada unidad de los 16 bits, y el código del cero. El cero es exacto
# para que el suelo donde se juega no se mueva ni un milímetro.
NEAR_UNIT, NEAR_ZERO = 1.0 / 32.0, 32768
FAR_UNIT, FAR_ZERO = 1.0 / 8.0, 0
STEEPEST = 1.0
SECTORS = [  # Centro y semiancho, como en CampaignRegion y CampaignRoutes.
    (1200, 400, 175, 150), (750, 150, 200, 200), (300, 0, 150, 125),
    (-700, 350, 200, 150), (-1300, 100, 165, 150), (-1650, 0, 200, 175),
]
CITY, CITY_KEEP = (1200.0, 400.0), 345.0
# Macizo nevado del horizonte, al sureste: centro, radio y cuánto se empina.
SNOW_PEAK, SNOW_RADIUS, SNOW_GAIN = (6300.0, 3300.0), 2100.0, 2.3
NEIGHBOURS = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)]


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def river_z(x):
    return 260.0 + 140.0 * np.sin(x / 420.0)


def segment_distance(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz), 0, 1)
    return np.hypot(x - a[0] - dx * t, z - a[1] - dz * t)


def base_relief(x, z):
    """El mismo perfil que `CampaignRegion.height_at`, sin rellanos."""
    away = np.abs(z - river_z(x))
    height = 3420.0 + 780.0 * (1 - smooth(-1700, 1200, x))
    height += np.maximum(away - 420, 0) * 0.36 + smooth(750, 1300, np.abs(z)) * 300
    height += 22 * np.sin(x / 110) + 18 * np.cos(z / 85) + 8 * np.sin((x + z) / 55)
    height += -10 * np.exp(-((away / 35) ** 2))
    cut = segment_distance(x, z, (-700, river_z(-700.0)), (-1050, -350))
    height += -160 * np.exp(-((cut / 170) ** 2))
    height += -90 * np.exp(-(((x + 1300) / 220) ** 2) - ((z - 100) / 180) ** 2)
    return height - 50 * smooth(-1450, -1750, x)


def region_level(x):
    """Altura general de la región: sube del Cusco al paso y baja pasada la puna."""
    west = 400.0 * smooth(-2300, -7000, x)
    return 3420.0 + 780.0 * (1 - smooth(-1700, 1200, x)) - 50 * smooth(-1450, -1750, x) - west


def route_segments():
    for path in sorted((CAMPAIGN / "data" / "routes").glob("*.tres")):
        found = re.search(r"points = PackedVector3Array\(([^)]*)\)", path.read_text())
        values = [float(v) for v in found.group(1).split(",")]
        points = [(values[i], values[i + 2]) for i in range(0, len(values), 3)]
        yield from zip(points, points[1:])


def play_distance(x, z):
    """Metros hasta el suelo donde se juega; cero o menos, dentro."""
    away = np.hypot(x - CITY[0], z - CITY[1]) - CITY_KEEP
    for cx, cz, hx, hz in SECTORS:
        dx = np.maximum(np.abs(x - cx) - hx - KEEP_SECTOR, 0)
        dz = np.maximum(np.abs(z - cz) - hz - KEEP_SECTOR, 0)
        away = np.minimum(away, np.hypot(dx, dz))
    for a, b in route_segments():
        away = np.minimum(away, segment_distance(x, z, a, b) - KEEP_ROUTE)
    steps = np.arange(-1760, 1300, 60.0)
    for a, b in zip(steps, steps[1:]):
        line = segment_distance(x, z, (a, river_z(a)), (b, river_z(b)))
        away = np.minimum(away, line - KEEP_RIVER)
    return away


# Los valles que salen de la región; su fondo sigue la altura general.
VALLEYS = [
    [(1300, 265), (2100, 420), (2700, 250), (3300, 300), (3900, 640), (4600, 700), (6300, 350), (8300, 500)],
    [(-1760, 60), (-2500, 250), (-3000, 20), (-3600, 0), (-4500, 420), (-5200, 500), (-8300, 200)],
    [(3300, 300), (3750, -500), (3700, -1700), (3250, -2900), (3200, -4200), (3900, -8300)],
    [(-2500, 250), (-2900, 1400), (-2700, 2700), (-1700, 5000), (-2200, 8300)],
    [(8300, 5200), (6100, 5500), (4300, 5200), (3100, 4500), (1700, 4300)],
    [(-3600, 0), (-3700, -1300), (-3300, -2600), (-1900, -3500), (-1000, -4600), (-1300, -8300)],
]


def noise(x, z, scale, seed):
    """Ruido de valor suave en coordenadas de mundo."""
    table = np.random.default_rng(seed).random((256, 256))
    u, v = x / scale + 128.0, z / scale + 128.0
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    f, g = u - i, v - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    i, j = i % 256, j % 256
    i1, j1 = (i + 1) % 256, (j + 1) % 256
    top = table[j, i] * (1 - f) + table[j, i1] * f
    return (top * (1 - g) + (table[j1, i] * (1 - f) + table[j1, i1] * f) * g) * 2 - 1


def fractal(x, z, scale, seed, octaves):
    total = np.zeros_like(x)
    for octave in range(octaves):
        total += noise(x, z, scale / 2**octave, seed + octave) * 0.5**octave
    return total


def grid(half, cells):
    axis = (np.arange(cells) + 0.5) * (2 * half / cells) - half
    return np.meshgrid(axis, axis)


def sample(data, half, x, z):
    """Lectura bilineal de una rejilla centrada en el origen."""
    cells = data.shape[0]
    u = np.clip((x + half) / (2 * half) * cells - 0.5, 0, cells - 1.001)
    v = np.clip((z + half) / (2 * half) * cells - 0.5, 0, cells - 1.001)
    i, j = u.astype(int), v.astype(int)
    f, g = u - i, v - j
    top = data[j, i] * (1 - f) + data[j, i + 1] * f
    return top * (1 - g) + (data[j + 1, i] * (1 - f) + data[j + 1, i + 1] * f) * g


def fill(height, fixed):
    """Inunda desde el suelo fijo: ningún punto se queda sin salida."""
    n = height.shape[0]
    z = height.ravel().tolist()
    done = fixed.ravel().tolist()
    heap = [(z[i], i) for i in np.flatnonzero(fixed.ravel()).tolist()]
    heapq.heapify(heap)
    while heap:
        level, i = heapq.heappop(heap)
        row, column = divmod(i, n)
        for dr, dc in NEIGHBOURS:
            r, c = row + dr, column + dc
            if 0 <= r < n and 0 <= c < n:
                k = r * n + c
                if not done[k]:
                    done[k] = True
                    z[k] = max(z[k], level + 0.01)
                    heapq.heappush(heap, (z[k], k))
    return np.array(z).reshape(n, n)


def erode(height, fixed, cell, steepness, repose, rounds):
    """Busca el equilibrio entre cauces y laderas."""
    n = height.shape[0]
    z = fill(height, fixed)
    index = np.arange(n * n).reshape(n, n)
    rng = np.random.default_rng(SEED)
    limit, steep = repose.ravel().tolist(), steepness.ravel()
    is_fixed = fixed.ravel()
    for turn in range(rounds):
        best = np.zeros((n, n))
        receiver, length = index.copy(), np.zeros((n, n))
        padded = np.pad(z, 1, constant_values=1e9)
        for dr, dc in NEIGHBOURS:
            other = padded[1 + dr : n + 1 + dr, 1 + dc : n + 1 + dc]
            span = cell * np.hypot(dr, dc)
            slope = (z - other) / span * (1 + 0.25 * rng.random((n, n)))
            take = slope > best
            best = np.where(take, slope, best)
            receiver = np.where(take, index + dr * n + dc, receiver)
            length = np.where(take, span, length)
        order = np.argsort(z.ravel(), kind="stable")
        down = receiver.ravel().tolist()
        area = [cell * cell] * (n * n)
        for i in order[::-1].tolist():
            if down[i] != i:
                area[down[i]] += area[i]
        channel = (steep * (np.array(area) / 1e4) ** -0.32).tolist()
        spans, new = length.ravel().tolist(), z.ravel().tolist()
        held = is_fixed.tolist()
        for i in order.tolist():
            if not held[i] and down[i] != i:
                new[i] = new[down[i]] + spans[i] * min(channel[i], limit[i])
        target = np.array(new).reshape(n, n)
        z = np.where(fixed, z, z + (target - z) * (0.7 if turn < rounds - 1 else 1.0))
        if turn < rounds - 1:
            z = fill(z, fixed) if turn % 6 == 5 else z
    return z, np.array(area).reshape(n, n)


def soften(z, fixed, times, share):
    for _ in range(times):
        p = np.pad(z, 1, mode="edge")
        mean = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4
        z = np.where(fixed, z, z + (mean - z) * share)
    return z


def rock(x, z):
    """Dónde la ladera es dura: ahí aguanta más pendiente."""
    return smooth(-0.1, 0.5, fractal(x, z, 1500, 40, 3))


def build(half, cells, start, rounds, held):
    """Refina de rejilla gruesa a fina para que los cauces grandes manden."""
    height, area = start, None
    levels = [cells // 4, cells // 2, cells] if height is None else [cells]
    for size in levels:
        x, z = grid(half, size)
        cell = 2 * half / size
        fixed, level = held(x, z)
        if height is None:
            guess = 500 + 300 * fractal(x, z, 2600, 7, 5)
        else:
            guess = height(x, z) + fractal(x, z, cell * 5, 90, 3) * cell * 0.3
        guess = np.where(fixed, level, guess)
        snow = 1 - smooth(0.25, 1.0, np.hypot(x - SNOW_PEAK[0], z - SNOW_PEAK[1]) / SNOW_RADIUS)
        hard = rock(x, z)
        steep = 0.62 + 0.25 * hard + 0.22 * fractal(x, z, 700, 60, 3) + SNOW_GAIN * 0.3 * snow
        repose = 0.62 + 0.26 * hard + 0.16 * fractal(x, z, 260, 70, 3) + 0.45 * snow
        eroded, area = erode(guess, fixed, cell, steep, repose, rounds)
        data = eroded
        height = lambda px, pz, d=data: sample(d, half, px, pz)
    return data, area


def far_held(x, z):
    cell = x[0, 1] - x[0, 0]
    fixed = play_distance(x, z) <= 0
    level = base_relief(x, z) - region_level(x)
    for line in VALLEYS:
        for a, b in zip(line, line[1:]):
            away = segment_distance(x, z, a, b)
            here = (away < max(90.0, cell * 0.75)) & ~fixed
            level = np.where(here, away * 0.04 - 15, level)
            fixed = fixed | here
    return fixed, level


def shades(z, area, cell, hard, half):
    """Tinte del suelo: quebradas verdes y oscuras, crestas claras, roca gris."""
    x, y = grid(half, z.shape[0])
    dz, dx = np.gradient(z, cell)
    slope = np.hypot(dx, dz)
    hollow = np.zeros_like(z)
    for size in (2, 5, 12):
        near = z.copy()
        for axis in (0, 1):
            for step in (size, -size):
                near = near + np.roll(z, step, axis)
        hollow += np.clip((near / 5 - z) / (size * cell * 0.16), -1, 1) / 3
    wet = smooth(4.2, 6.2, np.log10(area)) * 0.6 + np.clip(hollow, 0, 1) * 0.6
    color = np.ones(z.shape + (3,)) * np.array([0.93, 0.90, 0.84])
    patch = fractal(x, y, 420, 120, 4)[..., None]
    color = color * (1 + patch * np.array([0.10, 0.06, 0.02]))
    color = color + (np.array([0.60, 0.70, 0.50]) - color) * np.clip(wet, 0, 0.85)[..., None]
    rough = np.clip(slope + 0.18 * fractal(x, y, 130, 170, 3), 0, 2)
    bare = (smooth(0.48, 0.74, rough) * (0.35 + 0.65 * hard))[..., None]
    color = color + (np.array([0.70, 0.67, 0.68]) - color) * bare
    light = 1 - 0.46 * np.clip(hollow, 0, 1) + 0.12 * np.clip(-hollow, 0, 1)
    return np.clip(color * light[..., None], 0, 1)


def slump(z, fixed, cell, times):
    """Tumba los cortes que pasan de 45°, que solo salen en las uniones."""
    for _ in range(times):
        p = np.pad(z, 1, mode="edge")
        lowest = np.minimum.reduce([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])
        z = np.where(fixed, z, np.minimum(z, lowest + STEEPEST * cell))
    return z


def save_height(path, data, unit, zero):
    """Altura en 16 bits: el rojo lleva la parte alta y el verde la baja."""
    code = np.clip(np.round(data / unit) + zero, 0, 65535).astype(np.uint16)
    pixels = np.dstack([code >> 8, code & 255, np.zeros_like(code)]).astype(np.uint8)
    Image.fromarray(pixels, "RGB").save(path, optimize=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    far, far_area = build(FAR_HALF, FAR_CELLS, None, 24, far_held)
    print("sierra lejana, sobre el valle", far.min(), far.max())

    def near_held(x, z):
        fixed = play_distance(x, z) <= 0
        level = np.where(fixed, base_relief(x, z) - region_level(x), sample(far, FAR_HALF, x, z))
        fixed[0, :] = fixed[-1, :] = fixed[:, 0] = fixed[:, -1] = True
        return fixed, level

    near, near_area = build(
        NEAR_HALF, NEAR_CELLS, lambda x, z: sample(far, FAR_HALF, x, z), 18, near_held
    )
    x, z = grid(NEAR_HALF, NEAR_CELLS)
    held = near_held(x, z)[0]
    near = slump(near, held, 2 * NEAR_HALF / NEAR_CELLS, 80)
    near = soften(near, held, 2, 0.6) + region_level(x)
    # Rejilla del terreno del juego: el punto (i, j) está en -2048 + 4 i.
    axis = np.arange(1024) * 4.0 - NEAR_HALF
    px, pz = np.meshgrid(axis, axis)
    share = smooth(0, BLEND, play_distance(px, pz))
    fine = sample(near, NEAR_HALF, px, pz)
    # Peñas y surcos: más bastos donde la roca es dura.
    crag = 1 - np.abs(fractal(px, pz, 60, 150, 3))
    fine += (crag - 0.6) * (4.0 + 11.0 * rock(px, pz)) * share
    delta = (fine - base_relief(px, pz)) * share
    save_height(OUT / "montanas_cerca.png", delta, NEAR_UNIT, NEAR_ZERO)
    whole = base_relief(px, pz) + delta
    big_area = np.maximum(sample(near_area, NEAR_HALF, px, pz), 1)
    tint = shades(whole, big_area, 4.0, rock(px, pz), NEAR_HALF)
    tint = 1 + (tint - 1) * (0.25 + 0.75 * share[..., None])
    Image.fromarray((tint * 255 + 0.5).astype(np.uint8), "RGB").save(
        OUT / "montanas_cerca_color.webp", quality=90
    )
    far = soften(far, far_held(*grid(FAR_HALF, FAR_CELLS))[0], 1, 0.5) + region_level(grid(FAR_HALF, FAR_CELLS)[0])
    save_height(OUT / "montanas_lejos.png", far, FAR_UNIT, FAR_ZERO)
    fx, fz = grid(FAR_HALF, FAR_CELLS)
    tint = shades(far, far_area, 32.0, rock(fx, fz), FAR_HALF)
    Image.fromarray((tint * 255 + 0.5).astype(np.uint8), "RGB").save(
        OUT / "montanas_lejos_color.webp", quality=92
    )
    dz, dx = np.gradient(far, 32.0)
    normal = np.dstack([-dx, np.ones_like(dx), -dz]) / np.sqrt(1 + dx**2 + dz**2)[..., None]
    Image.fromarray(((normal * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), "RGB").save(
        OUT / "montanas_lejos_normal.webp", quality=95
    )
    print("lejos", far.min(), far.max())
    dz, dx = np.gradient(whole, 4.0)
    slope = np.degrees(np.arctan(np.hypot(dx, dz)))
    print("cambio", delta.min(), delta.max(), "pendiente p50/p95/max",
          np.percentile(slope, [50, 95, 100]).round(1), "fijo %", (share == 0).mean().round(3))


if __name__ == "__main__":
    main()
