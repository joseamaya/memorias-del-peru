"""Genera los vecinos vestidos de la campaña 01 (PCH-018).

Cuerpo, cara, ojos y pelo: Universal Base Characters de Quaternius (CC0). La
ropa, las trenzas y los atlas son autoría propia. Es reconstrucción (R): ni los
rostros son retratos ni las medidas de la ropa están documentadas.

La ropa se modela sobre la postura de espera, con los brazos bajados, y luego se
lleva a la postura de reposo del esqueleto; así cae como tela y no copia la
musculatura. Cada persona sale como una sola malla con un solo material; quién es
cada una está en `pch_elenco.py`. El GLB no lleva texturas: el color se guarda aparte, en
`<nombre>.webp`; el relieve, en `<nombre>_normal.webp`, y la rugosidad es una para todos.

Uso, desde la raíz del repositorio:

    blender --background --factory-startup \
        --python campaigns/01_pachacutec/assets/blender/pch_vecinos.py -- \
        [--only madre,calle_a] [--out DIR] [--preview "DIR/{}.png"]
"""

import argparse
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import pch_chancas  # noqa: E402
from pch_elenco import SPECS, VARIANTS  # noqa: E402

REPO = os.path.normpath(os.path.join(HERE, "..", "..", "..", ".."))
SOURCE = os.path.join(REPO, "shared_assets", "characters")
UBC = os.path.join(SOURCE, "quaternius")
DEFAULT_OUT = os.path.normpath(os.path.join(HERE, "..", "models"))

ATLAS = 1024
# Las celdas se miden sobre 1024; los atlas se pintan a esta escala.
FINE = 2
# Celdas del atlas en píxeles: x, y (desde abajo), ancho y alto.
CELLS = {
	"head": (0, 512, 352, 512),
	"body": (352, 512, 384, 384),
	"belt": (352, 896, 672, 128),
	"hair": (736, 640, 256, 256),
	"eyes": (736, 512, 128, 128),
	"flat": (864, 512, 128, 128),
	"dress": (0, 0, 512, 512),
	"shawl": (512, 0, 512, 512),
}
# Recorte de la cabeza en el espacio UV de UBC, a la resolución original.
HEAD_UV = (0.0, 0.370, 0.650, 1.0)

# Lana natural y tintes apagados, en sRGB.
WOOL = {
	"cream": (0.62, 0.55, 0.44),
	"tan": (0.52, 0.42, 0.30),
	"brown": (0.36, 0.25, 0.17),
	"dark": (0.19, 0.14, 0.11),
	"grey": (0.47, 0.44, 0.40),
	"red": (0.39, 0.16, 0.13),
	"ochre": (0.55, 0.40, 0.21),
	"blue": (0.21, 0.27, 0.34),
}
COPPER, LEATHER = (0.55, 0.33, 0.20), (0.33, 0.22, 0.14)

ARM = ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")
FINGERS = ARM[3:]
SEG = 64
# Corrección de la postura de espera, igual que en `NpcClips`: piernas juntas y
# dedos sueltos en vez de la planta de combate del clip.
STANCE, RELAXED = math.radians(8.0), 0.35
# Lo pone `build` según la persona; ver `torso_weights`.
EVEN_SPINE = {"on": False}


class Part:
	"""Malla en construcción: puntos posados, pesos, caras y UV del atlas."""

	def __init__(self):
		self.points, self.weights, self.uvs, self.faces = [], [], [], []

	def add(self, point, weights, uv):
		self.points.append(point)
		self.weights.append(weights)
		self.uvs.append(uv)
		return len(self.points) - 1

	def grid(self, rows, cell, weigh, closed=True):
		"""Une filas de puntos; `rows` va de arriba abajo."""
		count = len(rows[0])
		drops = [0.0]
		for a, b in zip(rows, rows[1:]):
			drops.append(drops[-1] + float(np.mean(np.linalg.norm(np.array(b) - np.array(a), axis=1))))
		columns = count + 1 if closed else count
		ids = []
		for row, drop in zip(rows, drops):
			line = []
			for c in range(columns):
				point = np.array(row[c % count], dtype=float)
				uv = cell_uv(cell, c / (columns - 1.0), 1.0 - drop / drops[-1])
				line.append(self.add(point, weigh(point), uv))
			ids.append(line)
		for r in range(len(rows) - 1):
			for c in range(columns - 1):
				a, b, d, e = ids[r][c], ids[r][c + 1], ids[r + 1][c + 1], ids[r + 1][c]
				self.faces += [(a, e, d), (a, d, b)]


def cell_uv(cell, u, v):
	x, y, w, h = CELLS[cell]
	pad = 2.0
	return (
		(x + pad + min(1.0, max(0.0, u)) * (w - 2 * pad)) / ATLAS,
		(y + pad + min(1.0, max(0.0, v)) * (h - 2 * pad)) / ATLAS,
	)


def flat_uv(slot):
	return cell_uv("flat", (slot + 0.5) / 5.0, 0.5)


def slot_uvs(uvs, cell, slot, turns, rise):
	"""Lleva el dibujo de una pieza a su columna de tela, repetido en vaivén."""
	x, y, w, h = CELLS[cell]
	result = []
	for u, v in uvs:
		a, b = (u * ATLAS - x) / w * turns, (v * ATLAS - y) / h * rise
		a, b = 1.0 - abs(a % 2.0 - 1.0), 1.0 - abs(b % 2.0 - 1.0)
		result.append(cell_uv("flat", (slot + 0.12 + 0.76 * a) / 5.0, b))
	return result


def smoothstep(a, b, x):
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# --- Cuerpo ---------------------------------------------------------------


def import_gltf(path):
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=path)
	return [o for o in bpy.data.objects if o not in before and not o.name.startswith("Icos")]


def mesh_arrays(obj, bone_index):
	mesh = obj.data
	mesh.calc_loop_triangles()
	points = np.array([v.co[:] for v in mesh.vertices])
	weights = np.zeros((len(points), len(bone_index)))
	names = {g.index: g.name for g in obj.vertex_groups}
	for v in mesh.vertices:
		for g in v.groups:
			if names[g.group] in bone_index:
				weights[v.index, bone_index[names[g.group]]] = g.weight
	total = weights.sum(axis=1, keepdims=True)
	if total.min() <= 0.0:
		weights[total[:, 0] <= 0.0, bone_index["Head"]] = 1.0
		total = weights.sum(axis=1, keepdims=True)
	uv = np.zeros((len(points), 2))
	layer = mesh.uv_layers[0].data
	for loop in mesh.loops:
		uv[loop.vertex_index] = layer[loop.index].uv[:]
	faces = np.array([t.vertices[:] for t in mesh.loop_triangles])
	return points, weights / total, uv, faces


def idle_pose(armature):
	"""Matrices de piel de la postura de espera del juego (clip Idle de UAL1)."""
	objects = import_gltf(os.path.join(SOURCE, "mannequin", "ual1_standard.glb"))
	source = next(o for o in objects if o.type == "ARMATURE")
	action = next(a for a in bpy.data.actions if a.name in ("Idle", "Idle_Loop"))
	source.animation_data_create()
	source.animation_data.action = action
	source.animation_data.action_slot = action.slots[0]
	bpy.context.scene.frame_set(1)
	bpy.context.view_layer.update()
	for bone in armature.pose.bones:
		if bone.name in source.pose.bones:
			bone.rotation_mode = "QUATERNION"
			bone.matrix_basis = source.pose.bones[bone.name].matrix_basis.copy()
			if bone.name == "pelvis":
				bone.location = (0.0, 0.0, 0.0)
			elif bone.name.startswith(FINGERS):
				# El clip cierra los puños: de espera, la mano va suelta.
				bone.rotation_quaternion = Quaternion().slerp(bone.rotation_quaternion, RELAXED)
	bpy.context.view_layer.update()
	for side, sign in (("l", 1.0), ("r", -1.0)):
		for name, angle in (("thigh_", STANCE), ("foot_", -STANCE)):
			bone = armature.pose.bones[name + side]
			head = Matrix.Translation(bone.head)
			turn = Matrix.Rotation(sign * angle, 4, "Y")
			bone.matrix = head @ turn @ head.inverted() @ bone.matrix
			bpy.context.view_layer.update()
	result = {
		b.name: np.array(b.matrix @ b.bone.matrix_local.inverted()) for b in armature.pose.bones
	}
	for obj in objects:
		bpy.data.objects.remove(obj)
	return result


def shape_head(points, share, spec, joint):
	"""Rasgos propios sobre la cabeza base; `share` es cuánto manda la cabeza."""
	eye = 1.656 if spec["gender"] == "Female" else 1.701
	x, y, z = points[:, 0], points[:, 1], points[:, 2]
	front = smoothstep(0.02, -0.06, y) * share
	low = smoothstep(eye - 0.035, eye - 0.085, z) * share
	z -= (spec["long"] - 1.0) * np.maximum(0.0, eye - 0.015 - z) * share
	x *= 1.0 + (spec["jaw"] - 1.0) * low
	cheek = np.exp(-(((z - eye + 0.030) / 0.020) ** 2)) * share
	x *= 1.0 + (spec["cheek"] - 1.0) * cheek
	nose = np.exp(-(((z - eye + 0.036) / 0.018) ** 2 + (x / 0.017) ** 2)) * front
	x *= 1.0 + 1.6 * (spec["nose"] - 1.0) * nose
	y -= 0.035 * (spec["nose"] - 1.0) * nose
	mouth = eye - 0.077
	lips = np.exp(-(((z - mouth) / 0.010) ** 2 + (x / 0.022) ** 2)) * front
	y -= 0.018 * (spec["lips"] - 1.0) * lips
	grow_head(points, share, spec, joint)


