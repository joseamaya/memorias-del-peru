"""Genera los vecinos vestidos de la campaña 01 (PCH-018).

Cuerpo, cara, ojos y pelo: Universal Base Characters de Quaternius (CC0). La
ropa, las trenzas y los atlas son autoría propia. Es reconstrucción (R): ni los
rostros son retratos ni las medidas de la ropa están documentadas.

La ropa se modela sobre la postura de espera, con los brazos bajados, y luego se
lleva a la postura de reposo del esqueleto; así cae como tela y no copia la
musculatura. Cada persona sale como una sola malla con un solo material; quién es
cada una está en `pch_elenco.py`. El GLB no lleva texturas y el atlas se guarda aparte, en `<nombre>.webp`.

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

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from pch_elenco import SPECS, VARIANTS  # noqa: E402

REPO = os.path.normpath(os.path.join(HERE, "..", "..", "..", ".."))
SOURCE = os.path.join(REPO, "shared_assets", "characters")
UBC = os.path.join(SOURCE, "quaternius")
DEFAULT_OUT = os.path.normpath(os.path.join(HERE, "..", "models"))

ATLAS = 1024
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
HEAD_UV = (0.06, 0.31, 0.625, 1.0)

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
SEG = 56
# Corrección de la postura de espera, igual que en `NpcClips`: piernas juntas y
# dedos sueltos en vez de la planta de combate del clip.
STANCE, RELAXED = math.radians(8.0), 0.35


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


def soften_face(points, gender, age, is_brow=False, thick=1.0):
	"""Cejas más finas y abiertas, comisuras relajadas y, con la edad, mejillas."""
	mouth, half = (1.580, 0.022) if gender == "Female" else (1.622, 0.026)
	x, y, z = points[:, 0], points[:, 1], points[:, 2]
	if is_brow:
		for side in (-1.0, 1.0):
			mask = x * side > 0.0
			center = points[mask].mean(axis=0)
			dx, dz = (x[mask] - center[0]) * side, z[mask] - center[2]
			angle = math.radians(9.0 if gender == "Female" else 7.0)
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
	return amount * (
		np.sin(angles * 9.0 + seed)
		+ 0.6 * np.sin(angles * 14.0 + seed * 2.3)
		+ 0.35 * np.sin(angles * 23.0 + seed * 0.7)
	)


def torso_weights(point, short=False):
	"""Pesos del paño. La falda corta (`short`) va pegada al muslo."""
	z = point[2]
	keys = (("pelvis", 0.98), ("spine_01", 1.08), ("spine_02", 1.18), ("spine_03", 1.32))
	if z >= keys[-1][1]:
		return {"spine_03": 1.0}
	for (low, a), (high, b) in zip(keys, keys[1:]):
		if z >= a:
			t = (z - a) / (b - a)
			return {low: 1.0 - t, high: t}
	drop = min(1.0, (0.98 - z) / (0.16 if short else 0.42))
	knee = min(1.0, max(0.0, (0.52 - z) / 0.35))
	side = min(1.0, max(-1.0, point[0] / (0.09 if short else 0.16)))
	leg = (0.97 if short else 0.62) * drop
	knee = 0.0 if short else knee
	left, right = 0.5 + 0.5 * side, 0.5 - 0.5 * side
	return {
		"pelvis": 1.0 - leg,
		"thigh_l": leg * left * (1.0 - 0.6 * knee),
		"thigh_r": leg * right * (1.0 - 0.6 * knee),
		"calf_l": leg * left * 0.6 * knee,
		"calf_r": leg * right * 0.6 * knee,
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
		rows.append(drape.ring(hung + folds(drape.angles, seed, 0.002 + 0.011 * depth), z))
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
		rows.append(drape.ring(hung + folds(drape.angles, seed + 1.7, 0.002 + 0.009 * depth), z))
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
		steps = 30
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
				for a in np.linspace(0, 2 * math.pi, 10, endpoint=False)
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
		for dz, extra in ((0.013, 0.001), (0.012, 0.005), (-0.012, 0.005), (-0.013, 0.001))
	]
	start = len(part.uvs)
	part.grid(rows, "belt", lambda _p: {"Head": 1.0})
	part.uvs[start:] = [flat_uv(colour_slot)] * (len(part.uvs) - start)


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
		rows.append(drape.ring(brim * t, z))
	fall = 0.14 * back**2 if draped else 0.0
	wave = 0.003 * np.sin(drape.angles * 7.0) if draped else 0.0
	rows.append(drape.ring(brim + 0.005 + wave, low - 0.004 - 0.4 * fall))
	rows.append(drape.ring(brim + 0.004 + wave, low - 0.020 - fall))
	rows.append(drape.ring(brim - 0.006, low - 0.018 - fall))
	start = len(part.uvs)
	part.grid(rows, "belt", lambda _p: {"Head": 1.0})
	part.uvs[start:] = [flat_uv(3)] * (len(part.uvs) - start)


def build_strap(part, drape, side, offset):
	"""Banda de tela: del hombro de un lado, junto al cuello, a la cadera del otro."""
	levels = np.linspace(0.85, 1.46, 14)
	table = np.array([drape.hull(z) for z in levels])
	along = np.array([side * 0.24, 0.0, 0.50])
	along /= np.linalg.norm(along)
	normal = np.array([along[2], 0.0, -along[0]])
	center = np.array([0.0, drape.axis_y, 1.18])
	turns = np.linspace(0.0, 2.0 * math.pi, SEG, endpoint=False)
	reach = np.linspace(0.04, 0.45, 206)
	rows = []
	for shift, extra in ((-0.026, -0.008), (-0.022, 0.003), (0.022, 0.003), (0.026, -0.008)):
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
		for _ in range(3):
			radii = np.maximum(radii, (np.roll(radii, 1) + 2.0 * radii + np.roll(radii, -1)) / 4.0)
		rows.append(center + normal * shift + np.array(ring) * (radii + extra)[:, None])
	start = len(part.uvs)
	part.grid(rows, "belt", torso_weights)
	part.uvs[start:] = [flat_uv(4)] * (len(part.uvs) - start)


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


def put(atlas, cell, pixels):
	x, y, w, h = CELLS[cell]
	atlas[y:y + h, x:x + w, :3] = pixels


def age_lines(head, age, female):
	"""Surcos suaves: nariz a boca, ojeras, patas de gallo y frente."""
	if age <= 0.0:
		return head
	h, w = head.shape[:2]
	yy, xx = np.mgrid[0:h, 0:w]
	center = 0.1838 if female else 0.1867
	# (desplazamiento u, v) de cada trazo; se refleja a ambos lados.
	if female:
		strokes = [
			([(0.017, 0.809), (0.025, 0.800), (0.030, 0.787)], 0.34, 2.6),
			([(0.034, 0.813), (0.049, 0.809), (0.062, 0.814)], 0.26, 3.4),
			([(0.071, 0.826), (0.080, 0.830)], 0.24, 1.6), ([(0.071, 0.821), (0.081, 0.818)], 0.24, 1.6),
			([(0.000, 0.868), (0.030, 0.871)], 0.18, 2.2), ([(0.000, 0.881), (0.034, 0.884)], 0.15, 2.2),
		]
	else:
		strokes = [
			([(0.020, 0.790), (0.028, 0.780), (0.032, 0.766)], 0.34, 2.6),
			([(0.032, 0.815), (0.046, 0.811), (0.060, 0.816)], 0.26, 3.4),
			([(0.070, 0.830), (0.080, 0.834)], 0.24, 1.6), ([(0.070, 0.825), (0.081, 0.822)], 0.24, 1.6),
			([(0.000, 0.872), (0.030, 0.875)], 0.18, 2.2), ([(0.000, 0.886), (0.034, 0.889)], 0.15, 2.2),
		]
	dark = np.zeros((h, w))
	for line, strength, size in strokes:
		for side in (-1.0, 1.0):
			for (u0, v0), (u1, v1) in zip(line, line[1:]):
				for t in np.linspace(0.0, 1.0, 14):
					u = (center + side * (u0 + (u1 - u0) * t) - HEAD_UV[0]) / (HEAD_UV[1] - HEAD_UV[0]) * w
					v = (v0 + (v1 - v0) * t - HEAD_UV[2]) / (HEAD_UV[3] - HEAD_UV[2]) * h
					spot = strength * np.exp(-((xx - u) ** 2 + (yy - v) ** 2) / (2.0 * (size * 0.7) ** 2))
					dark = np.maximum(dark, spot)
	return head * (1.0 - np.minimum(0.62, 1.45 * age * dark))[..., None]


def paint_atlas(spec, path, seed):
	rng = np.random.default_rng(seed)
	female = spec["gender"] == "Female"
	skin_file = "T_Superhero_Female_Dark_BaseColor.png" if female else "T_Superhero_Male_Dark.png"
	skin_path = os.path.join(UBC, "faces", "source", skin_file)
	atlas = np.ones((ATLAS, ATLAS, 4), dtype=np.float32)
	tone = np.array(spec["skin"], dtype=np.float32)
	put(atlas, "body", load_pixels(skin_path, 384, 384) * tone)
	head = load_pixels(skin_path, 352, 512, HEAD_UV)
	put(atlas, "head", age_lines(head * tone, spec["age"], female))
	hair = load_pixels(os.path.join(UBC, "hair", "T_Hair_%d_BaseColor.png" % 2), 256, 256)
	light = hair.mean(axis=2, keepdims=True)
	light = light / max(0.01, float(light.mean()))
	strands = np.clip(light, 0.4, 1.6) * np.array([0.115, 0.088, 0.072])
	if spec["grey"]:
		streak = (0.35 + 0.65 * noise(rng, 256, 256, 3))[..., None] * spec["grey"]
		strands = strands + (np.array([0.46, 0.44, 0.41]) - strands) * streak
	put(atlas, "hair", strands)
	put(atlas, "eyes", load_pixels(os.path.join(UBC, "base", "T_Eye_Brown.png"), 128, 128))
	flat = np.ones((128, 128, 3), dtype=np.float32)
	extra = spec["bundle"] or spec["bag"] or "brown"
	slots = (COPPER, LEATHER, WOOL[spec["band"] or "red"], WOOL[spec["cloth"] or "brown"], WOOL[extra])
	for slot, colour in enumerate(slots):
		flat[:, int(slot * 25.6):int((slot + 1) * 25.6) + 1] = colour
	flat *= (0.88 + 0.24 * noise(rng, 128, 128, 4))[..., None]
	put(atlas, "flat", flat)
	first, second = spec["dress_bands"]
	bands = [
		(0.045, 0.062, first, 0), (0.070, 0.105, first, 0), (0.074, 0.101, second, 30),
		(0.113, 0.130, first, 0),
	]
	put(atlas, "dress", weave(rng, 512, 512, spec["dress"], bands, True))
	if spec["shawl"]:
		first, second = spec["shawl_bands"]
		bands = [(0.02, 0.05, second, 0), (0.09, 0.20, first, 0), (0.10, 0.19, spec["shawl"], 26),
			(0.24, 0.26, second, 0), (0.60, 0.62, second, 0), (0.64, 0.70, first, 0), (0.72, 0.74, second, 0)]
		put(atlas, "shawl", weave(rng, 512, 512, spec["shawl"], bands, False))
	if spec["belt"]:
		first, second = spec["belt"]
		bands = [(0.0, 0.14, second, 0), (0.24, 0.76, second, 22), (0.86, 1.0, second, 0)]
		put(atlas, "belt", weave(rng, 672, 128, first, bands, False))
	image = bpy.data.images.new("atlas", ATLAS, ATLAS, alpha=False)
	image.pixels.foreach_set(np.clip(atlas, 0.0, 1.0).ravel())
	image.filepath_raw = path
	image.file_format = "WEBP"
	image.save(quality=90)
	return image


# --- Montaje --------------------------------------------------------------


def body_uv(uv):
	"""La cabeza usa su recorte a resolución original; el resto, el cuerpo."""
	u0, u1, v0, v1 = HEAD_UV
	return [
		cell_uv("head", (u - u0) / (u1 - u0), (v - v0) / (v1 - v0))
		if u0 < u < u1 and v0 < v < v1 else cell_uv("body", u, v)
		for u, v in uv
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
	soften_face(brows[0], spec["gender"], spec["age"], True, spec["brow"])
	bones = {b.name: (np.array(b.head_local), np.array(b.tail_local)) for b in armature.data.bones}
	slim(points, weights, names, bones, 0.90 if female else 0.74)
	joint = np.array(armature.data.bones["Head"].head_local)
	shape_head(points, weights[:, names["Head"]], spec, joint)
	for part in (brows[0], eyes[0]):
		grow_head(part, np.ones(len(part)), spec, joint)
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
	if spec["braids"]:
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
	if spec["band"]:
		build_headband(cloth, crown, top - 0.095 * spec["head"], 2)
	if spec["bag"]:
		build_strap(cloth, Drape(trunk, axis_y), 1.0, 0.052)
		build_bag(cloth, Drape(trunk, axis_y))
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
		(points, weights, body_uv(uv), faces),
		(brows[0], brows[1], [cell_uv("hair", *p) for p in brows[2]], brows[3]),
		(eyes[0], eyes[1], [cell_uv("eyes", *p) for p in eyes[2]], eyes[3]),
		(hair_points, rigid(hair_points), [cell_uv("hair", *p) for p in hair[2]], hair[3]),
		(rest[:, :3], cloth_weights, cloth.uvs, np.array(cloth.faces)),
	]
	mesh_object = assemble(name, armature, names, groups)
	atlas = paint_atlas(spec, os.path.join(out_dir, "pch_" + name + ".webp"), seed)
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
		export_extras=True, export_rest_position_armature=True,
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
	"""Atlas nuevo para una malla que ya existe."""
	base, changes = VARIANTS[name]
	bpy.ops.wm.read_factory_settings(use_empty=True)
	spec = dict(SPECS[base], **changes)
	paint_atlas(spec, os.path.join(out_dir, "pch_" + name + ".webp"), sum(map(ord, name)))
	print("VECINO_OK", name, "malla de", base)


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument("--only", default="")
	parser.add_argument("--out", default=DEFAULT_OUT)
	parser.add_argument("--preview", default="")
	args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
	for name in args.only.split(",") if args.only else [*SPECS, *VARIANTS]:
		if name in VARIANTS:
			paint_variant(name, args.out)
		else:
			build(name, args.out, args.preview.replace("{}", name))


if __name__ == "__main__":
	main()
