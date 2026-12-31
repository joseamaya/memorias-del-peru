"""Piezas propias de los chancas (PCH-074): trenzas menudas, cordones y manta cruzada.

Cieza de León (cap. XC) cuenta que los chancas llevaban el pelo largo en trenzas
menudas, con cordones de lana que caían por debajo de la barba, y que vestían manta
y camiseta de lana. Lo escribe un siglo después de 1438: aquí es reconstrucción (R),
como el número de trenzas, su largo y la manera de cruzar la manta.

Lo usa `pch_vecinos.py`, que monta el cuerpo y le pasa la malla en construcción.
"""

import math

import numpy as np

# Trenzas de sien a sien, por detrás.
FIRST, LAST = math.radians(48.0), math.radians(312.0)
# A la altura de los ojos ninguna pasa por delante de la oreja: taparía la cara.
EAR, SPREAD = math.radians(80.0), math.radians(24.0)
STEPS, SIDES = 20, 4


def tube(path, radius, sides=SIDES):
	"""Filas de un cordón que sigue `path`; `radius` da el grueso en cada paso."""
	path = np.asarray(path)
	ahead = np.gradient(path, axis=0)
	ahead /= np.maximum(np.linalg.norm(ahead, axis=1, keepdims=True), 1e-9)
	rows = []
	across = np.array([1.0, 0.0, 0.0])
	for k, (point, way) in enumerate(zip(path, ahead)):
		across = across - way * (across @ way)
		across /= max(np.linalg.norm(across), 1e-9)
		other = np.cross(way, across)
		rows.append([
			point + (across * math.cos(a) + other * math.sin(a)) * radius(k)
			for a in np.linspace(0.0, 2.0 * math.pi, sides, endpoint=False)
		])
	return rows


def build_plaits(part, skull, top, body, head, count, rng):
	"""Trenzas finas pegadas al cráneo y sueltas sobre el pecho y la espalda."""
	eyes = top - 0.115
	for index, turn in enumerate(np.linspace(FIRST, LAST, count)):
		side = 1.0 if turn < math.pi else -1.0
		away = turn if side > 0.0 else 2.0 * math.pi - turn
		sense = -1.0 if away < math.radians(112.0) else 1.0
		index_share = (away - FIRST) / math.radians(64.0)
		ear = EAR + SPREAD * max(0.0, min(1.0, index_share))
		loose = head[2] - 0.20 - 0.09 * rng.random()
		path = []
		for step in range(STEPS + 1):
			t = step / float(STEPS)
			z = top - 0.012 - (top - 0.012 - loose) * t
			drop = min(1.0, (top - z) / (top - eyes))
			angle = max(away, away + (ear - away) * drop**0.7)
			ring = skull.ring(skull.hull(max(z, eyes - 0.045), 0.014) - 0.018 * (1.0 - drop), z)
			column = side * angle / (2.0 * math.pi) * len(ring) % len(ring)
			low = int(column)
			share = column - low
			point = ring[low] * (1.0 - share) + ring[(low + 1) % len(ring)] * share
			hang = min(1.0, max(0.0, (eyes - 0.05 - z) / 0.12))
			if hang > 0.0:
				# Sueltas, se apartan del hombro y descansan en la ropa.
				goal = side * (0.072 + 0.062 * index_share if sense < 0.0 else 0.145 * abs(math.sin(angle)) ** 0.8)
				point[0] += (goal - point[0]) * hang
				near = body[(np.abs(body[:, 2] - z) < 0.030) & (np.abs(body[:, 0] - point[0]) < 0.030)]
				near = near[(near[:, 1] - head[1]) * sense > -0.02]
				if len(near):
					rest = float((near[:, 1] * sense).max()) + 0.010
					point[1] = sense * max(point[1] * sense, rest)
			path.append(point)
		path = np.array(path)
		firm = path[:, 1] * (sense if sense > 0.0 else -1.0)
		for _ in range(4):
			path[1:-1] = (path[:-2] + 2.0 * path[1:-1] + path[2:]) / 4.0
			path[:, 1] = sense * np.maximum(path[:, 1] * sense, firm - 0.006)
		wide = 0.0078 + 0.0012 * rng.random()

		def radius(k, wide=wide):
			if k in (0, STEPS):
				return wide * 0.3
			return wide * (1.0 + (0.16 if k % 2 else -0.16)) * (1.0 - 0.25 * k / STEPS)

		def weigh(point):
			t = min(1.0, max(0.0, (point[2] - head[2] + 0.13) / 0.13))
			return {"Head": t, "spine_03": 1.0 - t}

		part.grid(tube(path, radius), "hair", weigh)


def build_cords(part, skull, top, chin, uv_of):
	"""Dos cordones de lana, de sien a sien, que cuelgan por debajo de la barba."""
	jaw = chin + 0.040
	for extra, fall in ((0.006, 0.014), (0.009, 0.040)):
		path = []
		for u in np.linspace(-1.0, 1.0, 23):
			# Baja por delante de la oreja, dobla en la quijada y pasa bajo la barba.
			down = min(1.0, (1.0 - abs(u)) / 0.42)
			under = max(0.0, 1.0 - abs(u) / 0.58)
			z = top - 0.100 + (jaw - top + 0.100) * down - (jaw - chin + fall) * math.sin(under * math.pi / 2.0)
			angle = math.radians(94.0) * (1.0 - under)
			ring = skull.ring(skull.hull(max(z, chin + 0.012), 0.014) + extra - 0.022 * under, z)
			column = (math.copysign(angle, u) / (2.0 * math.pi) * len(ring)) % len(ring)
			low = int(column)
			share = column - low
			path.append(ring[low] * (1.0 - share) + ring[(low + 1) % len(ring)] * share)
		path = np.array(path)
		path[1:-1] = (path[:-2] + 2.0 * path[1:-1] + path[2:]) / 4.0
		start = len(part.uvs)
		part.grid(tube(path, lambda _k: 0.0038), "belt", lambda _p: {"Head": 1.0})
		part.uvs[start:] = uv_of(part.uvs[start:])


def wide_fold(seed):
	"""Desplazamientos y vuelo de la manta doblada en bandolera."""
	rows = []
	for k, shift in enumerate(np.linspace(-0.100, 0.100, 9)):
		edge = k in (0, 8)
		rows.append((shift, -0.010 if edge else 0.006 + 0.006 * math.sin(k * 2.3 + seed)))
	return rows