def grow_head(points, share, spec, joint):
	"""Los niños tienen la cabeza grande para su cuerpo."""
	points += (points - joint) * ((spec["head"] - 1.0) * share)[:, None]


def narrow_eyes(points, gender, amount=0.87):
	"""La cabeza base tiene ojos de dibujo: se cierran hacia su centro."""
	level = 1.6565 if gender == "Female" else 1.699
	for side in (-1.0, 1.0):
		x, z = points[:, 0] - side * 0.0320, points[:, 2] - level
		share = np.exp(-((np.hypot(x / 0.034, z / 0.024)) ** 4)) * (points[:, 1] < -0.02)
		points[:, 0] -= x * share * (1.0 - amount) * 0.45
		points[:, 2] -= z * share * (1.0 - amount)


def soften_face(points, gender, age, is_brow=False, thick=1.0, frown=0.0):
	"""Cejas más finas y abiertas, comisuras relajadas y, con la edad, mejillas."""
	mouth, half = (1.580, 0.022) if gender == "Female" else (1.622, 0.026)
	x, y, z = points[:, 0], points[:, 1], points[:, 2]
	if is_brow:
		for side in (-1.0, 1.0):
			mask = x * side > 0.0
			center = points[mask].mean(axis=0)
			dx, dz = (x[mask] - center[0]) * side, z[mask] - center[2]
			angle = math.radians((3.0 if gender == "Female" else 1.5) - frown)
			dz *= (0.55 if gender == "Female" else 0.68) * thick
			# El extremo interior sube y el exterior baja: se va el ceño.
			z[mask] = center[2] + 0.001 + dz - math.sin(angle) * dx
		return
	front = y < -0.03
	corner = np.exp(-(((np.abs(x) - half) / 0.010) ** 2 + ((z - mouth) / 0.010) ** 2))
	z += np.where(front, 0.0032 * corner, 0.0)
	cheek = np.exp(-(((np.abs(x) - 0.045) / 0.016) ** 2 + ((z - mouth - 0.012) / 0.020) ** 2))
	y += np.where(front, (0.0035 * min(age, 1.0) + 0.012 * max(0.0, age - 0.6)) * cheek, 0.0)


def slim(points, weights, names, bones, factor):
	"""Adelgaza brazos y cuello hacia el eje de su hueso."""
	for name, (head, tail) in bones.items():
		if not name.startswith(("upperarm", "lowerarm", "neck")):
			continue
		amount = weights[:, names[name]][:, None] * (1.0 - factor)
		axis = (tail - head) / np.linalg.norm(tail - head)
		along = ((points - head) @ axis)[:, None] * axis + head
		points += (along - points) * amount


# --- Ropa -----------------------------------------------------------------


class Drape:
	"""Envolvente convexa del cuerpo posado, por rodajas horizontales."""

	def __init__(self, points, axis_y):
		self.points, self.axis_y = points, axis_y
		self.angles = np.linspace(0.0, 2.0 * math.pi, SEG, endpoint=False)
		self.directions = np.stack([np.sin(self.angles), -np.cos(self.angles)], axis=1)

	def hull(self, z, band=0.03):
		near = self.points[np.abs(self.points[:, 2] - z) < band]
		flat = near[:, :2] - np.array([0.0, self.axis_y])
		support = (flat @ self.directions.T).max(axis=0)
		delta = self.angles[:, None] - self.angles[None, :]
		cosine = np.cos(delta)
		ratio = np.where(cosine > 0.12, support[None, :] / np.maximum(cosine, 0.12), 9.0)
		return ratio.min(axis=1)

	def ring(self, radius, z):
		flat = self.directions * np.asarray(radius)[:, None]
		heights = np.broadcast_to(np.asarray(z, dtype=float), (SEG,))
		return np.stack([flat[:, 0], flat[:, 1] + self.axis_y, heights], axis=1)

	def top(self, flat, fallback):
		"""Altura del cuerpo bajo cada punto: donde apoya la tela."""
		gap = ((self.points[None, :, :2] - flat[:, None, :]) ** 2).sum(axis=2)
		height = np.where(gap < 0.0030, self.points[None, :, 2] - gap * 9.0, -9.0).max(axis=1)
		return np.maximum(height, fallback)

	def shoulders(self, neck, edge_z, offset, collar, scoop=0.045, snug=False, steps=8):
		"""Filas de tela desde el cuello hasta el borde del hombro."""
		edge = self.hull(edge_z) + offset
		rows = []
		for step in range(steps):
			t = step / float(steps)
			radius = neck + (edge - neck) * t
			row = self.ring(radius, 0.0)
			height = self.top(row[:, :2], edge_z) + offset * 0.8
			# Escote: baja delante y se apoya en la base del cuello detrás.
			front = 0.5 + 0.5 * np.cos(self.angles)
			height = np.minimum(height, collar - scoop * front**6 - 0.02 * t)
			raw = height.copy()
			for _ in range(4):
				height = (np.roll(height, 1) + height * 2.0 + np.roll(height, -1)) / 4.0
			if snug:
				height = np.maximum(height, raw)
			row[:, 2] = height
			rows.append(row)
		return rows, edge


def folds(angles, seed, amount):
	"""Pliegues desiguales: anchos y hondos entre lomos más finos."""
	turn = angles + 0.22 * np.sin(angles * 2.0 + seed) + 0.12 * np.sin(angles * 5.0 + seed * 1.7)
	wave = 0.5 + 0.5 * np.sin(turn * 11.0 + seed)
	size = 0.55 + 0.45 * np.sin(angles * 3.0 + seed * 2.1)
	return amount * (2.4 * (wave**1.6 - 0.42) * size + 0.45 * np.sin(turn * 25.0 + seed * 0.7))


def torso_weights(point, short=False):
	"""Pesos del paño. La falda corta (`short`) va pegada al muslo."""
	z = point[2]
	keys = (("pelvis", 0.98), ("spine_01", 1.08), ("spine_02", 1.18), ("spine_03", 1.32))
	if z >= keys[-1][1]:
		return {"spine_03": 1.0}
	for (low, a), (high, b) in zip(keys, keys[1:]):
		# Los vecinos de 2026-12-22 se hicieron sin mirar el final del tramo: sobre
		# 1,08 m el peso se sale de 0 a 1 y la tela hace un escalón en el pecho. Con
		# ropa lisa no se nota; `even_spine` lo corrige sin rehacer a los aprobados.
		if z >= a and (z < b or not EVEN_SPINE["on"]):
			t = (z - a) / (b - a)
			return {low: 1.0 - t, high: t}
	drop = min(1.0, (0.98 - z) / (0.16 if short else 0.42))
	knee = min(1.0, max(0.0, (0.52 - z) / 0.35))
	# Hacia el ruedo, la falda larga sigue a la pierna que tiene debajo: si se
	# queda atrás, la espinilla la atraviesa en cada paso.
	side = min(1.0, max(-1.0, point[0] / (0.09 if short else 0.16 - 0.03 * drop)))
	leg = (0.97 if short else 0.62 + 0.30 * drop) * drop
	knee = 0.0 if short else knee
	left, right = 0.5 + 0.5 * side, 0.5 - 0.5 * side
	return {
		"pelvis": 1.0 - leg,
		"thigh_l": leg * left * (1.0 - 0.55 * knee),
		"thigh_r": leg * right * (1.0 - 0.55 * knee),
		"calf_l": leg * left * 0.55 * knee,
		"calf_r": leg * right * 0.55 * knee,
	}


def shawl_weights(point):
	base = torso_weights(np.array([point[0], point[1], max(point[2], 1.10)]))
	arm = 0.55 * float(smoothstep(0.13, 0.24, abs(point[0])))
	side = "l" if point[0] > 0.0 else "r"
	mixed = {name: value * (1.0 - arm) for name, value in base.items()}
	mixed["upperarm_" + side] = arm
	return mixed


def build_dress(part, drape, caped, spec, seed, collar):
	"""Anacu hasta el tobillo o unku hasta la rodilla, de una pieza."""
	female = spec["gender"] == "Female"
	edge_z = 1.33 if female else 1.36
	rows, radius = caped.shoulders(0.080 if female else 0.092, edge_z, 0.016, collar,
		0.045 if female else 0.085, not female)
	waist = 1.04
	levels = list(np.linspace(edge_z, waist, 9)) + list(np.linspace(waist, spec["hem"], 20))[1:]
	hung = radius
	for z in levels:
		body = drape.hull(z) + 0.018
		if z > waist:
			slack = 0.022 * math.sin(math.pi * (edge_z - z) / (edge_z - waist))
			hung = body + slack if spec["belt"] else np.maximum(body + slack, hung * 0.955)
		else:
			hung = np.maximum(body, hung + 0.0022)
		depth = max(0.0, (waist - z) / (waist - 0.1))
		rows.append(drape.ring(hung + np.maximum(folds(drape.angles, seed, 0.002 + 0.013 * depth), body - hung - 0.006), z))
	sheet = np.array(rows)
	for _ in range(0 if female else 3):
		sheet[1:-1] = (sheet[:-2] + 2.0 * sheet[1:-1] + sheet[2:]) / 4.0
	part.grid(list(sheet), "dress", lambda p: torso_weights(p, not female))


def build_sleeves(part, joints):
	"""Vuelo del unku sobre el hombro y medio brazo."""
	for side in ("l", "r"):
		start, elbow = joints["upperarm_" + side], joints["lowerarm_" + side]
		axis = (elbow - start) / np.linalg.norm(elbow - start)
		across = np.cross(axis, [0.0, 1.0, 0.0])
		across /= np.linalg.norm(across)
		up = np.cross(across, axis)
		rows = []
		for t, r in ((-0.24, 0.006), (-0.22, 0.050), (0.0, 0.076), (0.25, 0.080), (0.45, 0.083), (0.66, 0.090)):
			center = start + (elbow - start) * t
			ring = [
				center + (across * math.cos(a) + up * math.sin(a)) * (r + 0.004 * math.sin(a * 5))
				for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)
			]
			rows.append(ring)
		part.grid(rows, "dress", lambda _p, s=side: {"upperarm_" + s: 0.8, "spine_03": 0.2})


def build_shawl(part, drape, spec, seed, collar):
	"""Lliclla: paño sobre los hombros, prendido en el pecho y abierto delante."""
	rows, radius = drape.shoulders(0.092, 1.33, 0.040, collar + 0.020)
	reach = 1.33 - spec["mantle"]
	levels = np.linspace(1.33, spec["mantle"], 14)
	hulls = [drape.hull(max(z - 0.07 * (1.33 - z) / reach, 0.80)) + 0.056 for z in levels]
	profile = [radius] + [np.maximum(h, radius * 0.96) for h in hulls]
	for _ in range(3):
		inner = [(a + 2.0 * b + c) / 4.0 for a, b, c in zip(profile, profile[1:], profile[2:])]
		profile = [profile[0]] + [np.maximum(i, h - 0.014) for i, h in zip(inner, hulls)] + [profile[-1]]
	for z, hung in zip(levels, profile[1:]):
		depth = (1.33 - z) / reach
		rows.append(drape.ring(hung + folds(drape.angles, seed + 1.7, 0.002 + 0.010 * depth), z))
	# La tela no hace escalón al pasar del hombro al brazo.
	sheet = np.array(rows)
	for _ in range(5):
		sheet[1:-1] = (sheet[:-2] + 2.0 * sheet[1:-1] + sheet[2:]) / 4.0
	rows = list(sheet)
	pinned = 1.27
	cut = []
	for row in rows[1:]:
		row = np.array(row)
		mean = float(row[0, 2])
		# Escote en pico arriba; por debajo del prendedor, el paño se abre.
		if mean >= pinned:
			gap = 0.04 + 0.42 * min(1.0, (mean - pinned) / 0.14)
		else:
			gap = 0.04 + 1.05 * ((pinned - mean) / (reach - 0.06)) ** 0.8
		span = np.linspace(gap, 2.0 * math.pi - gap, SEG)
		closed = np.vstack([row, row[:1]])
		at = np.append(drape.angles, 2.0 * math.pi)
		line = np.stack([np.interp(span, at, closed[:, k]) for k in range(3)], axis=1)
		if mean < pinned:
			# El borde de atrás cuelga más que las puntas de delante.
			line[:, 2] -= 0.07 * np.sin((span - gap) / (2 * math.pi - 2 * gap) * math.pi) * (pinned - mean) / (reach - 0.06)
		cut.append(line)
	part.grid(cut, "shawl", shawl_weights, closed=False)
	return cut


def build_belt(part, drape):
	rows = []
	for z, extra in ((1.075, 0.022), (1.07, 0.036), (1.01, 0.037), (1.005, 0.022)):
		rows.append(drape.ring(drape.hull(z) + extra, z))
	part.grid(rows, "belt", lambda p: {"pelvis": 0.5, "spine_01": 0.5})


def build_blob(part, center, size, weights, uv, segments=12, rings=8):
	start = len(part.points)
	for r in range(rings + 1):
		theta = math.pi * r / rings
		for s in range(segments):
			phi = 2.0 * math.pi * s / segments
			offset = np.array([
				math.sin(theta) * math.cos(phi) * size[0],
				math.sin(theta) * math.sin(phi) * size[1],
				math.cos(theta) * size[2],
			])
			part.add(np.asarray(center) + offset, weights, uv)
	for r in range(rings):
		for s in range(segments):
			a = start + r * segments + s
			b = start + r * segments + (s + 1) % segments
			part.faces += [(a, a + segments, b + segments), (a, b + segments, b)]


def build_braids(part, surface, head, forward):
	"""Dos trenzas sobre la lliclla: por la espalda o, si `forward`, por el pecho."""
	back = np.vstack(surface)
	sense = -1.0 if forward else 1.0
	for side in (-1.0, 1.0):
		steps = 24
		path = []
		for k in range(steps + 1):
			t = k / float(steps)
			z = head[2] + (0.090 if forward else 0.045) - (0.56 if forward else 0.50) * t
			x = side * (0.034 + 0.016 * math.sin(min(1.0, t * 2.0) * math.pi / 2.0))
			start = head[1] + 0.055
			if forward:
				# Nace detrás de la oreja y baja por delante del hombro.
				x = side * (0.050 + 0.042 * math.sin(min(1.0, t * 1.7) * math.pi))
				start = head[1] + 0.030 - 0.10 * float(smoothstep(0.16, 0.34, t))
			near = back[(np.abs(back[:, 2] - z) < 0.035) & (np.abs(back[:, 0] - x) < 0.05)]
			near = near[(near[:, 1] - head[1]) * sense > -0.02]
			reach = float((near[:, 1] * sense).max()) + 0.014 if len(near) else -9.0
			path.append([x, max(start * sense, reach) if t > 0.25 or not forward else start * sense, z])
		path = np.array(path)
		floor = path[:, 1].copy()
		for _ in range(6):
			path[1:-1, 1] = (path[:-2, 1] + 2.0 * path[1:-1, 1] + path[2:, 1]) / 4.0
			path[:, 1] = np.maximum(path[:, 1], floor - 0.004)
		path[:, 1] *= sense
		rows = []
		for k, (x, y, z) in enumerate(path):
			t = k / float(steps)
			radius = (0.020 - 0.007 * t) * (1.0 + 0.20 * abs(math.sin(t * steps * 0.5 * math.pi)))
			radius *= 0.3 if k in (0, steps) else 1.0
			rows.append([
				np.array([x + math.cos(a) * radius, y + math.sin(a) * radius, z])
				for a in np.linspace(0, 2 * math.pi, 8, endpoint=False)
			])

		def weigh(point):
			t = float(smoothstep(head[2] - 0.16, head[2] - 0.02, point[2]))
			return {"Head": t, "spine_03": 1.0 - t}

		part.grid(rows, "hair", weigh)


def build_headband(part, points, z, colour_slot):
	"""Cinta de lana ceñida al pelo."""
	drape = Drape(points, float(points[np.abs(points[:, 2] - z) < 0.02][:, 1].mean()))
	rows = [
		drape.ring(drape.hull(z + dz, 0.012) + extra, z + dz)
		for dz, extra in ((0.011, -0.004), (0.009, 0.002), (0.0, 0.003), (-0.009, 0.002), (-0.011, -0.004))
	]
	start = len(part.uvs)
	part.grid(rows, "belt", lambda _p: {"Head": 1.0})
	part.uvs[start:] = slot_uvs(part.uvs[start:], "belt", colour_slot, 24.0, 1.0)


def build_headcloth(part, points, top, draped):
	"""Paño ceñido a la cabeza; el de ellas, más plano, cae hasta la nuca."""
	low = top - (0.075 if draped else 0.085)
	near = points[np.abs(points[:, 2] - low) < 0.02]
	drape = Drape(points, float(near[:, 1].mean()))
	back = 0.5 - 0.5 * np.cos(drape.angles)
	brim = drape.hull(low, 0.016) + 0.006
	rise = top + 0.007 - low
	power = 2.3 if draped else 2.2
	rows = []
	for t in (0.04, 0.25, 0.45, 0.62, 0.76, 0.87, 0.95, 1.0):
		z = low + rise * (1.0 - t**power) ** (1.0 / power)
		# Lana usada: asienta con bultos, no como un casco.
		dent = 0.0035 * np.sin(drape.angles * 3.0 + z * 90.0) + 0.0025 * np.sin(drape.angles * 7.0 - z * 140.0)
		rows.append(drape.ring(brim * t + dent * t, z + 0.4 * dent))
	fall = 0.14 * back**2 if draped else 0.0
	wave = 0.003 * np.sin(drape.angles * 7.0) if draped else 0.0
	rows.append(drape.ring(brim + 0.005 + wave, low - 0.004 - 0.4 * fall))
	rows.append(drape.ring(brim + 0.004 + wave, low - 0.020 - fall))
	rows.append(drape.ring(brim - 0.006, low - 0.018 - fall))
	start = len(part.uvs)
	part.grid(rows, "belt", lambda _p: {"Head": 1.0})
	part.uvs[start:] = slot_uvs(part.uvs[start:], "belt", 3, 6.0, 2.0)


def strap_rows(drape, side, offset, shifts, ease=3):
	"""Filas de una banda del hombro de un lado, junto al cuello, a la cadera del otro."""
	levels = np.linspace(0.85, 1.46, 14)
	table = np.array([drape.hull(z) for z in levels])
	along = np.array([side * 0.24, 0.0, 0.50])
	along /= np.linalg.norm(along)
	normal = np.array([along[2], 0.0, -along[0]])
	center = np.array([0.0, drape.axis_y, 1.18])
	turns = np.linspace(0.0, 2.0 * math.pi, SEG, endpoint=False)
	reach = np.linspace(0.04, 0.45, 206)
	rows = []
	for shift, extra in shifts:
		ring, radii = [], []
		for turn in turns:
			ray = math.sin(turn) * along - math.cos(turn) * np.array([0.0, 1.0, 0.0])
			line = center + normal * shift + ray * reach[:, None]
			angle = np.arctan2(line[:, 0], -(line[:, 1] - drape.axis_y)) % (2.0 * math.pi)
			column = np.round(angle / (2.0 * math.pi) * SEG).astype(int) % SEG
			row = np.clip((line[:, 2] - 0.85) / (levels[1] - levels[0]), 0, 12.999)
			whole = row.astype(int)
			body = table[whole, column] * (1 - row + whole) + table[whole + 1, column] * (row - whole)
			flat = np.hypot(line[:, 0], line[:, 1] - drape.axis_y)
			out = (flat > body + offset) | (line[:, 2] > drape.top(line[:, :2], 1.30) + offset * 0.7)
			radii.append(reach[int(np.argmax(out))] if out.any() else reach[-1])
			ring.append(ray)
		radii = np.array(radii)
		for _ in range(ease):
			radii = np.maximum(radii, (np.roll(radii, 1) + 2.0 * radii + np.roll(radii, -1)) / 4.0)
		rows.append(center + normal * shift + np.array(ring) * (radii + extra)[:, None])
	return rows


def build_strap(part, drape, side, offset):
	"""Banda de tela estrecha, para la chuspa o el atado."""
	shifts = ((-0.026, -0.008), (-0.022, 0.003), (0.022, 0.003), (0.026, -0.008))
	rows = strap_rows(drape, side, offset, shifts)
	start = len(part.uvs)
	part.grid(rows, "belt", torso_weights)
	part.uvs[start:] = slot_uvs(part.uvs[start:], "belt", 4, 24.0, 1.0)


def build_cross(part, drape, seed):
	"""Manta de lana doblada y cruzada al pecho: deja los brazos libres."""
	part.grid(strap_rows(drape, 1.0, 0.012, pch_chancas.wide_fold(seed), 14), "shawl", torso_weights)


def build_sack(part, at, size, hold, power):
	"""Tela llena: cuadrada, con bultos y pliegues, no un huevo."""
	start = len(part.points)
	build_blob(part, at, size, hold, flat_uv(4), 20, 12)
	for k in range(start, len(part.points)):
		way = (np.array(part.points[k]) - at) / size
		square = (np.abs(way) ** power).sum() ** (1.0 / power)
		lump = 1.0 + 0.05 * math.sin(way[0] * 7.0 + way[2] * 4.0) + 0.04 * math.sin(way[2] * 9.0 - way[1] * 5.0)
		part.points[k] = at + way * np.array(size) * lump / max(square, 0.05)


def build_bag(part, drape):
	"""Chuspa en la cadera izquierda."""
	column = SEG // 4
	at = drape.ring(drape.hull(0.96) + 0.055, 0.93)[column]
	build_sack(part, at, (0.026, 0.070, 0.085), {"pelvis": 0.8, "thigh_l": 0.2}, 4.0)


def build_bundle(part, drape, spec):
	"""Atado de tela a la espalda, sujeto por un paño cruzado."""
	build_strap(part, drape, -1.0, 0.060 if spec["shawl"] else 0.050)
	at = drape.ring(drape.hull(1.24) + 0.100, 1.23)[SEG // 2]
	hold = {"spine_03": 0.7, "spine_02": 0.3}
	build_sack(part, at, (0.175, 0.115, 0.125), hold, 3.2)
	for lean in (-0.035, 0.035):
		build_blob(part, at + [lean, 0.095, 0.045], (0.040, 0.022, 0.016), hold, flat_uv(4), 10, 6)


def build_sandals(part, posed, weights, names):
	for side in ("l", "r"):
		foot = weights[:, names["foot_" + side]] + weights[:, names["ball_" + side]] > 0.5
		points = posed[foot & (posed[:, 2] < 0.05)]
		center = points.mean(axis=0)
		half = (points.max(axis=0) - points.min(axis=0)) / 2.0
		low = float(points[:, 2].min())
		rig = {"foot_" + side: 0.6, "ball_" + side: 0.4}
		rows = []
		for z, grow in ((low + 0.010, 0.90), (low + 0.008, 1.10), (low - 0.010, 1.08), (low - 0.011, 0.2)):
			rows.append([
				np.array([
					center[0] + math.sin(a) * half[0] * grow,
					center[1] - math.cos(a) * half[1] * (grow * 0.98), z,
				])
				for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)
			])
		start = len(part.uvs)
		part.grid(rows, "belt", lambda _p, r=rig: r)
		part.uvs[start:] = [flat_uv(1)] * (len(part.uvs) - start)


def brow_uv(points, uv, brows):
	"""Dónde cae cada ceja en la textura de la cabeza, para pintarla con pelo."""
	spots = []
	for side in (-1.0, 1.0):
		mine = brows[brows[:, 0] * side > 0.0]
		middle = mine.mean(axis=0)
		near = (np.linalg.norm(points[:, [0, 2]] - middle[[0, 2]], axis=1) < 0.045) & (points[:, 1] < -0.03)

		def terms(q, m=middle):
			x, z = (q[:, 0] - m[0]) * 20.0, (q[:, 2] - m[2]) * 20.0
			return np.stack([np.ones_like(x), x, z, x * z, x * x, z * z], axis=1)

		fit, *_ = np.linalg.lstsq(terms(points[near]), uv[near], rcond=None)
		spots.append((terms(mine) @ fit, side))
	return spots


# --- Atlas ----------------------------------------------------------------


def load_pixels(path, width, height, crop=None):
	image = bpy.data.images.load(path)
	w, h = image.size
	data = np.array(image.pixels[:], dtype=np.float32).reshape(h, w, 4)
	if crop:
		u0, u1, v0, v1 = crop
		data = data[int(v0 * h):int(v1 * h), int(u0 * w):int(u1 * w)]
	h, w = data.shape[:2]
	# Reducción por medias: no introduce dientes de sierra.
	ys, xs = (np.arange(height) + 0.5) * h / height, (np.arange(width) + 0.5) * w / width
	reach = max(1, int(round(max(h / height, w / width))))
	total = np.zeros((height, width, 3), dtype=np.float32)
	for oy in range(reach):
		for ox in range(reach):
			iy = np.clip((ys + oy - reach / 2.0).astype(int), 0, h - 1)
			ix = np.clip((xs + ox - reach / 2.0).astype(int), 0, w - 1)
			total += data[iy][:, ix, :3]
	bpy.data.images.remove(image)
	return total / (reach * reach)


def noise(rng, height, width, cell):
	small = rng.random((height // cell + 2, width // cell + 2))
	y, x = np.arange(height) / cell, np.arange(width) / cell
	iy, ix = y.astype(int), x.astype(int)
	fy, fx = (y - iy)[:, None], (x - ix)[None, :]
	a, b = small[iy][:, ix], small[iy][:, ix + 1]
	c, d = small[iy + 1][:, ix], small[iy + 1][:, ix + 1]
	return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def weave(rng, width, height, base, bands, dirt):
	"""Paño tejido: hilo, desgaste y franjas. Cada franja es (v0, v1, color, dibujo)."""
	cloth = np.empty((height, width, 3), dtype=np.float32)
	cloth[:] = WOOL[base]
	v = np.linspace(0.0, 1.0, height)[:, None]
	u = np.linspace(0.0, 1.0, width)[None, :]
	for v0, v1, name, pattern in bands:
		inside = (v >= v0) & (v < v1) & (u >= 0.0)
		if pattern:
			t = (v - v0) / (v1 - v0)
			step = np.abs(((u * pattern) % 1.0) * 2.0 - 1.0)
			inside = inside & (np.abs(t * 2.0 - 1.0) < 1.0 - step)
		cloth[inside] = WOOL[name]
	yy, xx = np.mgrid[0:height, 0:width]
	thread = 0.93 + 0.07 * (((xx // 2 + yy // 2) % 2) * 1.0) + 0.05 * (rng.random((height, width)) - 0.5)
	slub = 0.90 + 0.20 * noise(rng, height, width, 4) * noise(rng, height, width, 45) ** 0.5
	stain = 0.88 + 0.20 * noise(rng, height, width, 80)
	cloth *= (thread * slub * stain)[..., None]
	if dirt:
		mud = np.clip((0.16 - v) / 0.16, 0.0, 1.0) * (0.4 + 0.6 * noise(rng, height, width, 20))
		cloth += (np.array([0.40, 0.31, 0.22]) - cloth) * (mud * 0.65)[..., None]
	return cloth


def cloth_height(rng, width, height, hang):
	"""Relieve del paño: hilo grueso y arrugas que caen; `hang` es cuánto cuelga."""
	yy, xx = np.mgrid[0:height, 0:width]
	thread = 0.35 * (np.sin(xx * math.pi / 2.0) * np.sin(yy * math.pi / 2.0))
	drift = 34.0 * noise(rng, height, width, 90) + 10.0 * noise(rng, height, width, 34)
	crease = np.zeros((height, width))
	for cell, size in ((46, 5.0), (22, 2.0)):
		# Una sola fila de ruido estirada hacia abajo: así caen los pliegues.
		line = noise(rng, 4 * cell, width, cell)[2 * cell]
		at = np.clip(xx + drift - 20.0, 0, width - 1)
		tall = np.interp(at.ravel(), np.arange(width), line).reshape(height, width)
		loose = noise(rng, height, width, cell)
		crease += size * (tall * hang + loose * (1.0 - hang))
	return thread, crease * 2.2


def to_normal(height, strength=1.0):
	"""Mapa de normales de un relieve en píxeles, con +Y hacia arriba."""
	dy, dx = np.gradient(height)
	flat = np.dstack([-dx * strength, -dy * strength, np.ones_like(dx)])
	return flat / np.linalg.norm(flat, axis=2, keepdims=True)


def bend(base, detail):
	mixed = np.dstack([base[..., :2] + detail[..., :2], base[..., 2:3] * detail[..., 2:3]])
	return mixed / np.maximum(np.linalg.norm(mixed, axis=2, keepdims=True), 1e-6)


def put(atlas, cell, pixels):
	x, y, w, h = (value * FINE for value in CELLS[cell])
	atlas[y:y + h, x:x + w, :3] = pixels


def age_marks(h, w, female):
	"""Surcos de la edad, de 0 a 1: nariz a boca, ojeras, patas de gallo y frente."""
	yy, xx = np.mgrid[0:h, 0:w]
	center = 0.1838 if female else 0.1867
	low = 0.0 if female else 0.019
	# (desplazamiento u, v) de cada trazo; se refleja a ambos lados.
	strokes = [
		([(0.017, 0.809 - low), (0.025, 0.800 - low), (0.031, 0.784 - low)], 1.0, 3.2),
		([(0.034, 0.814), (0.049, 0.810), (0.061, 0.815)], 0.6, 3.6),
		([(0.068, 0.828), (0.077, 0.833)], 0.5, 1.8), ([(0.068, 0.823), (0.079, 0.823)], 0.5, 1.8),
		([(0.068, 0.818), (0.077, 0.814)], 0.4, 1.8),
		([(0.000, 0.868), (0.020, 0.871), (0.040, 0.868)], 0.6, 2.6),
		([(0.000, 0.881), (0.020, 0.884), (0.042, 0.881)], 0.5, 2.6),
		([(0.006, 0.838), (0.007, 0.850)], 0.5, 2.0),
	]
	marks = np.zeros((h, w))
	for line, strength, size in strokes:
		for side in (-1.0, 1.0):
			for (u0, v0), (u1, v1) in zip(line, line[1:]):
				for t in np.linspace(0.0, 1.0, 40):
					u = (center + side * (u0 + (u1 - u0) * t) - HEAD_UV[0]) / (HEAD_UV[1] - HEAD_UV[0]) * w
					v = (v0 + (v1 - v0) * t - HEAD_UV[2]) / (HEAD_UV[3] - HEAD_UV[2]) * h
					wide = size * h / 720.0
					x0, x1 = max(0, int(u - 5 * wide)), min(w, int(u + 5 * wide) + 1)
					y0, y1 = max(0, int(v - 5 * wide)), min(h, int(v + 5 * wide) + 1)
					gap = (xx[y0:y1, x0:x1] - u) ** 2 + (yy[y0:y1, x0:x1] - v) ** 2
					spot = strength * np.exp(-gap / (2.0 * wide**2))
					marks[y0:y1, x0:x1] = np.maximum(marks[y0:y1, x0:x1], spot)
	return marks


def island(uv, faces, w, h, crop):
	"""Qué píxeles de la celda usa de verdad la piel."""
	u0, u1, v0, v1 = crop
	at = (np.asarray(uv) - [u0, v0]) / [u1 - u0, v1 - v0] * [w, h]
	used = np.zeros((h, w), dtype=bool)
	for a, b, c in at[faces]:
		low = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int), 0)
		high = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1, [w, h])
		if (high <= low).any():
			continue
		area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
		if abs(area) < 1e-9:
			continue
		y, x = np.mgrid[low[1]:high[1], low[0]:high[0]] + 0.5
		s = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
		t = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
		used[low[1]:high[1], low[0]:high[0]] |= (s >= 0.0) & (t >= 0.0) & (s + t <= 1.0)
	return used


def spill(pixels, used, steps=20):
	"""Extiende la piel fuera de su borde: de lejos se mezclaba con lo de al lado."""
	pixels, used = pixels.copy(), used.copy()
	inner = used.copy()
	for axis in (0, 1):
		for way in (-1, 1):
			inner &= np.roll(used, way, axis)
	used = inner
	for _ in range(steps):
		total, count = np.zeros_like(pixels), np.zeros(used.shape)
		for axis in (0, 1):
			for way in (-1, 1):
				near = np.roll(used, way, axis)
				total += np.roll(pixels, way, axis) * near[..., None]
				count += near
		fresh = ~used & (count > 0)
		pixels[fresh] = total[fresh] / count[fresh][:, None]
		used |= fresh
	return pixels


def paint_brows(head, relief, rng, spots, colour, thick, calm):
	"""Cejas de pelo a pelo; `calm` baja el arranque, que si sube da cara de pena."""
	h, w = head.shape[:2]
	for uv, side in spots:
		at = np.stack([
			(uv[:, 0] - HEAD_UV[0]) / (HEAD_UV[1] - HEAD_UV[0]) * w,
			(uv[:, 1] - HEAD_UV[2]) / (HEAD_UV[3] - HEAD_UV[2]) * h,
		], axis=1)
		inner = at[:, 0].min() if side > 0 else at[:, 0].max()
		span = np.ptp(at[:, 0])
		curve = np.polyfit(at[:, 0] - inner, at[:, 1], 2)
		for _ in range(int(640 * thick)):
			t = rng.random() * 0.88
			if rng.random() > 1.0 - 0.80 * max(0.0, t - 0.45) - 0.5 * max(0.0, 0.12 - t) / 0.12:
				continue
			x = inner + side * span * t
			y = np.polyval(curve, x - inner) + rng.normal(0.0, 0.30) * 13.0 * (1.0 - 0.65 * t) - 3.0 - calm * (1.0 - t) ** 2
			angle = math.radians(68.0 - 62.0 * t + rng.normal(0.0, 9.0))
			for k in np.linspace(0.0, 1.0, 12):
				px, py = x + side * math.cos(angle) * k * 10.0, y + math.sin(angle) * k * 10.0
				i, j = int(py), int(px)
				if 0 <= i < h - 1 and 0 <= j < w - 1:
					cover = 0.42 * (1.0 - 0.6 * k)
					head[i, j] += (colour - head[i, j]) * cover
					head[i, j + 1] += (colour - head[i, j + 1]) * cover * 0.5
					relief[i, j] += 0.25


def paint_eyes(size):
	"""Blanco del ojo apagado y con sombra del párpado; el brillo lo pone la luz."""
	eye = load_pixels(os.path.join(UBC, "base", "T_Eye_Brown.png"), size, size)
	yy, xx = np.mgrid[0:size, 0:size] / float(size)
	reach = np.hypot(xx - 0.5, yy - 0.5)
	iris = smoothstep(0.112, 0.100, reach)[..., None]
	white = np.array([0.55, 0.49, 0.44]) * (1.0 - 0.35 * smoothstep(0.10, 0.30, reach))[..., None]
	streak = 0.5 + 0.5 * np.sin(np.arctan2(yy - 0.5, xx - 0.5) * 31.0)
	brown = np.array([0.150, 0.078, 0.040]) * (0.65 + 0.55 * streak * smoothstep(0.03, 0.08, reach))[..., None]
	brown = brown * (1.0 - 0.75 * smoothstep(0.085, 0.108, reach))[..., None]
	brown = brown * smoothstep(0.036, 0.046, reach)[..., None] + 0.012
	painted = white * (1.0 - iris) + brown * iris
	outside = smoothstep(0.30, 0.42, reach)[..., None]
	painted = painted * (1.0 - outside) + eye * 0.7 * outside
	return painted * (1.0 - 0.35 * smoothstep(0.52, 0.66, yy))[..., None]


def paint_skin(rng, pixels, tone):
	"""Piel curtida por el sol: menos naranja, con manchas y poros."""
	h, w = pixels.shape[:2]
	colour = pixels * tone
	grey = colour.mean(axis=2, keepdims=True)
	colour = (grey + (colour - grey) * 0.95) * 1.08
	patches = noise(rng, h, w, 60) - 0.5 + 0.6 * (noise(rng, h, w, 18) - 0.5)
	colour = colour * (1.0 + patches[..., None] * np.array([0.10, 0.16, 0.18]))
	freckles = smoothstep(0.80, 0.95, noise(rng, h, w, 7))
	colour = colour * (1.0 - 0.10 * freckles)[..., None]
	pores = rng.random((h, w)) * 0.5 + noise(rng, h, w, 3) * 0.9
	return colour * (0.97 + 0.04 * pores)[..., None], pores


def save_image(name, pixels, path, colour, size=ATLAS * FINE):
	image = bpy.data.images.new(name, size, size, alpha=False)
	if not colour:
		image.colorspace_settings.name = "Non-Color"
	image.pixels.foreach_set(np.clip(pixels, 0.0, 1.0).astype(np.float32).ravel())
	image.filepath_raw = path
	image.file_format = "WEBP"
	image.save(quality=90)
	return image


def paint_atlas(spec, path, seed, spots, skin_map, with_relief=True):
	"""Color en `path` y relieve en `<nombre>_normal.webp`."""
	rng = np.random.default_rng(seed)
	female = spec["gender"] == "Female"
	skin_file = "T_Superhero_Female_Dark_BaseColor.png" if female else "T_Superhero_Male_Dark.png"
	skin_path = os.path.join(UBC, "faces", "source", skin_file)
	bumps = os.path.join(UBC, "base", "T_Superhero_%s_Normal.png" % spec["gender"])
	size = ATLAS * FINE
	atlas = np.ones((size, size, 4), dtype=np.float32)
	normal = np.zeros((size, size, 4), dtype=np.float32)
	normal[..., 2:] = 1.0
	tone = np.array(spec["skin"], dtype=np.float32)
	strands_colour = np.array([0.060, 0.045, 0.037])
	strands_colour = strands_colour + (np.array([0.40, 0.38, 0.35]) - strands_colour) * spec["grey"] * 0.8

	def area(cell):
		return CELLS[cell][3] * FINE, CELLS[cell][2] * FINE

	h, w = area("body")
	used = island(*skin_map, w, h, (0.0, 1.0, 0.0, 1.0))
	colour, pores = paint_skin(rng, spill(load_pixels(skin_path, w, h), used), tone)
	put(atlas, "body", colour)
	put(normal, "body", bend(spill(load_pixels(bumps, w, h), used) * 2.0 - 1.0, to_normal(pores, 0.18)))

	h, w = area("head")
	used = island(*skin_map, w, h, HEAD_UV)
	colour, pores = paint_skin(rng, spill(load_pixels(skin_path, w, h, HEAD_UV), used), tone)
	marks = age_marks(h, w, female) * min(1.3, spec["age"])
	# El surco se ve por su sombra: en el color solo queda un tono más cálido.
	colour = colour * (1.0 - marks[..., None] * np.array([0.10, 0.17, 0.19]))
	relief = pores * 0.22 - marks * 2.4
	paint_brows(colour, relief, rng, spots, strands_colour, spec["brow"], 17.0 if female else 3.0)
	put(atlas, "head", colour)
	put(normal, "head", bend(spill(load_pixels(bumps, w, h, HEAD_UV), used) * 2.0 - 1.0, to_normal(relief, 0.8)))

	h, w = area("hair")
	hair = load_pixels(os.path.join(UBC, "hair", "T_Hair_2_BaseColor.png"), w, h)
	light = hair.mean(axis=2, keepdims=True)
	light = light / max(0.01, float(light.mean()))
	strands = np.clip(light, 0.35, 1.7) ** 1.3 * np.array([0.075, 0.056, 0.046])
	if spec["grey"]:
		streak = (0.35 + 0.65 * noise(rng, h, w, 3))[..., None] * spec["grey"]
		strands = strands + (np.array([0.42, 0.40, 0.37]) * np.clip(light, 0.6, 1.3) - strands) * streak
	put(atlas, "hair", strands)
	put(normal, "hair", load_pixels(os.path.join(UBC, "base", "T_Hair_2_Normal.png"), w, h) * 2.0 - 1.0)

	h, w = area("eyes")
	put(atlas, "eyes", paint_eyes(h))

	h, w = area("flat")
	flat = np.ones((h, w, 3), dtype=np.float32)
	extra = spec["bundle"] or spec["bag"] or "brown"
	slots = (COPPER, LEATHER, WOOL[spec["band"] or "red"], WOOL[spec["cloth"] or "brown"], WOOL[extra])
	for slot, colour in enumerate(slots):
		flat[:, int(slot * w / 5.0):int((slot + 1) * w / 5.0) + 1] = colour
	yy, xx = np.mgrid[0:h, 0:w]
	knit = np.sin(xx * math.pi / 3.0) * np.sin(yy * math.pi / 3.0)
	flat *= (0.82 + 0.10 * knit + 0.30 * noise(rng, h, w, 6) * noise(rng, h, w, 40))[..., None]
	put(atlas, "flat", flat)
	lumps = knit * 0.9 + 3.0 * noise(rng, h, w, 22)
	put(normal, "flat", to_normal(lumps, 0.5))

	first, second = spec["dress_bands"]
	bands = [
		(0.045, 0.062, first, 0), (0.070, 0.105, first, 0), (0.074, 0.101, second, 30),
		(0.113, 0.130, first, 0),
	]
	paint_cloth(atlas, normal, rng, "dress", spec["dress"], bands, True, 0.85)
	if spec["shawl"] or spec["cross"]:
		first, second = spec["shawl_bands"]
		bands = [(0.02, 0.05, second, 0), (0.09, 0.20, first, 0), (0.10, 0.19, spec["shawl"] or spec["cross"], 26),
			(0.24, 0.26, second, 0), (0.60, 0.62, second, 0), (0.64, 0.70, first, 0), (0.72, 0.74, second, 0)]
		paint_cloth(atlas, normal, rng, "shawl", spec["shawl"] or spec["cross"], bands, False, 0.6)
	if spec["belt"]:
		first, second = spec["belt"]
		bands = [(0.0, 0.14, second, 0), (0.24, 0.76, second, 22), (0.86, 1.0, second, 0)]
		paint_cloth(atlas, normal, rng, "belt", first, bands, False, 0.0)
	normal[..., :3] = normal[..., :3] * 0.5 + 0.5
	if with_relief:
		save_image("normal", normal, path.replace(".webp", "_normal.webp"), False)
	return save_image("atlas", atlas, path, True)


def paint_roughness(path):
	"""Rugosidad por zonas: el reparto del atlas es el mismo para todos."""
	size = 256
	zones = np.full((size, size, 4), 0.9, dtype=np.float32)
	for cell, value in (("body", 0.62), ("head", 0.57), ("hair", 0.70), ("eyes", 0.10)):
		x, y, w, h = (value * size // ATLAS for value in CELLS[cell])
		zones[y:y + h, x:x + w] = value
	zones[..., 3] = 1.0
	save_image("roughness", zones, path, False, size)


def paint_cloth(atlas, normal, rng, cell, base, bands, dirt, hang):
	x, y, w, h = (value * FINE for value in CELLS[cell])
	cloth = weave(rng, w, h, base, bands, dirt)
	thread, crease = cloth_height(rng, w, h, hang)
	if cell == "belt":
		crease = crease * 0.15
	# El fondo del pliegue recibe menos luz.
	deep = (crease - crease.min()) / max(np.ptp(crease), 1e-6)
	put(atlas, cell, cloth * (0.74 + 0.34 * deep)[..., None])
	put(normal, cell, bend(to_normal(crease, 0.75), to_normal(thread, 0.55)))


# --- Montaje --------------------------------------------------------------


def face_piece(points, faces):
	"""La pieza de textura de la cara: lo unido a la punta de la nariz."""
	high = np.where(points[:, 2] > 1.55, points[:, 1], 9.0)
	piece = np.zeros(len(points), dtype=bool)
	piece[int(high.argmin())] = True
	while True:
		touched = faces[piece[faces].any(axis=1)]
		before = int(piece.sum())
		piece[touched] = True
		if int(piece.sum()) == before:
			return piece


def body_uv(uv, in_face):
	"""La cara usa su recorte a más resolución; el resto, el cuerpo.

	Se reparte por piezas enteras: con un rectángulo, unos triángulos cruzaban la
	textura y dejaban una raya oscura en la mejilla.
	"""
	u0, u1, v0, v1 = HEAD_UV
	return [
		cell_uv("head", (u - u0) / (u1 - u0), (v - v0) / (v1 - v0)) if mine else cell_uv("body", u, v)
		for (u, v), mine in zip(uv, in_face)
	]


def thin_legs(points, amount, weights, names, bones):
	"""Bajo la falda la pierna es más fina: así no atraviesa la tela al andar."""
	target = np.zeros_like(points)
	total = np.zeros(len(points))
	for side in ("l", "r"):
		for bone, following in (("thigh_" + side, "calf_" + side), ("calf_" + side, "foot_" + side)):
			start, end = bones[bone][0], bones[following][0]
			axis = end - start
			t = np.clip(((points - start) @ axis) / (axis @ axis), 0.0, 1.0)
			share = weights[:, names[bone]]
			target += (start + t[:, None] * axis) * share[:, None]
			total += share
	legs = total > 0.05
	middle = target[legs] / total[legs, None]
	points[legs] += (middle - points[legs]) * (amount * np.minimum(total, 1.0))[legs, None]


def scale_bones(armature, width):
	bpy.context.view_layer.objects.active = armature
	bpy.ops.object.mode_set(mode="EDIT")
	for bone in armature.data.edit_bones:
		roll = bone.matrix.copy()
		# Solo se acercan los hombros y las caderas: el eje de cada hueso no
		# gira, o los clips dejarían de servir.
		shift = Vector((bone.head.x * (width - 1.0), 0.0, 0.0))
		bone.use_connect = False
		bone.head += shift
		bone.tail += shift
		bone.matrix = Matrix.Translation(shift) @ roll
	bpy.ops.object.mode_set(mode="OBJECT")


def build(name, out_dir, preview):
	spec = SPECS[name]
	EVEN_SPINE["on"] = spec["even_spine"]
	seed = sum(map(ord, name))
	bpy.ops.wm.read_factory_settings(use_empty=True)
	objects = import_gltf(os.path.join(UBC, "base", "Superhero_%s_FullBody.gltf" % spec["gender"]))
	armature = next(o for o in objects if o.type == "ARMATURE")
	names = {b.name: i for i, b in enumerate(armature.data.bones)}
	meshes = {o.name.split(".")[0].lower(): mesh_arrays(o, names) for o in objects if o.type == "MESH"}
	hair_objects = import_gltf(os.path.join(UBC, "hair", spec["hair"] + ".gltf"))
	hair = mesh_arrays(next(o for o in hair_objects if o.type == "MESH"), {"Head": 0})
	for obj in list(bpy.data.objects):
		if obj is not armature:
			bpy.data.objects.remove(obj)

	female = spec["gender"] == "Female"
	points, weights, uv, faces = next(v for k, v in meshes.items() if k.startswith("superhero"))
	brows, eyes = meshes["eyebrows"], meshes["eyes"]
	soften_face(points, spec["gender"], spec["age"])
	soften_face(brows[0], spec["gender"], spec["age"], True, spec["brow"], spec["frown"])
	skin_map = (uv, faces)
	in_face = face_piece(points, faces)
	brow_spots = brow_uv(points, uv, brows[0])
	narrow_eyes(points, spec["gender"])
	narrow_eyes(eyes[0], spec["gender"])
	bones = {b.name: (np.array(b.head_local), np.array(b.tail_local)) for b in armature.data.bones}
	slim(points, weights, names, bones, 0.90 if female else 0.74)
	joint = np.array(armature.data.bones["Head"].head_local)
	shape_head(points, weights[:, names["Head"]], spec, joint)
	grow_head(eyes[0], np.ones(len(eyes[0])), spec, joint)
	# Estrecha hombros y caderas trasladando cada vértice con sus huesos.
	heads = np.array([b.head_local.x for b in armature.data.bones])
	points[:, 0] += (weights @ heads) * (spec["width"] - 1.0)
	scale_bones(armature, spec["width"])

	pose = idle_pose(armature)
	skin = np.stack([pose[n] for n in names])

	def posed(rest, w):
		matrices = np.einsum("vb,bij->vij", w, skin)
		return np.einsum("vij,vj->vi", matrices, np.c_[rest, np.ones(len(rest))])[:, :3]

	body = posed(points, weights)
	joints = {n: (pose[n] @ np.append(armature.data.bones[n].head_local, 1.0))[:3] for n in names}
	arm_share = sum(weights[:, i] for n, i in names.items() if n.startswith(ARM))
	upper_share = weights[:, names["upperarm_l"]] + weights[:, names["upperarm_r"]]
	head_share = weights[:, names["Head"]]
	trunk = body[(arm_share < 0.45) & (head_share < 0.3)]
	draped = body[((arm_share < 0.45) | (upper_share > 0.4)) & (head_share < 0.3)]
	axis_y = float(joints["spine_02"][1])

	cloth = Part()
	collar = float(joints["neck_01"][2]) + (0.004 if female else 0.050)
	# El unku cubre el arranque del brazo; el anacu queda bajo la lliclla.
	reach = float(joints["upperarm_l"][0]) + 0.045
	caped = trunk if female else draped[np.abs(draped[:, 0]) < reach]
	build_dress(cloth, Drape(trunk, axis_y), Drape(caped, axis_y), spec, seed, collar)
	if spec["belt"]:
		build_belt(cloth, Drape(trunk, axis_y))
	worn = np.array(cloth.points)
	if spec["shawl"]:
		surface = build_shawl(cloth, Drape(draped, axis_y), spec, seed, collar)
		front = max((row for row in surface), key=lambda r: -abs(r[0][2] - 1.27))
		pin = (front[0] + front[-1]) / 2.0 + np.array([0.0, -0.012, 0.0])
		build_blob(cloth, pin, (0.024, 0.006, 0.024), {"spine_03": 1.0}, flat_uv(0))
		build_blob(cloth, pin + [0.0, 0.0, -0.045], (0.0035, 0.0035, 0.05), {"spine_03": 1.0}, flat_uv(0))
	else:
		build_sleeves(cloth, joints)
	build_sandals(cloth, body, weights, names)

	# Cuerpo visible: cabeza, brazos y pies. Lo tapado no se dibuja.
	# La pierna sube más que el borde: al agacharse se ve por debajo.
	ankle = spec["hem"] + (0.42 if female else 0.24)
	shown = (head_share > 0.02) | (weights[:, names["neck_01"]] > 0.05) | (body[:, 2] < ankle)
	fore = sum(weights[:, i] for n, i in names.items() if n.startswith(ARM[1:]))
	shown |= fore > 0.02
	shown |= (upper_share > 0.5) & (body[:, 2] < (1.30 if spec["shawl"] else 1.36))
	shown |= (body[:, 2] > 1.38) & (np.abs(body[:, 0]) < (0.11 if female else 0.070))
	faces = faces[shown[faces].all(axis=1)]
	thin = smoothstep(spec["hem"] + 0.02, spec["hem"] + 0.12, body[:, 2])
	thin_legs(points, thin * (0.62 if female else 0.45), weights, names, bones)

	hair_points = hair[0].copy()
	if not female:
		# El peinado viene a la medida de la cabeza femenina.
		hair_points = (hair_points - [0.0, 0.0, 1.70]) * [1.04, 1.02, 1.02] + [0.0, 0.004, 1.746]
	grow_head(hair_points, np.ones(len(hair_points)), spec, joint)
	head_only = np.zeros((1, len(names)))
	head_only[0, names["Head"]] = 1.0
	rigid = lambda pts: np.repeat(head_only, len(pts), axis=0)  # noqa: E731
	if spec["braids"] or spec["plaits"]:
		# Pelo recogido hacia atrás: las trenzas salen de la nuca.
		low = np.clip((1.640 - hair_points[:, 2]) / 0.10, 0.0, 1.0)
		hair_points[:, 0] *= 1.0 - 0.42 * low
		hair_points[:, 1] += (0.085 - hair_points[:, 1]) * 0.80 * low
		hair_points[:, 2] += 0.055 * low
	if spec["band"] or spec["cloth"]:
		# La cinta y el paño aprietan el pelo.
		height = hair_points[:, 2].max() - hair_points[:, 2]
		press = np.exp(-(((height - 0.095 * spec["head"]) / 0.030) ** 2))
		if spec["cloth"]:
			press = np.maximum(press, smoothstep(0.13, 0.08, height))
		middle = hair_points[height < 0.12].mean(axis=0)
		hair_points[:, :2] += (middle[:2] - hair_points[:, :2]) * (0.09 * press)[:, None]
	hair_posed = posed(hair_points, rigid(hair_points))
	if spec["braids"]:
		build_braids(cloth, surface, joints["Head"], spec["braids"] == "front")
	crown = np.vstack([hair_posed, body[head_share > 0.9]])
	top = float(crown[:, 2].max())
	if spec["cloth"]:
		build_headcloth(cloth, crown, top, female)
	if spec["band"] and not spec["plaits"]:
		build_headband(cloth, crown, top - 0.095 * spec["head"], 2)
	if spec["bag"]:
		build_strap(cloth, Drape(trunk, axis_y), 1.0, 0.052)
		build_bag(cloth, Drape(trunk, axis_y))
	if spec["cross"]:
		build_cross(cloth, Drape(np.vstack([trunk, worn]), axis_y), seed)
	if spec["plaits"]:
		skull = Drape(crown, float(crown[np.abs(crown[:, 2] - top + 0.10) < 0.02][:, 1].mean()))
		resting = np.vstack([body[head_share < 0.3], np.array(cloth.points)])
		rng = np.random.default_rng(seed)
		loose = len(cloth.points)
		pch_chancas.build_plaits(cloth, skull, top, resting, joints["Head"], spec["plaits"], rng)
		# La cinta va por encima de las trenzas.
		crown = np.vstack([crown, np.array(cloth.points[loose:])])
		# La barba: lo más bajo de la cara, sin contar la garganta.
		face = body[(head_share > 0.6) & (body[:, 1] < body[head_share > 0.9][:, 1].min() + 0.045)]
		jaw = Drape(np.vstack([hair_posed, body[head_share > 0.5]]), skull.axis_y)
		pch_chancas.build_cords(
			cloth, jaw, top, float(face[:, 2].min()), lambda uvs: slot_uvs(uvs, "belt", 2, 12.0, 1.0)
		)
	if spec["plaits"] and spec["band"]:
		build_headband(cloth, crown, top - 0.095 * spec["head"], 2)
	if spec["bundle"]:
		build_bundle(cloth, Drape(draped if spec["shawl"] else trunk, axis_y), spec)

	# Todo junto, en la postura de reposo.
	cloth_weights = np.zeros((len(cloth.points), len(names)))
	for i, item in enumerate(cloth.weights):
		for bone, value in item.items():
			cloth_weights[i, names[bone]] = value
	matrices = np.einsum("vb,bij->vij", cloth_weights, skin)
	cloth_points = np.array(cloth.points)
	rest = np.einsum("vij,vj->vi", np.linalg.inv(matrices), np.c_[cloth_points, np.ones(len(cloth_points))])
	groups = [
		(points, weights, body_uv(uv, in_face), faces),
		(eyes[0], eyes[1], [cell_uv("eyes", *p) for p in eyes[2]], eyes[3]),
		(hair_points, rigid(hair_points), [cell_uv("hair", *p) for p in hair[2]], hair[3]),
		(rest[:, :3], cloth_weights, cloth.uvs, np.array(cloth.faces)),
	]
	mesh_object = assemble(name, armature, names, groups)
	shade(mesh_object, skin, names)
	atlas = paint_atlas(spec, os.path.join(out_dir, "pch_" + name + ".webp"), seed, brow_spots, skin_map)
	if preview:
		render(mesh_object, atlas, preview, float(joints["Head"][2]))
	for bone in armature.pose.bones:
		bone.matrix_basis = Matrix.Identity(4)
	armature.rotation_mode = "XYZ"
	armature.rotation_euler[2] = math.pi
	armature["pch_note"] = "PCH-018, reconstruccion"
	bpy.ops.export_scene.gltf(
		filepath=os.path.join(out_dir, "pch_" + name + ".glb"), export_format="GLB",
		export_animations=False, export_skins=True, export_image_format="NONE",
		export_extras=True, export_vertex_color="ACTIVE", export_rest_position_armature=True,
	)
	print("VECINO_OK", name, len(mesh_object.data.vertices), len(mesh_object.data.polygons))


def assemble(name, armature, names, groups):
	vertices, all_weights, uvs, triangles = [], [], [], []
	for points, weights, uv, faces in groups:
		used = np.unique(faces)
		remap = np.full(len(points), -1)
		remap[used] = np.arange(len(used)) + sum(len(v) for v in vertices)
		vertices.append(points[used])
		all_weights.append(weights[used])
		uvs.append(np.array(uv)[used])
		triangles.append(remap[faces])
	points, weights = np.vstack(vertices), np.vstack(all_weights)
	uv, faces = np.vstack(uvs), np.vstack(triangles)
	mesh = bpy.data.meshes.new("Vecino")
	mesh.from_pydata(points.tolist(), [], faces.tolist())
	layer = mesh.uv_layers.new(name="UVMap")
	index = np.array([loop.vertex_index for loop in mesh.loops])
	layer.data.foreach_set("uv", uv[index].ravel())
	mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
	# Normales por posición: las costuras de UV no se marcan.
	corner = points[faces]
	normal = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
	_, weld = np.unique(np.round(points, 5), axis=0, return_inverse=True)
	weld = weld.ravel()
	total = np.zeros((weld.max() + 1, 3))
	for k in range(3):
		np.add.at(total, weld[faces[:, k]], normal)
	total /= np.maximum(np.linalg.norm(total, axis=1, keepdims=True), 1e-12)
	mesh.normals_split_custom_set_from_vertices(total[weld].tolist())
	obj = bpy.data.objects.new("Vecino", mesh)
	bpy.context.scene.collection.objects.link(obj)
	obj.parent = armature
	obj.modifiers.new("Armature", "ARMATURE").object = armature
	for bone, column in names.items():
		rows = np.nonzero(weights[:, column] > 0.004)[0]
		if len(rows):
			group = obj.vertex_groups.new(name=bone)
			for row in rows:
				group.add([int(row)], float(weights[row, column]), "REPLACE")
	material = bpy.data.materials.new("pch_vecino_" + name)
	mesh.materials.append(material)
	return obj


def shade(obj, skin, names, rays=40, reach=0.22):
	"""Sombra de contacto por vértice, en la postura de espera."""
	mesh = obj.data
	weights = np.zeros((len(mesh.vertices), len(names)))
	groups = {g.index: names[g.name] for g in obj.vertex_groups}
	for vertex in mesh.vertices:
		for g in vertex.groups:
			weights[vertex.index, groups[g.group]] = g.weight
	weights /= np.maximum(weights.sum(axis=1, keepdims=True), 1e-9)
	matrices = np.einsum("vb,bij->vij", weights, skin)
	points = np.array([v.co[:] for v in mesh.vertices])
	points = np.einsum("vij,vj->vi", matrices, np.c_[points, np.ones(len(points))])[:, :3]
	faces = np.array([p.vertices[:] for p in mesh.polygons])
	corner = points[faces]
	flat = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
	_, weld = np.unique(np.round(points, 5), axis=0, return_inverse=True)
	weld = weld.ravel()
	total = np.zeros((weld.max() + 1, 3))
	for k in range(3):
		np.add.at(total, weld[faces[:, k]], flat)
	normals = total / np.maximum(np.linalg.norm(total, axis=1, keepdims=True), 1e-12)
	first = np.full(len(total), -1)
	first[weld[::-1]] = np.arange(len(points))[::-1]
	tree = BVHTree.FromPolygons([Vector(p) for p in points], faces.tolist())
	k = np.arange(rays) + 0.5
	up, around = 1.0 - k / rays, k * 2.399963
	ball = np.stack([np.cos(around) * np.sqrt(1 - up**2), np.sin(around) * np.sqrt(1 - up**2), up], axis=1)
	light = np.ones(len(total))
	for i, normal in enumerate(normals):
		way = ball * np.where(ball @ normal < 0.0, -1.0, 1.0)[:, None]
		start = Vector(points[first[i]] + normal * 0.004)
		dark = 0.0
		for ray, share in zip(way, way @ normal):
			hit = tree.ray_cast(start, Vector(ray), reach)[3]
			if hit is not None:
				dark += share * (1.0 - hit / reach)
		light[i] = 1.0 - dark / max(1e-6, float((way @ normal).sum()))
	value = np.clip(0.30 + 0.70 * light[weld] ** 1.1, 0.0, 1.0)
	# En la cara la sombra es más leve: si no, los ojos se hunden.
	x, y, w, h = CELLS["head"]
	uv = np.zeros((len(points), 2))
	for loop in mesh.loops:
		uv[loop.vertex_index] = mesh.uv_layers[0].data[loop.index].uv[:]
	uv *= ATLAS
	face = (uv[:, 0] < x + w) & (uv[:, 1] > y)
	x, y, w, h = CELLS["eyes"]
	eye = (uv[:, 0] > x) & (uv[:, 0] < x + w) & (uv[:, 1] > y) & (uv[:, 1] < y + h)
	value[face] = 0.45 + 0.55 * value[face]
	value[eye] = 0.75 + 0.25 * value[eye]
	layer = mesh.color_attributes.new(name="Sombra", type="BYTE_COLOR", domain="POINT")
	colours = np.ones((len(value), 4), dtype=np.float32)
	colours[:, :3] = value[:, None]
	layer.data.foreach_set("color", colours.ravel())
	mesh.color_attributes.active_color = layer


def render(obj, atlas, path, head_z):
	"""Vista previa: frente, tres cuartos, espalda y retrato."""
	material = obj.data.materials[0]
	material.use_nodes = True
	shader = material.node_tree.nodes["Principled BSDF"]
	shader.inputs["Roughness"].default_value = 0.85
	node = material.node_tree.nodes.new("ShaderNodeTexImage")
	node.image = atlas
	material.node_tree.links.new(node.outputs["Color"], shader.inputs["Base Color"])
	scene = bpy.context.scene
	scene.render.engine = "CYCLES"
	scene.cycles.samples = 20
	scene.cycles.use_denoising = False
	scene.view_settings.view_transform = "Standard"
	world = bpy.data.worlds.new("w")
	scene.world = world
	world.use_nodes = True
	world.node_tree.nodes["Background"].inputs[0].default_value = (0.45, 0.55, 0.68, 1.0)
	world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
	sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
	sun.data.energy = 3.0
	sun.rotation_euler = (0.8, 0.25, 0.5)
	camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
	for item in (sun, camera):
		scene.collection.objects.link(item)
	scene.camera = camera
	base = path[:-4]
	views = (("a", 0, 5.4, 0.9, 70), ("b", 40, 5.4, 0.9, 70), ("c", 180, 5.4, 0.9, 70), ("d", 18, 1.7, head_z + 0.05, 85))
	for tag, angle, distance, z, lens in views:
		a = math.radians(angle)
		camera.location = (math.sin(a) * distance, -math.cos(a) * distance, z)
		camera.rotation_euler = (math.pi / 2, 0.0, a)
		camera.data.lens = lens
		scene.render.resolution_x, scene.render.resolution_y = 420, 800
		scene.render.filepath = "%s_%s.png" % (base, tag)
		bpy.ops.render.render(write_still=True)
	for item in (sun, camera):
		bpy.data.objects.remove(item)


def paint_variant(name, out_dir):
	"""Atlas nuevo para una malla que ya existe; el relieve es el de esa malla."""
	base, changes = VARIANTS[name]
	bpy.ops.wm.read_factory_settings(use_empty=True)
	spec = dict(SPECS[base], **changes)
	objects = import_gltf(os.path.join(UBC, "base", "Superhero_%s_FullBody.gltf" % spec["gender"]))
	armature = next(o for o in objects if o.type == "ARMATURE")
	names = {b.name: i for i, b in enumerate(armature.data.bones)}
	meshes = {o.name.split(".")[0].lower(): mesh_arrays(o, names) for o in objects if o.type == "MESH"}
	points, _, uv, faces = next(v for k, v in meshes.items() if k.startswith("superhero"))
	brows = meshes["eyebrows"][0]
	soften_face(brows, spec["gender"], spec["age"], True, spec["brow"], spec["frown"])
	path = os.path.join(out_dir, "pch_" + name + ".webp")
	paint_atlas(spec, path, sum(map(ord, name)), brow_uv(points, uv, brows), (uv, faces), False)
	print("VECINO_OK", name, "malla de", base)


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument("--only", default="")
	parser.add_argument("--out", default=DEFAULT_OUT)
	parser.add_argument("--preview", default="")
	args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
	paint_roughness(os.path.join(args.out, "pch_rugosidad.webp"))
	for name in args.only.split(",") if args.only else [*SPECS, *VARIANTS]:
		if name in VARIANTS:
			paint_variant(name, args.out)
		else:
			build(name, args.out, args.preview.replace("{}", name))


if __name__ == "__main__":
	main()
