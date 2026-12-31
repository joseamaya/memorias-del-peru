"""Generador de los modelos de la campaña 01 (alcance del vertical slice, §7).

Construye cada modelo con la API de Blender (bpy/bmesh), sin addons ni archivos
.blend, y lo exporta a glTF binario en `assets/models/`. Todo es determinista:
la misma versión del script produce los mismos archivos.

Uso (desde la raíz del repositorio):

    blender --background --factory-startup \
        --python campaigns/01_pachacutec/assets/blender/pch_models.py -- \
        [--out DIR] [--preview DIR] [nombre ...]

Sin nombres genera todos. `--preview` guarda además un render PNG de cada
modelo para revisarlo sin abrir Blender; con `--pose walk:0.3`, los
modelos con esqueleto posan en ese instante de la animación.

Convenciones (alcance §7 y §7.1):
- 1 unidad = 1 metro, transformaciones aplicadas, origen en la base.
- El frente mira hacia +Y en Blender, que el exportador convierte en −Z de
  Godot, el eje que apunta `look_at`.
- Las mallas cuyo nombre termina en `-convcolonly` las convierte Godot en
  colisión convexa al importar y no se dibujan.
- Los personajes se montan en Godot con `MannequinLooks`; este script solo construye
  modelos estáticos y props.

Los modelos son reconstrucciones (R) según las fichas del registro histórico
(PCH-004, 007, 009, 010, 012, 013, 019, 020 y 037; casas y poyos de pirca según ADR-0021);
ninguna forma concreta está documentada como hecho.
"""

import argparse
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
DEFAULT_OUT = os.path.normpath(os.path.join(SCRIPT_DIR, "..", "models"))

# Paleta (color base sRGB, rugosidad). El color va por vértice; el detalle lo
# pone el juego con texturas según SURFACE_CLASS.
PALETTE = {
	"stone_a": ((0.45, 0.42, 0.37), 0.95),
	"stone_b": ((0.37, 0.35, 0.32), 0.95),
	"stone_c": ((0.52, 0.48, 0.41), 0.95),
	"stone_warm": ((0.50, 0.41, 0.33), 0.95),
	"mud": ((0.47, 0.36, 0.26), 1.0),
	"mud_dark": ((0.30, 0.23, 0.17), 1.0),
	"mud_plaster": ((0.55, 0.43, 0.31), 1.0),
	"mud_ochre": ((0.72, 0.51, 0.23), 1.0),
	"earth_trodden": ((0.42, 0.33, 0.24), 1.0),
	"thatch_a": ((0.68, 0.59, 0.38), 1.0),
	"thatch_b": ((0.58, 0.50, 0.32), 1.0),
	"thatch_c": ((0.49, 0.42, 0.27), 1.0),
	"wood": ((0.42, 0.26, 0.14), 0.8),
	"wood_light": ((0.60, 0.43, 0.26), 0.8),
	"incision": ((0.17, 0.10, 0.06), 0.9),
	"chicha": ((0.78, 0.62, 0.32), 0.4),
	"shell": ((0.86, 0.80, 0.68), 0.5),
	"shell_mottle": ((0.62, 0.45, 0.30), 0.5),
	"shell_lip": ((0.93, 0.64, 0.52), 0.35),
	"ceramic": ((0.62, 0.33, 0.20), 0.8),
	"maize": ((0.86, 0.70, 0.26), 0.7),
	"coca": ((0.30, 0.42, 0.18), 0.8),
	"rope": ((0.62, 0.55, 0.40), 1.0),
	"wool_red": ((0.60, 0.13, 0.10), 0.9),
	"wool_ochre": ((0.80, 0.56, 0.18), 0.9),
	"wool_dark": ((0.16, 0.12, 0.12), 0.9),
	"wool_cream": ((0.86, 0.80, 0.66), 0.9),
	"wool_green": ((0.22, 0.36, 0.26), 0.9),
	"wool_warp": ((0.62, 0.54, 0.42), 0.9),
	"clay_buff": ((0.78, 0.64, 0.47), 0.8),
	"clay_red": ((0.58, 0.2, 0.12), 0.8),
	"clay_black": ((0.13, 0.1, 0.08), 0.8),
	"clay_inside": ((0.25, 0.17, 0.12), 0.9),
	"ichu_base": ((0.52, 0.50, 0.30), 1.0),
	"ichu_tip": ((0.80, 0.70, 0.44), 1.0),
	"quenua_bark": ((0.42, 0.27, 0.20), 0.9),
	"quenua_peel": ((0.58, 0.41, 0.31), 0.9),
	"quenua_leaf": ((0.24, 0.27, 0.14), 0.9),
	"quenua_leaf_light": ((0.35, 0.37, 0.20), 0.9),
	"crop_leaf": ((0.24, 0.31, 0.14), 0.9),
	"crop_leaf_light": ((0.36, 0.40, 0.19), 0.9),
	"quinoa_ochre": ((0.46, 0.37, 0.22), 0.9),
	"quinoa_red": ((0.33, 0.19, 0.15), 0.9),
	"skin": ((0.55, 0.37, 0.26), 0.7),
	"hair": ((0.07, 0.05, 0.05), 0.8),
	"eye": ((0.05, 0.04, 0.04), 0.5),
	"sole": ((0.30, 0.24, 0.16), 1.0),
	"water": ((0.17, 0.26, 0.27), 0.1),
	"copper": ((0.74, 0.46, 0.26), 0.45),
	"wool_brown": ((0.43, 0.30, 0.20), 0.9),
	"wool_blue": ((0.20, 0.24, 0.36), 0.9),
	"wool_grey": ((0.52, 0.48, 0.42), 0.9),
	"tent_raw": ((0.47, 0.39, 0.29), 0.95),
	"tent_grey": ((0.41, 0.37, 0.31), 0.95),
	"tent_brown": ((0.35, 0.26, 0.19), 0.95),
}


# Clase de superficie de cada entrada de la paleta: el juego elige con ella la
# textura de detalle (capa del array de superficies + 1; 0 = sin textura). Se
# guarda en la coordenada U del mapa UV «Surface»; el modelo no tiene UV de
# textura porque el juego proyecta las texturas en triplanar.
SURFACE_CLASS = {
	"stone_a": 1, "stone_b": 1, "stone_c": 1, "stone_warm": 1,
	"mud": 2, "mud_dark": 2, "mud_plaster": 2, "mud_ochre": 2, "earth_trodden": 7,
	"thatch_a": 3, "thatch_b": 3, "thatch_c": 3,
	"wood": 4, "wood_light": 4, "quenua_bark": 4, "quenua_peel": 4,
	"wool_red": 5, "wool_ochre": 5, "wool_dark": 5, "wool_cream": 5, "wool_green": 5,
	"wool_warp": 5, "wool_brown": 5, "wool_blue": 5, "wool_grey": 5, "rope": 5,
	"tent_raw": 5, "tent_grey": 5, "tent_brown": 5,
}


def srgb_to_linear(value):
	if value <= 0.04045:
		return value / 12.92
	return ((value + 0.055) / 1.055) ** 2.4


# Los modelos se exportan sin material: el importador glTF de Godot crea
# entonces uno propio que usa el color por vértice (COLOR_0) como albedo, y
# cada modelo se dibuja con una sola llamada. Con un material propio, Godot
# ignora el color por vértice.


def linear_color(name):
	color, _roughness = PALETTE[name]
	return [srgb_to_linear(c) for c in color] + [1.0]


class MeshBuilder:
	"""Acumula geometría en un bmesh y la vuelca en un objeto. Cada cara lleva
	el color de su entrada de la paleta como color por vértice. Con
	[double_sided], cada cara se duplica del revés (hojas finas de la
	vegetación), porque sin material propio no hay dibujo a dos caras."""

	def __init__(self, double_sided=False):
		self.bm = bmesh.new()
		self.materials = []
		self.double_sided = double_sided

	def mat_index(self, name):
		if name not in self.materials:
			self.materials.append(name)
		return self.materials.index(name)

	def face(self, points, mat_name):
		verts = [self.bm.verts.new(p) for p in points]
		new_face = self.bm.faces.new(verts)
		new_face.material_index = self.mat_index(mat_name)
		if self.double_sided:
			back = [self.bm.verts.new(p) for p in reversed(points)]
			self.bm.faces.new(back).material_index = new_face.material_index
		return new_face

	def box(self, center, size, mat_name, rotation=None):
		"""Caja de [size] centrada en [center]; [rotation] es una Matrix 3x3."""
		hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
		corners = [
			Vector((-hx, -hy, -hz)), Vector((hx, -hy, -hz)), Vector((hx, hy, -hz)), Vector((-hx, hy, -hz)),
			Vector((-hx, -hy, hz)), Vector((hx, -hy, hz)), Vector((hx, hy, hz)), Vector((-hx, hy, hz)),
		]
		c = Vector(center)
		if rotation is not None:
			corners = [rotation @ v for v in corners]
		verts = [self.bm.verts.new(c + v) for v in corners]
		index = self.mat_index(mat_name)
		for ids in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
			new_face = self.bm.faces.new([verts[i] for i in ids])
			new_face.material_index = index

	def prism(self, outline, thickness, mat_name, frame):
		"""Extruye un polígono 2D (u, v) [thickness] a lo largo de la normal del
		marco. [frame] = (origen, eje_u, eje_v, normal); la cara frontal queda en
		origen + normal * thickness."""
		origin, axis_u, axis_v, normal = frame
		index = self.mat_index(mat_name)
		back = [self.bm.verts.new(origin + axis_u * u + axis_v * v) for u, v in outline]
		front = [self.bm.verts.new(origin + axis_u * u + axis_v * v + normal * thickness) for u, v in outline]
		count = len(outline)
		faces = [self.bm.faces.new(list(reversed(back))), self.bm.faces.new(front)]
		for i in range(count):
			j = (i + 1) % count
			faces.append(self.bm.faces.new([back[i], back[j], front[j], front[i]]))
		for new_face in faces:
			new_face.material_index = index

	def lathe(self, profile, segments, mat_fn, axis_frame=None, cap_bottom=True, cap_top=False, radial_fn=None):
		"""Sólido de revolución. [profile] = [(radio, altura), ...] de abajo a
		arriba. [mat_fn](segmento, anillo) devuelve el material de cada cara.
		[radial_fn](segmento, anillo) multiplica el radio (relieves).
		[axis_frame] = Matrix 4x4 que coloca el eje Z local."""
		frame = axis_frame if axis_frame is not None else Matrix.Identity(4)
		rings = []
		for ring_index, (radius, height) in enumerate(profile):
			ring = []
			for s in range(segments):
				angle = 2.0 * math.pi * s / segments
				scale = radial_fn(s, ring_index) if radial_fn is not None else 1.0
				local = Vector((math.cos(angle) * radius * scale, math.sin(angle) * radius * scale, height))
				ring.append(self.bm.verts.new(frame @ local))
			rings.append(ring)
		for r in range(len(rings) - 1):
			for s in range(segments):
				t = (s + 1) % segments
				new_face = self.bm.faces.new([rings[r][s], rings[r][t], rings[r + 1][t], rings[r + 1][s]])
				new_face.material_index = self.mat_index(mat_fn(s, r))
		if cap_bottom and profile[0][0] > 0.0:
			new_face = self.bm.faces.new(list(reversed(rings[0])))
			new_face.material_index = self.mat_index(mat_fn(0, 0))
		if cap_top and profile[-1][0] > 0.0:
			new_face = self.bm.faces.new(rings[-1])
			new_face.material_index = self.mat_index(mat_fn(0, len(rings) - 2))

	def tube(self, points, radii, segments, mat_fn):
		"""Tubo por una polilínea 3D con radio variable; anillos perpendiculares
		al tramo. [mat_fn](anillo) da el material de cada tramo."""
		rings = []
		for i, point in enumerate(points):
			if i == 0:
				direction = (points[1] - points[0]).normalized()
			elif i == len(points) - 1:
				direction = (points[i] - points[i - 1]).normalized()
			else:
				direction = (points[i + 1] - points[i - 1]).normalized()
			helper = Vector((0.0, 0.0, 1.0)) if abs(direction.z) < 0.9 else Vector((1.0, 0.0, 0.0))
			axis_a = direction.cross(helper).normalized()
			axis_b = direction.cross(axis_a).normalized()
			ring = []
			for k in range(segments):
				angle = 2.0 * math.pi * k / segments
				offset = (axis_a * math.cos(angle) + axis_b * math.sin(angle)) * radii[i]
				ring.append(self.bm.verts.new(point + offset))
			rings.append(ring)
		for r in range(len(rings) - 1):
			index = self.mat_index(mat_fn(r))
			for k in range(segments):
				t = (k + 1) % segments
				new_face = self.bm.faces.new([rings[r][k], rings[r][t], rings[r + 1][t], rings[r + 1][k]])
				new_face.material_index = index
		cap = self.bm.faces.new(list(reversed(rings[-1])))
		cap.material_index = self.mat_index(mat_fn(len(rings) - 2))

	def blob(self, center, radii, mat_name, rng, rows=4, segments=7):
		"""Mata irregular (follaje): esfera baja con el radio alterado."""
		frame = Matrix.Translation(center) @ Matrix.Diagonal((radii[0], radii[1], radii[2], 1.0))
		profile = []
		for r in range(rows + 1):
			phi = math.pi * r / rows
			profile.append((math.sin(phi) + (0.0 if r in (0, rows) else 0.0), -math.cos(phi)))
		noise = [[rng.uniform(0.82, 1.12) for _ in range(segments)] for _ in range(rows + 1)]
		self.lathe(profile, segments, lambda k, r: mat_name, axis_frame=frame, cap_bottom=False, cap_top=False,
			radial_fn=lambda k, r: noise[r][k])

	def to_object(self, name, collection, smooth=False):
		mesh = bpy.data.meshes.new(name)
		if not self.double_sided:
			bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0)
		self.bm.normal_update()
		self.bm.to_mesh(mesh)
		self.bm.free()
		colors = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
		surface = mesh.uv_layers.new(name="Surface")
		palette = [linear_color(mat_name) for mat_name in self.materials]
		classes = [float(SURFACE_CLASS.get(mat_name, 0)) for mat_name in self.materials]
		for polygon in mesh.polygons:
			rgba = palette[polygon.material_index] if palette else [1.0, 1.0, 1.0, 1.0]
			surface_class = classes[polygon.material_index] if classes else 0.0
			for loop_index in polygon.loop_indices:
				colors.data[loop_index].color = rgba
				surface.data[loop_index].uv = (surface_class, 0.0)
			polygon.material_index = 0
			polygon.use_smooth = smooth
		mesh.color_attributes.active_color = colors
		obj = bpy.data.objects.new(name, mesh)
		collection.objects.link(obj)
		return obj


def rot_z(angle):
	return Matrix.Rotation(angle, 3, "Z")


def rot_x(angle):
	return Matrix.Rotation(angle, 3, "X")


def collision_box(collection, name, center, size):
	"""Malla de colisión convexa que Godot no dibuja (sufijo -convcolonly)."""
	builder = MeshBuilder()
	builder.box(center, size, "mud")
	obj = builder.to_object(name + "-convcolonly", collection)
	obj.data.materials.clear()
	return obj


# --- Muros de pirka -------------------------------------------------------
#
# Cobo (PCH-007): en la sierra, «piedra tosca y puesta sin orden y concierto,
# más que irla asentando y juntando con pelladas de barro». Cada piedra es un
# canto de contorno irregular y redondeado, con la cara abombada y un bisel
# que baja hasta el barro de la junta. Las hiladas son irregulares, con
# piedras grandes abajo y cuñas pequeñas en los huecos.

MORTAR_DEPTH = 0.028


def rough_stone(builder, rng, center, axis_u, axis_v, normal, size_u, size_v, proud, mat_name, sides=6):
	"""Piedra de campo vista de frente, asentada en el barro: contorno
	irregular en el plano del muro, bisel corto y cara plana que sobresale
	[proud]. La cara plana es lo que la separa de un canto rodado."""
	phase = rng.uniform(0.0, 2.0 * math.pi)
	tilt = rng.uniform(-0.12, 0.12)
	cos_t, sin_t = math.cos(tilt), math.sin(tilt)
	inset = rng.uniform(0.94, 0.97)
	depth = proud * rng.uniform(0.94, 1.0)
	base, front = [], []
	for k in range(sides):
		angle = phase + 2.0 * math.pi * k / sides
		c, s = math.cos(angle), math.sin(angle)
		# Superelipse casi rectangular: piedra tosca de caras planas, no canto
		# rodado.
		r = 1.0 / ((abs(c) ** 6.0 + abs(s) ** 6.0) ** (1.0 / 6.0))
		r *= rng.uniform(0.96, 1.02)
		u, v = c * r * size_u * 0.5, s * r * size_v * 0.5
		u, v = u * cos_t - v * sin_t, u * sin_t + v * cos_t
		edge = axis_u * u + axis_v * v
		base.append(center + edge)
		front.append(center + edge * inset + normal * depth)
	# Centro de la cara plana: apenas se desvía, para que se lea partida.
	face_center = center + normal * depth + (axis_u * rng.uniform(-0.02, 0.02) * size_u
		+ axis_v * rng.uniform(-0.02, 0.02) * size_v)
	index = builder.mat_index(mat_name)
	bm = builder.bm
	ring_base = [bm.verts.new(p) for p in base]
	ring_front = [bm.verts.new(p) for p in front]
	face = bm.verts.new(face_center)
	# Cada cara mira hacia fuera de la piedra (Godot no dibuja el reverso):
	# lejos de un punto detrás de su centro.
	behind = center - normal * 0.05
	for k in range(sides):
		j = (k + 1) % sides
		for verts in ([ring_base[k], ring_base[j], ring_front[j], ring_front[k]], [ring_front[k], ring_front[j], face]):
			new_face = bm.faces.new(verts)
			new_face.material_index = index
			new_face.normal_update()
			if new_face.normal.dot(new_face.calc_center_median() - behind) < 0.0:
				new_face.normal_flip()



def stone_course(builder, rng, length, height, top_fn, outer_frame, skip_fn, stone_mats, plastered=None):
	"""Cara exterior de un muro de pirka sobre su núcleo de barro.

	[outer_frame] = (origen, eje_u, eje_v, normal hacia fuera). [top_fn](u)
	da la altura máxima de las piedras en u (hastiales). [skip_fn](u0, u1, v0,
	v1) excluye huecos (puertas). [plastered](u, v) indica dónde el enlucido
	de barro tapa las piedras."""
	origin, axis_u, axis_v, normal = outer_frame
	mortar = origin - normal * MORTAR_DEPTH
	v = 0.0
	first = True
	while v < height - 0.06:
		# La primera hilada, de piedras grandes que asientan el muro.
		course = rng.uniform(0.34, 0.46) if first else rng.uniform(0.2, 0.34)
		if v + course > height:
			course = height - v
		u = -rng.uniform(0.0, 0.3)
		while u < length:
			stone_len = rng.uniform(0.55, 0.95) if first else rng.uniform(0.28, 0.7)
			u0 = max(u, 0.0)
			u1 = min(u + stone_len, length)
			u = u + stone_len
			if u1 - u0 < 0.1:
				continue
			stone_h = course * rng.uniform(0.86, 1.0)
			lift = rng.uniform(0.0, course - stone_h)
			v0, v1 = v + lift, v + lift + stone_h
			if v1 > min(top_fn(u0), top_fn(u1)) + 0.03:
				continue
			if skip_fn(u0, u1, v0, v1):
				continue
			cu, cv = (u0 + u1) * 0.5, (v0 + v1) * 0.5
			if plastered is not None and plastered(cu, cv):
				continue
			gap = rng.uniform(0.008, 0.018)
			proud = rng.uniform(0.04, 0.06) if first else rng.uniform(0.02, 0.045)
			center = mortar + axis_u * cu + axis_v * cv
			rough_stone(builder, rng, center, axis_u, axis_v, normal, (u1 - u0) - gap, stone_h - gap,
				proud + MORTAR_DEPTH, rng.choice(stone_mats), sides=rng.choice((5, 6, 6)))
			# Cuña en la junta con la siguiente piedra.
			if rng.random() < 0.4 and u1 < length - 0.1:
				size = rng.uniform(0.06, 0.11)
				wedge = mortar + axis_u * u1 + axis_v * (v + rng.uniform(0.25, 0.75) * course)
				if top_fn(u1) > v + course and not skip_fn(u1 - size, u1 + size, v, v + course) and (plastered is None or not plastered(u1, v + course * 0.5)):
					rough_stone(builder, rng, wedge, axis_u, axis_v, normal, size, size * rng.uniform(0.7, 1.1),
						rng.uniform(0.015, 0.03) + MORTAR_DEPTH, rng.choice(stone_mats), sides=5)
		v += course
		first = False


def plaster_cells(builder, length, height, top_fn, outer_frame, skip_fn, plastered, cell=0.18, mat="mud_plaster"):
	"""Enlucido de barro sobre la cara: celdas donde [plastered] es cierto,
	casi a ras de las piedras. Su borde en escalera deja ver la piedra donde
	el barro se ha desconchado."""
	origin, axis_u, axis_v, normal = outer_frame
	surface = origin + normal * 0.04
	count_u = max(1, int(round(length / cell)))
	count_v = max(1, int(round(height / cell)))
	du, dv = length / count_u, height / count_v
	for i in range(count_u):
		for j in range(count_v):
			u0, u1 = i * du, (i + 1) * du
			v0, v1 = j * dv, (j + 1) * dv
			if v1 > min(top_fn(u0), top_fn(u1)) + 0.01 or skip_fn(u0, u1, v0, v1):
				continue
			if not plastered((u0 + u1) * 0.5, (v0 + v1) * 0.5):
				continue
			cell_face = builder.face([surface + axis_u * u0 + axis_v * v0, surface + axis_u * u1 + axis_v * v0,
				surface + axis_u * u1 + axis_v * v1, surface + axis_u * u0 + axis_v * v1], mat)
			cell_face.normal_update()
			if cell_face.normal.dot(normal) < 0.0:
				cell_face.normal_flip()


def plaster_mask(rng, amount):
	"""Zonas enlucidas: un campo suave de ruido, sin el pie del muro (lo lava
	la lluvia) ni las esquinas (se desconchan antes). [amount] ≈ fracción."""
	if amount <= 0.0:
		return None
	waves = [(rng.uniform(1.5, 4.0), rng.uniform(1.5, 4.0), rng.uniform(0.0, 6.3)) for _ in range(4)]
	threshold = 1.0 - 2.0 * amount

	def plastered(u, v):
		value = sum(math.sin(u * a + v * b + c) for a, b, c in waves) / len(waves)
		edge = 0.0 if v > 0.45 else -1.0
		return value + edge > threshold * 0.6

	return plastered


def batter(builder, rate):
	"""Muro en talud: se cierra hacia arriba [rate] metros por metro."""
	for vertex in builder.bm.verts:
		scale = 1.0 - rate * max(vertex.co.z, 0.0)
		vertex.co.x *= scale
		vertex.co.y *= scale


def trodden_apron(builder, rng, half_x, half_y, reach=(0.9, 1.7), segments=28):
	"""Tierra pisada alrededor de la casa, de borde irregular, y piedras
	sueltas junto al pie del muro: la casa asienta en el suelo."""
	outline = []
	for k in range(segments):
		angle = 2.0 * math.pi * k / segments
		c, s = math.cos(angle), math.sin(angle)
		r = 1.0 / ((abs(c) ** 4.0 + abs(s) ** 4.0) ** 0.25)
		extra = rng.uniform(*reach)
		outline.append(Vector((c * (half_x * r + extra), s * (half_y * r + extra), 0.012)))
	center = Vector((0.0, 0.0, 0.012))
	for k in range(segments):
		builder.face([center, outline[k], outline[(k + 1) % segments]], "earth_trodden")
	for _ in range(12):
		angle = rng.uniform(0.0, 2.0 * math.pi)
		c, s = math.cos(angle), math.sin(angle)
		r = 1.0 / ((abs(c) ** 4.0 + abs(s) ** 4.0) ** 0.25)
		size = rng.uniform(0.08, 0.2)
		# Apoyadas en el suelo: la base del modelo queda en su origen.
		at = Vector((c * (half_x * r + rng.uniform(0.15, 0.6)), s * (half_y * r + rng.uniform(0.15, 0.6)), size * 0.55 * 1.12))
		builder.blob(at, (size, size * rng.uniform(0.6, 1.0), size * 0.55), rng.choice(["stone_a", "stone_b", "stone_c"]), rng, rows=3, segments=6)


def thatch_roof(rng, width, depth, wall_height, ridge_height, thatch_mats, bundles, ruffle):
	"""Techo de ichu a dos aguas con su armazón de palos."""
	# Techo de ichu: cada faldón en hiladas solapadas de haces, de la cumbrera
	# al alero, con mechones colgando en el alero y en los bordes.
	roof = MeshBuilder()
	hd = depth * 0.5
	overhang = 0.5
	roof_thickness = 0.3
	angle = math.atan2(ridge_height - wall_height, hd)
	run = (hd + overhang) / math.cos(angle)
	tiers = 7
	roof_len = width + 0.7
	for side in (-1.0, 1.0):
		rotation = rot_x(-side * angle)
		down = rotation @ Vector((0.0, side, 0.0))
		normal = rotation @ Vector((0.0, 0.0, 1.0))
		for tier in range(tiers):
			t0 = run * tier / tiers
			t1 = run * (tier + 1) / tiers
			# Cada hilada se apoya sobre la siguiente: escalón visible de ichu.
			lift = (tiers - tier) * 0.035
			top = Vector((0.0, 0.0, ridge_height + roof_thickness * 0.5)) + normal * lift
			# Haces de largo desigual: la hilada no es una tabla recta.
			x = -roof_len * 0.5
			while x < roof_len * 0.5 - 0.05:
				bundle = min(rng.uniform(*bundles), roof_len * 0.5 - x)
				wobble = rng.uniform(-ruffle, ruffle)
				reach = rng.uniform(-ruffle * 1.5, ruffle * 2.0)
				center = top + down * ((t0 + t1 + reach) * 0.5) + normal * wobble + Vector((x + bundle * 0.5, 0.0, 0.0))
				twist = Matrix.Rotation(rng.uniform(-ruffle * 1.5, ruffle * 1.5), 3, "Z")
				# Casi todo del mismo tono: el ichu de un techo se corta a la vez.
				shade = thatch_mats[1] if rng.random() < 0.15 else thatch_mats[0]
				roof.box(center, (bundle + 0.04, t1 - t0 + 0.12 + reach, roof_thickness), shade, rotation @ twist)
				x += bundle
			# Borde inferior de la hilada en mechones de largo desigual; en el
			# alero, largos y caídos.
			edge = top + down * t1 + normal * (roof_thickness * 0.1)
			eave = tier == tiers - 1
			x = -roof_len * 0.5
			while x < roof_len * 0.5 - 0.04:
				tuft = min(rng.uniform(0.08, 0.18) if eave else rng.uniform(0.16, 0.32), roof_len * 0.5 - x)
				drop = rng.uniform(0.14, 0.36) if eave else rng.uniform(0.03, 0.1)
				hang = rot_x(-side * rng.uniform(0.25, 0.6)) if eave else Matrix.Identity(3)
				mat_name = thatch_mats[2] if rng.random() < 0.5 else thatch_mats[(tier + 1) % 2]
				roof.box(edge + Vector((x + tuft * 0.5, 0.0, 0.0)) + (hang @ down) * (drop * 0.5),
					(tuft - 0.015, drop + 0.06, roof_thickness * (0.45 if eave else 0.7)), mat_name, hang @ rotation)
				x += tuft
		# Mechones en los bordes de los hastiales.
		for end in (-1.0, 1.0):
			t = 0.1
			while t < run:
				length = rng.uniform(0.1, 0.24)
				point = Vector((end * (roof_len * 0.5 + length * 0.3), 0.0, ridge_height + roof_thickness * 0.4)) + down * t
				roof.box(point, (length, rng.uniform(0.1, 0.2), roof_thickness * 0.5), thatch_mats[rng.randrange(3)],
					rotation @ Matrix.Rotation(end * rng.uniform(-0.3, 0.3), 3, "Y"))
				t += rng.uniform(0.14, 0.24)
		# Correas de madera bajo el ichu, que asoman por los hastiales.
		for k in range(1, 4):
			t = run * k / 4.0
			beam = Vector((0.0, 0.0, ridge_height - 0.06)) + down * t - normal * 0.05
			roof.tube([beam + Vector((-roof_len * 0.5 - 0.18, 0.0, 0.0)), beam + Vector((roof_len * 0.5 + 0.18, 0.0, 0.0))],
				[0.05, 0.045], 6, lambda r: "wood")
	# Caballete de la cumbrera: un haz grueso atado.
	roof.lathe([(0.17, -roof_len * 0.5 - 0.05), (0.2, 0.0), (0.17, roof_len * 0.5 + 0.05)], 9, lambda s, r: thatch_mats[2],
		axis_frame=Matrix.Translation((0.0, 0.0, ridge_height + roof_thickness + 0.03)) @ Matrix.Rotation(math.pi / 2, 4, "Y"),
		cap_bottom=True, cap_top=True, radial_fn=lambda s, r: 1.0 + 0.08 * math.sin(s * 2.3 + r))
	roof.tube([Vector((-roof_len * 0.5 - 0.3, 0.0, ridge_height + 0.02)), Vector((roof_len * 0.5 + 0.3, 0.0, ridge_height + 0.02))],
		[0.07, 0.065], 7, lambda r: "wood")
	# Amarres de cuerda sobre el caballete.
	for i in range(6):
		x = -roof_len * 0.42 + i * roof_len * 0.168
		roof.box((x, 0.0, ridge_height + roof_thickness + 0.03), (0.05, 0.4, 0.42), "rope")
	return roof


def build_house(name, rng, width, depth, wall_height, ridge_height, door_center, stone_mats, thatch_mats,
		plaster=0.0, apron=True, bundles=(0.45, 0.9), ruffle=0.02, door=(0.8, 0.64, 1.55), plaster_mat="mud_plaster"):
	"""Vivienda rectangular de pirka con techo de ichu a dos aguas.

	Planta [width] (X) × [depth] (Y); la puerta, pequeña y baja (Cobo), se
	abre en el muro frontal (+Y), bajo el alero; los hastiales de piedra
	cierran los lados X. [plaster] ≈ fracción del muro enlucida de barro.
	[bundles] es el ancho de los haces del techo y [ruffle], su desorden.
	[door] es el vano: ancho abajo, ancho arriba y alto.
	Sin [apron] no lleva tierra pisada alrededor: en ladera quedaría en el aire."""
	collection = bpy.context.scene.collection
	thickness = 0.45
	door_bottom, door_top, door_height = door
	hw, hd = width * 0.5, depth * 0.5

	core = MeshBuilder()
	stones = MeshBuilder()

	def door_skip(u0, u1, v0, v1):
		if v0 > door_height + 0.12:
			return False
		half = door_bottom * 0.5 + 0.05
		return u1 > door_center - half + hw and u0 < door_center + half + hw

	def no_skip(*_args):
		return False

	def flat_top(_u):
		return wall_height

	slope = (ridge_height - wall_height) / hd

	def gable_top(u):
		return ridge_height - abs(u - hd) * slope

	# Núcleo de barro (junta entre piedras y cara interior) con la muesca de
	# la puerta.
	c = door_center + hw
	front_outline = [
		(0.0, 0.0), (c - door_bottom * 0.5, 0.0), (c - door_top * 0.5, door_height),
		(c + door_top * 0.5, door_height), (c + door_bottom * 0.5, 0.0), (width, 0.0),
		(width, wall_height), (0.0, wall_height),
	]
	inset = MORTAR_DEPTH
	core_thickness = thickness - inset
	x_axis, y_axis, z_axis = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
	# Frontal (+Y): marco con normal hacia dentro (−Y) desde la cara exterior.
	core.prism(front_outline, core_thickness, "mud",
		(Vector((-hw, hd - inset, 0.0)), x_axis, z_axis, -y_axis))
	core.prism([(0.0, 0.0), (width, 0.0), (width, wall_height), (0.0, wall_height)], core_thickness, "mud",
		(Vector((-hw, -hd + inset, 0.0)), x_axis, z_axis, y_axis))
	gable_outline = [(thickness, 0.0), (depth - thickness, 0.0), (depth - thickness, gable_top(depth - thickness)),
		(hd, ridge_height), (thickness, gable_top(thickness))]
	for side in (-1.0, 1.0):
		core.prism(gable_outline, core_thickness, "mud",
			(Vector((side * (hw - inset), -hd, 0.0)), y_axis, z_axis, Vector((-side, 0, 0))))
	# Dintel de dos palos sobre la puerta (R).
	for k, offset in enumerate((-0.09, 0.09)):
		y = hd - thickness * 0.5 + offset
		stones.tube([Vector((door_center - door_top * 0.5 - 0.28, y, door_height + 0.06 + 0.012 * k)),
			Vector((door_center + door_top * 0.5 + 0.28, y, door_height + 0.06 - 0.01 * k))],
			[0.055, 0.05], 7, lambda r: "wood")
	# Puerta de tablones cerrada, retirada del plano de la fachada para que el
	# vano no quede como un agujero negro. Un escalón de piedra la remata.
	door_width = door_top * 0.94
	door_panel_y = hd - 0.2
	planks = 4
	plank_width = door_width / float(planks)
	for k in range(planks):
		plank_x = door_center - door_width * 0.5 + plank_width * (float(k) + 0.5)
		plank_mat = "wood_light" if k % 2 == 0 else "wood"
		stones.box((plank_x, door_panel_y, door_height * 0.5 - 0.015), (plank_width - 0.008, 0.06, door_height - 0.05), plank_mat)
	stones.box((door_center + door_width * 0.32, door_panel_y + 0.045, 1.0), (0.09, 0.025, 0.045), "rope")
	stones.box((door_center, hd + 0.16, 0.035), (door_bottom + 0.3, 0.34, 0.07), "stone_c")
	# Suelo interior de tierra apisonada.
	core.box((0.0, 0.0, 0.01), (width - 2 * thickness, depth - 2 * thickness, 0.02), "mud_dark")

	# Piedras (y enlucido) de las cuatro caras exteriores.
	faces = [
		(width, wall_height, flat_top, (Vector((-hw, hd, 0.0)), x_axis, z_axis, y_axis), door_skip),
		(width, wall_height, flat_top, (Vector((hw, -hd, 0.0)), -x_axis, z_axis, -y_axis), no_skip),
		(depth, ridge_height, gable_top, (Vector((hw, hd, 0.0)), -y_axis, z_axis, x_axis), no_skip),
		(depth, ridge_height, gable_top, (Vector((-hw, -hd, 0.0)), y_axis, z_axis, -x_axis), no_skip),
	]
	for length, height, top_fn, frame, skip in faces:
		mask = plaster_mask(rng, plaster)
		stone_course(stones, rng, length, height, top_fn, frame, skip, stone_mats, mask)
		if mask is not None:
			plaster_cells(core, length, height, top_fn, frame, skip, mask, mat=plaster_mat)
	# Talud: el muro se cierra un poco hacia arriba.
	batter(core, 0.012)
	batter(stones, 0.012)

	roof = thatch_roof(rng, width, depth, wall_height, ridge_height, thatch_mats, bundles, ruffle)

	if apron:
		ground = MeshBuilder()
		trodden_apron(ground, rng, hw, hd)
		ground.to_object(name + "_ground", collection)

	core.to_object(name + "_walls", collection)
	stones.to_object(name + "_stones", collection)
	roof.to_object(name + "_roof", collection)
	collision_box(collection, name + "_body", (0.0, 0.0, wall_height * 0.5), (width, depth, wall_height))


def build_house_a(rng):
	build_house("pch_house_a", rng, 6.0, 5.0, 2.4, 4.0, 0.0,
		["stone_a", "stone_b", "stone_c"], ["thatch_a", "thatch_b", "thatch_c"])


def build_house_b(rng):
	build_house("pch_house_b", rng, 5.6, 4.6, 2.2, 3.7, -1.1,
		["stone_warm", "stone_a", "stone_b"], ["thatch_b", "thatch_a", "thatch_c"], plaster=0.45)


def build_house_c(rng):
	build_house("pch_house_c", rng, 4.8, 4.0, 2.0, 3.4, 0.7,
		["stone_b", "stone_c", "stone_warm"], ["thatch_c", "thatch_b", "thatch_a"], plaster=0.75)


def build_house_d(rng):
	"""Vivienda mayor de dos vanos, con el frente algo girado respecto a la
	plaza. La planta más ancha y la cumbrera más alta rompen la silueta de las
	tres casas base sin inventar una tipología nueva."""
	build_house("pch_house_d", rng, 7.0, 5.4, 2.5, 4.2, 0.4,
		["stone_warm", "stone_b", "stone_a"], ["thatch_c", "thatch_a", "thatch_b"], plaster=1.0)


def build_house_e(rng):
	"""Vivienda menor, casi toda enlucida, para el interior de las canchas."""
	build_house("pch_house_e", rng, 4.4, 3.8, 2.0, 3.3, -0.4,
		["stone_b", "stone_warm", "stone_c"], ["thatch_b", "thatch_c", "thatch_a"], plaster=0.0)


def build_arrabal_house(name, rng, ridge, stone_mats, thatch_mats, plaster):
	"""Casa del arrabal del Cusco (PCH-007, R): la planta de 5,5 × 4 m es la de
	la maqueta, así que colisión, navegación y puertas no cambian."""
	build_house(name, rng, 5.5, 4.0, 2.5, ridge, 0.0, stone_mats, thatch_mats,
		plaster=plaster, apron=False, bundles=(0.12, 0.26), ruffle=0.045)


def build_arrabal_a(rng):
	build_arrabal_house("pch_house_arrabal_a", rng, 4.2, ["stone_a", "stone_b", "stone_c"],
		["thatch_a", "thatch_b", "thatch_c"], 0.0)


def build_arrabal_b(rng):
	build_arrabal_house("pch_house_arrabal_b", rng, 4.0, ["stone_warm", "stone_a", "stone_b"],
		["thatch_b", "thatch_a", "thatch_c"], 0.5)


def build_arrabal_c(rng):
	build_arrabal_house("pch_house_arrabal_c", rng, 4.3, ["stone_b", "stone_c", "stone_warm"],
		["thatch_c", "thatch_b", "thatch_a"], 0.85)


def build_kitchen(rng):
	"""Cocina de patio (PCH-007, R): construcción menor junto a la vivienda."""
	build_house("pch_kitchen", rng, 3.4, 2.8, 1.8, 2.95, 0.0, ["stone_b", "stone_warm", "stone_c"],
		["thatch_c", "thatch_b", "thatch_a"], plaster=0.3, apron=False, bundles=(0.14, 0.3), ruffle=0.045)


def build_kitchen_b(rng):
	"""La misma cocina, casi toda enlucida y con el techo más bajo."""
	build_house("pch_kitchen_b", rng, 3.4, 2.8, 1.8, 2.75, 0.5, ["stone_a", "stone_c", "stone_b"],
		["thatch_a", "thatch_c", "thatch_b"], plaster=0.85, apron=False, bundles=(0.14, 0.3), ruffle=0.045)


def build_sanctuary(rng):
	"""Recinto del santuario del sol (PCH-027, R): piedra y barro ocre con
	techo de ichu. Sin oro en la fachada: el Coricancha es posterior a 1438."""
	build_house("pch_sanctuary", rng, 10.0, 6.0, 2.8, 5.3, 0.0, ["stone_a", "stone_c", "stone_warm"],
		["thatch_a", "thatch_b", "thatch_c"], plaster=0.85, apron=False, bundles=(0.16, 0.34), ruffle=0.04,
		door=(1.1, 0.86, 1.9), plaster_mat="mud_ochre")


def build_far_sanctuary(_rng):
	build_far_house("pch_sanctuary_far", 10.0, 6.0, 2.8, 5.3, "stone_c", ["thatch_a", "thatch_c"], True, "mud_ochre")


def build_far_house(name, width, depth, wall_height, ridge, stone, thatch, plastered, plaster_mat="mud_plaster"):
	"""Silueta de una vivienda para verla de lejos: muros, hastiales, faldones y
	puerta, con las medidas y los colores de la de cerca."""
	builder = MeshBuilder()
	hw, hd = width * 0.5, depth * 0.5
	x_axis, y_axis, z_axis = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
	split = wall_height * 0.35 if plastered else wall_height
	builder.box((0.0, 0.0, split * 0.5), (width, depth, split), stone)
	if plastered:
		builder.box((0.0, 0.0, (split + wall_height) * 0.5), (width, depth, wall_height - split), plaster_mat)
	builder.prism([(0.0, wall_height), (depth, wall_height), (hd, ridge)], width, plaster_mat if plastered else stone,
		(Vector((-hw, -hd, 0.0)), y_axis, z_axis, x_axis))
	builder.box((0.0, hd, 0.78), (0.7, 0.04, 1.5), "wood")
	overhang, thickness, roof_len = 0.55, 0.42, width + 0.8
	angle = math.atan2(ridge - wall_height, hd)
	run = (hd + overhang) / math.cos(angle)
	for side in (-1.0, 1.0):
		rotation = rot_x(-side * angle)
		down = rotation @ Vector((0.0, side, 0.0))
		tiers = 3
		for tier in range(tiers):
			center = Vector((0.0, 0.0, ridge + 0.14 + 0.05 * (tiers - tier))) + down * (run * (tier + 0.5) / tiers)
			builder.box(center, (roof_len, run / tiers + 0.1, thickness), thatch[0], rotation)
	builder.box((0.0, 0.0, ridge + 0.42), (roof_len + 0.1, 0.36, 0.3), thatch[1])
	builder.to_object(name, bpy.context.scene.collection)


def build_far_a(_rng):
	build_far_house("pch_house_arrabal_a_far", 5.5, 4.0, 2.5, 4.2, "stone_a", ["thatch_a", "thatch_c"], False)


def build_far_b(_rng):
	build_far_house("pch_house_arrabal_b_far", 5.5, 4.0, 2.5, 4.0, "stone_warm", ["thatch_b", "thatch_c"], True)


def build_far_c(_rng):
	build_far_house("pch_house_arrabal_c_far", 5.5, 4.0, 2.5, 4.3, "stone_b", ["thatch_c", "thatch_a"], True)


def build_far_kitchen(_rng):
	build_far_house("pch_kitchen_far", 3.4, 2.8, 1.8, 2.95, "stone_b", ["thatch_c", "thatch_a"], True)


def build_far_kitchen_b(_rng):
	build_far_house("pch_kitchen_b_far", 3.4, 2.8, 1.8, 2.75, "stone_a", ["thatch_a", "thatch_c"], True)


def build_store(rng):
	"""Cuarto del almacén del ayllu (PCH-050, R): piedra, puerta baja y paja. Tres
	en fila hacen un depósito, cada uno un escalón más arriba en la ladera."""
	build_house("pch_store", rng, 3.5, 3.6, 1.75, 3.05, 0.0, ["stone_b", "stone_a", "stone_warm"],
		["thatch_b", "thatch_c", "thatch_a"], plaster=0.0, apron=False, bundles=(0.16, 0.34), ruffle=0.045,
		door=(0.8, 0.66, 1.2))


def build_far_store(_rng):
	build_far_house("pch_store_far", 3.5, 3.6, 1.75, 3.05, "stone_b", ["thatch_b", "thatch_c"], False)


def shelter_walls(core, stones, rng, width, depth, wall_height, ridge_height, opening):
	"""Tres muros de pirca y dos machones a los lados de la entrada, con piedra
	por fuera y por dentro."""
	thickness, hw, hd = 0.6, width * 0.5, depth * 0.5
	x_axis, y_axis, z_axis = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
	mats = ["stone_a", "stone_b", "stone_c", "stone_warm"]
	inset = MORTAR_DEPTH
	stub = (width - opening) * 0.5
	slope = (ridge_height - wall_height) / hd

	def run(start, axis, normal, length, height, top_fn):
		"""Un muro: relleno de barro y piedras en las dos caras."""
		outline = [(0.0, 0.0), (length, 0.0), (length, top_fn(length)), (0.0, top_fn(0.0))]
		if height > wall_height:
			outline.insert(3, (length * 0.5, height))
		core.prism(outline, thickness - inset * 2.0, "mud", (start - normal * (thickness - inset), axis, z_axis, normal))
		for face, side in ((start, 1.0), (start - normal * thickness, -1.0)):
			stone_course(stones, rng, length, height, top_fn, (face, axis, z_axis, normal * side), lambda *_: False, mats)

	def flat(_u):
		return wall_height

	def gable(u):
		return ridge_height - abs(u - hd) * slope

	run(Vector((-hw, -hd, 0.0)), x_axis, -y_axis, width, wall_height, flat)
	for side in (-1.0, 1.0):
		run(Vector((side * hw, -hd, 0.0)), y_axis, x_axis * side, depth, ridge_height, gable)
		start = -hw if side < 0.0 else hw - stub
		run(Vector((start, hd, 0.0)), x_axis, y_axis, stub, wall_height, flat)
		# Canto del machón, visto desde la entrada.
		edge = Vector((side * opening * 0.5, hd - thickness, 0.0))
		stone_course(stones, rng, thickness, wall_height, flat, (edge, y_axis, z_axis, x_axis * -side), lambda *_: False, mats)


def build_shelter(rng):
	"""Refugio del paso (PCH-007, R): pirca sin enlucir, techo de ichu y un lado
	abierto. Dentro, suelo de tierra y paja para dormir."""
	width, depth, wall_height, ridge_height, opening = 6.0, 4.6, 2.15, 3.55, 3.2
	core, stones = MeshBuilder(), MeshBuilder()
	shelter_walls(core, stones, rng, width, depth, wall_height, ridge_height, opening)
	core.box((0.0, 0.0, 0.03), (width - 0.9, depth - 0.7, 0.03), "earth_trodden")
	hd = depth * 0.5
	for k, y in enumerate((hd - 0.16, hd - 0.34, hd - 0.5)):
		stones.tube([Vector((-opening * 0.5 - 0.35, y, wall_height + 0.03 + 0.01 * k)),
			Vector((opening * 0.5 + 0.35, y, wall_height + 0.05 - 0.01 * k))], [0.075, 0.065], 7, lambda r: "wood")
	for x in (-0.55, 0.62):
		stones.tube([Vector((x, hd - 0.33, 0.0)), Vector((x * 1.04, hd - 0.3, wall_height))], [0.07, 0.055], 7, lambda r: "wood")
	# Paja extendida contra el fondo.
	for _ in range(170):
		at = Vector((rng.uniform(-2.2, 0.9), rng.uniform(-hd + 0.75, -hd + 1.9), rng.uniform(0.05, 0.14)))
		core.box(at, (rng.uniform(0.25, 0.55), 0.035, 0.02), rng.choice(["thatch_a", "thatch_b", "thatch_c"]),
			rot_z(rng.uniform(0.0, math.pi)) @ rot_x(rng.uniform(-0.2, 0.2)))
	roof = thatch_roof(rng, width, depth, wall_height, ridge_height,
		["thatch_b", "thatch_c", "thatch_a"], (0.16, 0.34), 0.05)
	collection = bpy.context.scene.collection
	core.to_object("pch_shelter_walls", collection)
	stones.to_object("pch_shelter_stones", collection)
	roof.to_object("pch_shelter_roof", collection)


def build_far_shelter(_rng):
	"""La silueta lleva un vano oscuro donde la de cerca está abierta."""
	build_far_house("pch_shelter_far", 6.0, 4.6, 2.15, 3.55, "stone_b", ["thatch_b", "thatch_a"], False)
	dark = MeshBuilder()
	dark.box((0.0, 2.32, 1.05), (3.1, 0.06, 2.1), "wool_dark")
	dark.to_object("pch_shelter_far_gap", bpy.context.scene.collection)


STALL_POSTS = [(-1.45, -0.95), (1.45, -0.95), (-1.45, 0.95), (1.45, 0.95)]


def stall_goods(b, rng, goods, top):
	"""Género del trueque sobre el poyo. Sin moneda ni balanza: no hay fuente."""
	def cloth(x, width, mats):
		strips = 7
		for k in range(strips):
			b.box((x - width * 0.5 + width * (k + 0.5) / strips, -0.62, top + 0.012), (width / strips, 0.72, 0.02), mats[k % len(mats)])

	if goods == "cosecha":
		cloth(-0.75, 1.2, ["wool_cream", "wool_red", "wool_cream", "wool_brown"])
		cloth(0.8, 1.1, ["wool_brown", "wool_ochre", "wool_brown"])
		for _ in range(34):
			spread = rng.random()
			at = Vector((-0.75 + rng.gauss(0.0, 0.2), -0.62 + rng.gauss(0.0, 0.11), top + 0.05 + (1.0 - spread) * 0.09))
			turn = Matrix.Translation(at) @ Matrix.Rotation(rng.uniform(0, math.pi), 4, "Z") @ Matrix.Rotation(math.pi / 2 + rng.uniform(-0.2, 0.2), 4, "Y")
			mat = rng.choice(["maize", "maize", "wool_red", "wool_cream"])
			b.lathe([(0.012, -0.085), (0.026, -0.05), (0.028, 0.02), (0.012, 0.09)], 6, lambda s_, r, m=mat: m, axis_frame=turn, cap_top=True)
		for _ in range(46):
			at = Vector((0.8 + rng.gauss(0.0, 0.18), -0.62 + rng.gauss(0.0, 0.12), 0.0))
			reach = math.hypot(at.x - 0.8, at.y + 0.62)
			at.z = top + 0.04 + max(0.0, 0.16 - reach * 0.5) * rng.random()
			size = rng.uniform(0.028, 0.05)
			b.blob(at, (size * 1.2, size, size * 0.85), rng.choice(["mud_plaster", "quenua_bark", "wool_brown"]), rng, rows=3, segments=5)
	elif goods == "telas":
		stacks = [(-1.1, ["wool_brown", "wool_warp", "wool_red"]), (-0.55, ["wool_grey", "wool_warp", "wool_dark"]),
			(0.0, ["wool_warp", "wool_red", "wool_brown"]), (0.55, ["wool_brown", "wool_grey", "wool_warp"])]
		for x, mats in stacks:
			z = top
			for k in range(rng.randint(3, 5)):
				thick = rng.uniform(0.045, 0.065)
				b.box((x + rng.uniform(-0.02, 0.02), -0.62 + rng.uniform(-0.03, 0.03), z + thick * 0.5), (0.42, 0.5, thick - 0.006), mats[k % 3], Matrix.Rotation(rng.uniform(-0.08, 0.08), 3, "Z"))
				z += thick
		for k in range(9):
			at = Vector((1.05 + (k % 3) * 0.15 - 0.1, -0.78 + (k // 3) * 0.15, top + 0.075))
			b.blob(at, (0.072, 0.072, 0.075), ["wool_warp", "wool_red", "wool_brown", "wool_grey"][k % 4], rng, rows=4, segments=7)
	else:
		profile = [(0.05, 0.0), (0.12, 0.05), (0.17, 0.15), (0.15, 0.25), (0.08, 0.32), (0.075, 0.38), (0.1, 0.42)]
		for x, scale, body in [(-1.1, 1.0, "clay_buff"), (-0.68, 0.8, "ceramic"), (-0.3, 1.1, "clay_buff"), (0.2, 0.75, "ceramic")]:
			frame = Matrix.Translation((x, -0.6, top)) @ Matrix.Scale(scale, 4)
			b.lathe(profile, 12, lambda s_, r, m=body: "clay_red" if r == 2 else ("clay_black" if r == 3 and m == "clay_buff" else m), axis_frame=frame)
			b.lathe([(0.0, 0.4), (0.09, 0.4)], 12, lambda s_, r: "clay_inside", axis_frame=frame, cap_bottom=False)
		for k in range(8):
			x = 0.65 + (k % 4) * 0.2
			y = -0.75 + (k // 4) * 0.25
			b.lathe([(0.035, 0.0), (0.085, 0.045), (0.1, 0.075)], 10, lambda s_, r: "ceramic", axis_frame=Matrix.Translation((x, y, top)))
			b.lathe([(0.0, 0.05), (0.09, 0.07)], 10, lambda s_, r: "clay_inside", axis_frame=Matrix.Translation((x, y, top)), cap_bottom=False)


def build_stall(name, rng, goods):
	"""Puesto de trueque (PCH-027, R de ambiente): cuatro palos, paja y un poyo de
	piedra detrás con el género."""
	collection = bpy.context.scene.collection
	b = MeshBuilder()
	eave, ridge = 2.22, 2.92
	for x, y in STALL_POSTS:
		lean = rng.uniform(-0.04, 0.04)
		b.tube([Vector((x, y, -0.1)), Vector((x + lean, y, 1.0)), Vector((x + lean * 0.5, y, eave + 0.06))], [0.07, 0.062, 0.055], 7, lambda r: "quenua_bark")
	for y in (-0.95, 0.95):
		b.tube([Vector((-1.75, y, eave + 0.03)), Vector((0.0, y, eave + 0.0)), Vector((1.75, y, eave + 0.04))], [0.05, 0.048, 0.045], 6, lambda r: "wood")
	for x in (-1.45, 0.0, 1.45):
		for side in (-1.0, 1.0):
			b.tube([Vector((x, side * 1.25, eave - 0.2)), Vector((x, 0.0, ridge))], [0.04, 0.04], 6, lambda r: "wood")
	for x, y in STALL_POSTS:
		b.box((x, y, eave + 0.02), (0.17, 0.17, 0.1), "rope")
	angle = math.atan2(ridge - eave, 0.95)
	run, tiers, length, thick = 1.24 / math.cos(angle), 4, 3.7, 0.16
	for side in (-1.0, 1.0):
		rotation = rot_x(-side * angle)
		down = rotation @ Vector((0.0, side, 0.0))
		normal = rotation @ Vector((0.0, 0.0, 1.0))
		for tier in range(tiers):
			x = -length * 0.5
			while x < length * 0.5 - 0.04:
				wide = min(rng.uniform(0.1, 0.24), length * 0.5 - x)
				last = tier == tiers - 1
				reach = rng.uniform(0.06, 0.26) if last else rng.uniform(0.02, 0.12)
				t0, t1 = run * tier / tiers, run * (tier + 1) / tiers + reach
				at = Vector((x + wide * 0.5, 0.0, ridge + thick * 0.6)) + down * ((t0 + t1) * 0.5) + normal * ((tiers - tier) * 0.03 + rng.uniform(-0.02, 0.02))
				mat = rng.choice(["thatch_a", "thatch_a", "thatch_b", "thatch_c"])
				b.box(at, (wide + 0.02, t1 - t0, thick * (0.6 if last else 1.0)), mat, rotation @ Matrix.Rotation(rng.uniform(-0.05, 0.05), 3, "Z"))
				x += wide
	b.lathe([(0.1, -length * 0.5 - 0.04), (0.13, 0.0), (0.1, length * 0.5 + 0.04)], 8, lambda s_, r: "thatch_c",
		axis_frame=Matrix.Translation((0.0, 0.0, ridge + 0.2)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), cap_top=True)
	# Poyo: dos hiladas y una losa partida.
	for row in range(2):
		x = -1.42
		while x < 1.36:
			wide = min(rng.uniform(0.24, 0.46), 1.42 - x)
			for y in (-0.88, -0.38):
				b.blob(Vector((x + wide * 0.5, y, 0.08 + row * 0.16)), (wide * 0.56, 0.14, 0.11), rng.choice(["stone_a", "stone_b", "stone_warm"]), rng, rows=3, segments=6)
			x += wide
	b.box((0.0, -0.62, 0.16), (2.7, 0.5, 0.32), "mud")
	x = -1.45
	for wide in (0.92, 1.1, 0.88):
		b.box((x + wide * 0.5, -0.62, 0.365), (wide - 0.02, 0.84, 0.07), rng.choice(["stone_c", "stone_a"]))
		x += wide
	stall_goods(b, rng, goods, 0.4)
	b.to_object(name, collection)


def build_stall_a(rng):
	build_stall("pch_stall_a", rng, "cosecha")


def build_stall_b(rng):
	build_stall("pch_stall_b", rng, "telas")


def build_stall_c(rng):
	build_stall("pch_stall_c", rng, "ollas")


def build_far_stall(_rng):
	b = MeshBuilder()
	for x, y in STALL_POSTS:
		b.box((x, y, 1.1), (0.12, 0.12, 2.2), "quenua_bark")
	b.box((0.0, -0.62, 0.2), (2.9, 0.84, 0.4), "stone_a")
	angle = math.atan2(0.7, 0.95)
	run = 1.24 / math.cos(angle)
	for side in (-1.0, 1.0):
		rotation = rot_x(-side * angle)
		down = rotation @ Vector((0.0, side, 0.0))
		b.box(Vector((0.0, 0.0, 3.05)) + down * (run * 0.55), (3.7, run * 1.1, 0.2), "thatch_a", rotation)
	b.to_object("pch_stall_far", bpy.context.scene.collection)


def build_sacks(rng):
	"""Tres costales de lana con maíz (PCH-051, R): ocupan lo que ocupaba el bulto."""
	b = MeshBuilder()
	for x, y, turn, tall, mats in [(-0.27, 0.04, 0.2, 0.86, ("wool_warp", "wool_brown")), (0.28, 0.02, -0.3, 0.8, ("wool_grey", "wool_dark")),
			(0.02, -0.24, 0.9, 0.62, ("wool_warp", "wool_brown"))]:
		frame = Matrix.Translation((x, y, 0.0)) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(rng.uniform(-0.07, 0.07), 4, "X")
		profile = [(0.17, 0.0), (0.25, 0.07), (0.27, 0.25), (0.255, 0.5), (0.2, 0.7), (0.09, 0.8), (0.07, 0.84), (0.13, 0.95), (0.12, 1.0)]
		profile = [(r, z * tall) for r, z in profile]
		b.lathe(profile, 21, lambda s_, r, m=mats: "rope" if r == 5 else (m[1] if s_ % 7 in (0, 2) else m[0]), axis_frame=frame, cap_top=True,
			radial_fn=lambda s_, r: 1.0 + 0.05 * math.sin(s_ * 1.7 + r * 2.1))
	b.to_object("pch_prop_sacks", bpy.context.scene.collection, smooth=True)


def build_rack(rng):
	"""Tendedero del taller (PCH-010, R): dos palos y un travesaño con madejas y
	una tela. El centro queda libre: ahí cuelga la manta de la misión."""
	b = MeshBuilder()
	for x in (-1.5, 1.5):
		b.tube([Vector((x, 0.0, -0.35)), Vector((x + rng.uniform(-0.03, 0.03), 0.0, 1.62))], [0.06, 0.05], 7, lambda r: "quenua_bark")
	b.tube([Vector((-1.75, 0.0, 1.5)), Vector((0.0, 0.0, 1.47)), Vector((1.75, 0.0, 1.5))], [0.04, 0.038, 0.036], 7, lambda r: "wood")
	for x in (-1.5, 1.5):
		b.box((x, 0.0, 1.49), (0.15, 0.15, 0.09), "rope")
	mats = ["wool_brown", "wool_warp", "wool_brown", "wool_red", "wool_brown", "wool_warp", "wool_brown"]
	for k, mat in enumerate(mats):
		for side, drop in ((-1.0, 0.75), (1.0, 0.6)):
			b.box((-1.27 + k * 0.105, side * 0.05, 1.52 - drop * 0.5), (0.105, 0.018, drop), mat)
		b.box((-1.27 + k * 0.105, 0.0, 1.525), (0.105, 0.11, 0.018), mat)
	for k, mat in enumerate(["wool_brown", "wool_warp", "wool_grey", "wool_red"]):
		x = 0.66 + k * 0.2
		drop = rng.uniform(0.42, 0.58)
		loop = [Vector((x, 0.045, 1.52)), Vector((x + 0.02, 0.07, 1.5 - drop * 0.6)), Vector((x, 0.0, 1.5 - drop)), Vector((x - 0.02, -0.07, 1.5 - drop * 0.6)), Vector((x, -0.045, 1.52))]
		b.tube(loop, [0.035, 0.045, 0.05, 0.045, 0.035], 7, lambda r, m=mat: m)
	b.to_object("pch_prop_rack", bpy.context.scene.collection)


def build_room(rng):
	"""Sala por dentro (PCH-007, R): muros de piedra enlucidos de barro, suelo
	apisonado y el techo de paja visto desde abajo. Mide por dentro lo mismo que
	la sala jugable: 7,7 × 5,7 m, con la puerta en −Y (la +Z de Godot)."""
	hw, hd, wall, ridge = 3.85, 2.85, 2.7, 4.3
	collection = bpy.context.scene.collection
	core = MeshBuilder()
	stones = MeshBuilder()
	x_axis, y_axis, z_axis = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
	slope = (ridge - wall) / hd
	mats = ["stone_a", "stone_warm", "stone_b"]

	def flat(_u):
		return wall

	def gable(u):
		return ridge - abs(u - hd) * slope

	def no_skip(*_args):
		return False

	def door_skip(u0, u1, v0, _v1):
		return v0 < 2.12 and u1 > hw - 0.76 and u0 < hw + 0.76

	faces = [
		(hw * 2, wall, flat, (Vector((-hw, hd, 0.0)), x_axis, z_axis, -y_axis), no_skip),
		(hw * 2, wall, flat, (Vector((-hw, -hd, 0.0)), x_axis, z_axis, y_axis), door_skip),
		(hd * 2, ridge, gable, (Vector((-hw, -hd, 0.0)), y_axis, z_axis, x_axis), no_skip),
		(hd * 2, ridge, gable, (Vector((hw, -hd, 0.0)), y_axis, z_axis, -x_axis), no_skip),
	]
	for length, height, top_fn, frame, skip in faces:
		waves = [(rng.uniform(0.8, 2.2), rng.uniform(1.0, 2.4), rng.uniform(0.0, 6.3)) for _ in range(4)]

		def plastered(u, v, waves=waves):
			value = sum(math.sin(u * a_ + v * b_ + c_) for a_, b_, c_ in waves) / len(waves)
			return v > 0.42 + 0.14 * math.sin(u * 2.3) and value < 0.42

		stone_course(stones, rng, length, height, top_fn, frame, skip, mats, plastered)
		plaster_cells(core, length, height, top_fn, frame, skip, plastered, cell=0.14)
		# Barro del fondo, detrás de las piedras.
		origin, axis_u, axis_v, normal = frame
		back = origin - normal * 0.02
		if skip is door_skip:
			outline = [(0.0, 0.0), (hw - 0.72, 0.0), (hw - 0.72, 2.1), (hw + 0.72, 2.1), (hw + 0.72, 0.0), (length, 0.0), (length, wall), (0.0, wall)]
		elif top_fn is gable:
			outline = [(0.0, 0.0), (length, 0.0), (length, wall), (hd, ridge), (0.0, wall)]
		else:
			outline = [(0.0, 0.0), (length, 0.0), (length, wall), (0.0, wall)]
		core.prism(outline, 0.01, "mud", (back, axis_u, axis_v, normal))
	# Suelo en losetas de tono algo distinto: tierra pisada, no una lámina.
	for i in range(14):
		for j in range(10):
			core.box((-hw + (i + 0.5) * 0.55, -hd + (j + 0.5) * 0.57, -0.02), (0.56, 0.58, 0.05), "earth_trodden")
	roof = MeshBuilder()
	angle = math.atan2(ridge - wall, hd)
	run = (hd + 0.12) / math.cos(angle)
	for side in (-1.0, 1.0):
		rotation = rot_x(-side * angle)
		down = rotation @ Vector((0.0, side, 0.0))
		normal = rotation @ Vector((0.0, 0.0, 1.0))
		x = -hw - 0.1
		while x < hw + 0.05:
			wide = rng.uniform(0.08, 0.2)
			mid = Vector((x + wide * 0.5, 0.0, ridge + 0.13)) + down * (run * 0.5) + normal * rng.uniform(-0.03, 0.03)
			roof.box(mid, (wide + 0.02, run + 0.1, 0.1), rng.choice(["thatch_c", "thatch_c", "thatch_b", "mud_dark"]), rotation)
			x += wide
		for k in range(7):
			at = Vector((-3.6 + k * 1.2, 0.0, ridge - 0.02))
			roof.tube([at, at + down * run], [0.055, 0.06], 7, lambda r: "wood")
		for k in range(1, 7):
			at = Vector((0.0, 0.0, ridge + 0.05)) + down * (run * k / 7.0)
			roof.tube([at - x_axis * (hw + 0.05), at + x_axis * (hw + 0.05)], [0.03, 0.028], 5, lambda r: "quenua_peel")
	roof.tube([Vector((-hw, 0.0, ridge - 0.08)), Vector((hw, 0.0, ridge - 0.08))], [0.09, 0.085], 8, lambda r: "wood")
	for x in (-1.9, 1.9):
		roof.tube([Vector((x, -hd, wall - 0.05)), Vector((x, hd, wall - 0.05))], [0.085, 0.08], 8, lambda r: "wood")
	# Dintel de la puerta.
	stones.tube([Vector((-1.05, -hd + 0.03, 2.2)), Vector((1.05, -hd + 0.03, 2.21))], [0.09, 0.085], 7, lambda r: "wood")
	core.to_object("pch_room_walls", collection)
	stones.to_object("pch_room_stones", collection)
	roof.to_object("pch_room_roof", collection)


def stone_ring(b, rng, width, depth, height, rows):
	"""Contorno de piedras en hiladas alrededor de un rectángulo centrado."""
	hx, hy = width * 0.5, depth * 0.5
	for row in range(rows):
		z = height * (row + 0.5) / rows
		for start, axis, length in [((-hx, -hy), (1, 0), width), ((hx, -hy), (0, 1), depth), ((hx, hy), (-1, 0), width), ((-hx, hy), (0, -1), depth)]:
			t = 0.0
			while t < length - 0.05:
				wide = min(rng.uniform(0.2, 0.42), length - t)
				at = Vector((start[0] + axis[0] * (t + wide * 0.5), start[1] + axis[1] * (t + wide * 0.5), z))
				size = (wide * 0.56, 0.12) if axis[0] else (0.12, wide * 0.56)
				b.blob(at, (size[0], size[1], height / rows * 0.6), rng.choice(["stone_a", "stone_b", "stone_warm", "stone_c"]), rng, rows=4, segments=8)
				t += wide


def cloth_slab(b, rng, center, size, mats, layers=1):
	"""Tela doblada: capas finas con franjas a lo largo de X."""
	cx, cy, cz = center
	sx, sy, sz = size
	for layer in range(layers):
		z = cz + sz * (layer + 0.5) / layers
		dx, dy = rng.uniform(-0.02, 0.02), rng.uniform(-0.02, 0.02)
		strips = 9
		for k in range(strips):
			lift = 0.006 * math.sin(k * 1.9 + layer)
			b.box((cx + dx + sx * ((k + 0.5) / strips - 0.5), cy + dy, z + lift), (sx / strips + 0.002, sy, sz / layers * 0.92), mats[(k + layer) % len(mats)])


def build_bed(name, rng, mats):
	"""Lecho (PCH-041): poyo de piedra de 0,32 m, estera de totora y manta."""
	b = MeshBuilder()
	stone_ring(b, rng, 1.98, 1.78, 0.3, 2)
	b.box((0.0, 0.0, 0.15), (1.95, 1.75, 0.3), "mud_plaster")
	for k in range(22):
		b.box((-0.96 + (k + 0.5) * 0.0873, 0.0, 0.335 + 0.006 * (k % 2)), (0.084, 1.76, 0.06), "thatch_a" if k % 3 else "thatch_b")
	# En Godot la manta queda en +Z y el lienzo de la cabecera, en −Z.
	cloth_slab(b, rng, (0.0, -0.5, 0.37), (1.86, 0.72, 0.12), mats, 2)
	cloth_slab(b, rng, (-0.65, 0.6, 0.37), (0.5, 0.36, 0.15), [mats[0], "wool_warp"], 3)
	b.to_object(name, bpy.context.scene.collection)


def build_bed_home(rng):
	build_bed("pch_bed_home", rng, ["wool_brown", "wool_brown", "wool_warp", "wool_brown", "wool_red"])


def build_bed_fine(rng):
	build_bed("pch_bed_fine", rng, ["wool_red", "wool_warp", "wool_dark", "wool_warp"])


def build_pot(rng):
	"""Olla de cocina tiznada (PCH-019, R)."""
	b = MeshBuilder()
	profile = [(0.06, 0.0), (0.15, 0.05), (0.2, 0.14), (0.19, 0.22), (0.13, 0.28), (0.135, 0.31), (0.16, 0.34)]
	b.lathe(profile, 16, lambda s_, r: "clay_black" if r < 2 else "ceramic")
	b.lathe([(0.0, 0.29), (0.13, 0.29)], 16, lambda s_, r: "chicha", cap_bottom=False)
	for side in (-1.0, 1.0):
		b.tube([Vector((side * 0.17, 0.0, 0.25)), Vector((side * 0.24, 0.0, 0.21)), Vector((side * 0.19, 0.0, 0.15))], [0.018] * 3, 6, lambda r: "ceramic")
	b.to_object("pch_prop_pot", bpy.context.scene.collection, smooth=True)


def build_hearth(rng):
	"""Fogón (PCH-007, R): barro y piedra con la boca abierta y brasas."""
	b = MeshBuilder()
	stone_ring(b, rng, 1.0, 1.0, 0.26, 1)
	b.box((0.0, 0.0, 0.07), (0.95, 0.95, 0.14), "mud_dark")
	for angle in (0.5, 2.6, 4.7):
		b.blob(Vector((math.cos(angle) * 0.22, math.sin(angle) * 0.22, 0.22)), (0.1, 0.1, 0.12), "stone_b", rng, rows=4, segments=7)
	for k in range(5):
		angle = k * 1.3 + 0.2
		tip = Vector((math.cos(angle) * 0.42, math.sin(angle) * 0.42, 0.24))
		b.tube([Vector((math.cos(angle) * 0.05, math.sin(angle) * 0.05, 0.17)), tip], [0.03, 0.035], 6, lambda r: "quenua_bark")
	b.to_object("pch_prop_hearth", bpy.context.scene.collection)


def build_folded(rng):
	"""Pila de mantas y lienzos doblados (PCH-010, R)."""
	b = MeshBuilder()
	z = 0.0
	for mats in (["wool_brown", "wool_warp"], ["wool_warp", "wool_warp", "wool_red"], ["wool_grey", "wool_dark"], ["wool_brown", "wool_red", "wool_warp"]):
		tall = rng.uniform(0.1, 0.14)
		cloth_slab(b, rng, (0.0, 0.0, z), (0.7, 0.58, tall), mats, 2)
		z += tall
	b.to_object("pch_prop_folded", bpy.context.scene.collection)


def build_bench(rng):
	"""Poyo de piedra y barro con una manta: asiento, no mueble de patas."""
	b = MeshBuilder()
	stone_ring(b, rng, 1.7, 0.36, 0.38, 2)
	b.box((0.0, 0.0, 0.2), (1.72, 0.42, 0.4), "mud_plaster")
	cloth_slab(b, rng, (0.25, 0.0, 0.4), (0.95, 0.46, 0.04), ["wool_brown", "wool_warp", "wool_grey"], 1)
	b.to_object("pch_prop_bench", bpy.context.scene.collection)


def build_mat_open(rng):
	"""Estera extendida con su manta: donde duerme la hermana."""
	b = MeshBuilder()
	for k in range(18):
		b.box((-0.8 + (k + 0.5) * 0.089, 0.0, 0.02 + 0.005 * (k % 2)), (0.086, 0.8, 0.035), "thatch_a" if k % 3 else "thatch_b")
	cloth_slab(b, rng, (0.2, 0.0, 0.045), (1.05, 0.74, 0.07), ["wool_ochre", "wool_brown", "wool_warp", "wool_brown"], 1)
	b.to_object("pch_prop_mat_open", bpy.context.scene.collection)


def build_mat_rolled(rng):
	"""La misma estera, enrollada y atada."""
	b = MeshBuilder()
	frame = Matrix.Translation((0.0, 0.0, 0.13)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
	b.lathe([(0.12, -0.4), (0.128, 0.0), (0.12, 0.4)], 14, lambda s_, r: "thatch_a" if s_ % 3 else "thatch_b", axis_frame=frame, cap_top=True)
	for x in (-0.24, 0.24):
		loop = [Vector((x, math.cos(2 * math.pi * i / 12) * 0.13, 0.13 + math.sin(2 * math.pi * i / 12) * 0.13)) for i in range(13)]
		b.tube(loop, [0.012] * 13, 5, lambda r: "rope")
	b.to_object("pch_prop_mat_rolled", bpy.context.scene.collection)


def build_blanket(rng):
	"""La manta terminada de la misión, colgada: 0,9 × 0,8 m, centrada."""
	b = MeshBuilder()
	mats = ["wool_brown", "wool_warp", "wool_red", "wool_warp", "wool_brown", "wool_ochre", "wool_brown", "wool_warp", "wool_red", "wool_warp", "wool_brown"]
	wide = 0.9 / len(mats)
	for k, mat in enumerate(mats):
		sway = 0.012 * math.sin(k * 1.3)
		b.box((-0.45 + (k + 0.5) * wide, sway, 0.0), (wide + 0.001, 0.025, 0.8), mat)
		b.box((-0.45 + (k + 0.5) * wide, sway, -0.43), (0.012, 0.012, 0.07), "wool_warp")
	b.to_object("pch_prop_blanket", bpy.context.scene.collection)


def build_bundle(rng):
	"""Atado de quien se va: manta anudada con lo de la casa dentro (R)."""
	b = MeshBuilder()
	profile = [(0.2, 0.0), (0.34, 0.08), (0.36, 0.2), (0.28, 0.34), (0.12, 0.42), (0.06, 0.45)]
	b.lathe(profile, 18, lambda s_, r: "wool_red" if s_ % 6 == 0 else ("wool_warp" if s_ % 6 in (2, 4) else "wool_brown"), radial_fn=lambda s_, r: 1.0 + 0.07 * math.sin(s_ * 1.05 + r))
	for side in (-1.0, 1.0):
		b.tube([Vector((0.0, 0.0, 0.43)), Vector((side * 0.1, 0.04, 0.52)), Vector((side * 0.2, 0.06, 0.46))], [0.05, 0.045, 0.015], 7, lambda r: "wool_brown")
	b.to_object("pch_prop_bundle", bpy.context.scene.collection, smooth=True)


def build_wool(rng):
	"""Cesta de lana en vellones."""
	b = MeshBuilder()
	b.lathe([(0.24, 0.0), (0.32, 0.12), (0.35, 0.28), (0.36, 0.32)], 18, lambda s_, r: "thatch_b" if (s_ + r) % 2 else "thatch_c")
	for _ in range(16):
		angle, reach = rng.uniform(0, 2 * math.pi), rng.uniform(0.0, 0.22)
		b.blob(Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.36 + (0.22 - reach) * 0.7)), (0.13, 0.12, 0.1), rng.choice(["wool_cream", "wool_warp", "wool_warp", "wool_brown"]), rng, rows=5, segments=8)
	b.to_object("pch_prop_wool", bpy.context.scene.collection)


def build_basket(rng):
	"""Cesta vacía donde se deja el encargo."""
	b = MeshBuilder()
	b.lathe([(0.24, 0.0), (0.31, 0.1), (0.34, 0.24), (0.35, 0.3)], 20, lambda s_, r: "thatch_b" if (s_ + r) % 2 else "thatch_c")
	b.lathe([(0.0, 0.05), (0.3, 0.07), (0.335, 0.3)], 20, lambda s_, r: "mud_dark" if r == 0 else "thatch_c", cap_bottom=False, axis_frame=Matrix.Diagonal((1.0, -1.0, 1.0, 1.0)))
	b.tube([Vector((math.cos(2 * math.pi * i / 20) * 0.345, math.sin(2 * math.pi * i / 20) * 0.345, 0.305)) for i in range(21)], [0.018] * 21, 5, lambda r: "thatch_a")
	b.to_object("pch_prop_basket", bpy.context.scene.collection)


def build_grain(rng):
	"""Costal pequeño de grano, abierto."""
	b = MeshBuilder()
	b.lathe([(0.15, 0.0), (0.22, 0.06), (0.23, 0.2), (0.2, 0.36), (0.215, 0.42)], 18, lambda s_, r: "wool_brown" if s_ % 6 in (0, 1) else "wool_warp", radial_fn=lambda s_, r: 1.0 + 0.04 * math.sin(s_ * 1.7 + r))
	b.lathe([(0.0, 0.42), (0.12, 0.4), (0.205, 0.37)], 18, lambda s_, r: "maize", axis_frame=Matrix.Diagonal((1.0, -1.0, 1.0, 1.0)), cap_bottom=False)
	b.to_object("pch_prop_grain", bpy.context.scene.collection, smooth=True)


def rubble(b, rng, half_x, half_y, height, count):
	for _ in range(count):
		x, y = rng.uniform(-1, 1), rng.uniform(-1, 1)
		high = max(0.0, 1.0 - max(abs(x), abs(y)) ** 1.5) * height
		size = rng.uniform(0.12, 0.22)
		z = rng.uniform(0.3, 1.0) * high
		b.blob(Vector((x * half_x, y * half_y, max(z, size * 0.45))), (size * 1.25, size, size * 0.8), rng.choice(["stone_a", "stone_b", "stone_warm", "stone_c"]), rng, rows=4, segments=7)


def build_rubble(rng):
	b = MeshBuilder()
	rubble(b, rng, 0.4, 0.34, 0.42, 26)
	b.to_object("pch_prop_rubble", bpy.context.scene.collection)


def build_rubble_long(rng):
	"""Piedra acopiada ante una casa que se cierra: 2 × 0,9 m."""
	b = MeshBuilder()
	rubble(b, rng, 0.85, 0.35, 0.75, 60)
	b.to_object("pch_prop_rubble_long", bpy.context.scene.collection)


def build_sealed(rng):
	"""Puerta tapiada con piedra en seco: 1,4 × 1,7 m, delante de la casa."""
	b = MeshBuilder()
	b.box((0.0, 0.0, 0.8), (1.2, 0.5, 1.6), "mud_dark")
	x_axis, z_axis = Vector((1, 0, 0)), Vector((0, 0, 1))
	for y in (-1.0, 1.0):
		stone_course(b, rng, 1.36, 1.7, lambda u: 1.7, (Vector((-0.68, y * 0.32, 0.0)), x_axis, z_axis, Vector((0, y, 0))), lambda *_a: False, ["stone_a", "stone_b", "stone_c"])
	for x in (-1.0, 1.0):
		stone_course(b, rng, 0.64, 1.7, lambda u: 1.7, (Vector((x * 0.66, -0.32, 0.0)), Vector((0, 1, 0)), z_axis, Vector((x, 0, 0))), lambda *_a: False, ["stone_a", "stone_b", "stone_c"])
	b.box((0.0, 0.0, 1.62), (1.3, 0.62, 0.1), "stone_b")
	b.to_object("pch_prop_sealed", bpy.context.scene.collection)


def build_basin(rng):
	"""Pila de agua del arrabal (R): anillo de piedra con agua hasta el borde."""
	b = MeshBuilder()
	for row in range(2):
		count = 13
		for k in range(count):
			angle = 2 * math.pi * (k + 0.5 * row) / count
			at = Vector((math.cos(angle) * 0.56, math.sin(angle) * 0.56, 0.12 + row * 0.24))
			b.blob(at, (0.16, 0.16, 0.15), rng.choice(["stone_a", "stone_b", "stone_warm", "stone_c"]), rng, rows=4, segments=8)
	b.lathe([(0.5, -0.4), (0.5, 0.36)], 16, lambda s_, r: "mud_dark")
	b.lathe([(0.0, 0.33), (0.52, 0.33)], 16, lambda s_, r: "water", cap_bottom=False, axis_frame=Matrix.Diagonal((1.0, -1.0, 1.0, 1.0)))
	b.to_object("pch_basin", bpy.context.scene.collection)


def pit_mound(b, rng, crest):
	"""Tierra sacada alrededor del hoyo. El terreno no se puede cavar: el hondo
	queda entre el borde y el suelo. El juego lo inclina con la ladera."""
	rings = [(2.75, -0.3), (2.45, -0.02), (2.1, crest * 0.62), (1.75, crest), (1.55, crest * 0.88), (1.3, 0.16), (1.0, 0.03), (0.0, 0.02)]
	mats = ["earth_trodden", "earth_trodden", "earth_trodden", "earth_trodden", "mud_dark", "clay_inside", "clay_inside"]
	b.lathe(rings, 40, lambda s_, r: mats[min(r, 6)], cap_bottom=False,
		radial_fn=lambda s_, r: 1.0 + (0.05 * math.sin(s_ * 2 * math.pi * 3 / 40 + r * 0.4) + 0.03 * math.sin(s_ * 2 * math.pi * 7 / 40 + r)) * (1.0 if r < 6 else 0.0))


def build_pit_open(rng):
	"""Hoyo abierto con piedras en el fondo (PCH-039: «grandes hoyos llenos de piedra»)."""
	b = MeshBuilder()
	pit_mound(b, rng, 0.55)
	for _ in range(24):
		angle, reach = rng.uniform(0, 2 * math.pi), rng.uniform(0.0, 0.85)
		size = rng.uniform(0.09, 0.17)
		b.blob(Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.05 + size * 0.5)), (size * 1.2, size, size * 0.8), rng.choice(["stone_a", "stone_b"]), rng, rows=3, segments=6)
	for _ in range(16):
		angle, reach = rng.uniform(0, 2 * math.pi), rng.uniform(1.65, 2.15)
		size = rng.uniform(0.1, 0.2)
		b.blob(Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.47 - (reach - 1.65) * 0.5)), (size * 1.2, size, size * 0.75), rng.choice(["stone_a", "stone_b", "stone_warm"]), rng, rows=3, segments=6)
	b.to_object("pch_pit_open", bpy.context.scene.collection, smooth=True)


def build_pit_covered(rng):
	"""Hoyo tapado con ramas y paja, y púas de palma alrededor (PCH-039, R)."""
	b = MeshBuilder()
	pit_mound(b, rng, 0.3)
	for layer, turn in ((0, 0.0), (1, 1.35)):
		for k in range(13):
			offset = -1.5 + k * 0.25 + rng.uniform(-0.06, 0.06)
			half = math.sqrt(max(0.3, 1.95 ** 2 - offset ** 2)) + rng.uniform(-0.1, 0.15)
			direction = Vector((math.cos(turn), math.sin(turn), 0.0))
			across = Vector((-direction.y, direction.x, 0.0))
			z = 0.34 + layer * 0.06
			ends = [across * offset - direction * half, across * (offset + rng.uniform(-0.1, 0.1)), across * offset + direction * half]
			b.tube([Vector((p.x, p.y, z + (0.03 if i == 1 else 0.0))) for i, p in enumerate(ends)], [0.045, 0.04, 0.025], 6, lambda r: "quenua_bark")
	for _ in range(80):
		angle, reach = rng.uniform(0, 2 * math.pi), 1.6 * math.sqrt(rng.random())
		at = Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.45 + rng.uniform(-0.02, 0.03)))
		b.box(at, (rng.uniform(0.35, 0.65), rng.uniform(0.08, 0.16), 0.03), rng.choice(["thatch_b", "thatch_c", "ichu_base"]), Matrix.Rotation(rng.uniform(0, math.pi), 3, "Z") @ Matrix.Rotation(rng.uniform(-0.12, 0.12), 3, "X"))
	for k in range(15):
		angle = 2 * math.pi * k / 15 + rng.uniform(-0.1, 0.1)
		out = Vector((math.cos(angle), math.sin(angle), 0.0))
		foot = out * 1.95 + Vector((0.0, 0.0, 0.05))
		b.tube([foot, foot + out * 0.32 + Vector((0.0, 0.0, rng.uniform(0.55, 0.8)))], [0.04, 0.004], 6, lambda r: "wood_light")
	b.to_object("pch_pit_covered", bpy.context.scene.collection, smooth=True)


def build_pit_sunk(rng):
	"""Hoyo tras la batalla: la tapa cedió y las ramas, la paja y las púas quedaron
	rotas dentro o tiradas en el borde (PCH-039, R)."""
	b = MeshBuilder()
	pit_mound(b, rng, 0.34)
	for _ in range(20):
		angle, reach = rng.uniform(0, 2 * math.pi), rng.uniform(0.0, 0.9)
		size = rng.uniform(0.09, 0.17)
		b.blob(Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.05 + size * 0.5)), (size * 1.2, size, size * 0.8), rng.choice(["stone_a", "stone_b"]), rng, rows=3, segments=6)
	for k in range(11):
		angle = 2 * math.pi * k / 11 + rng.uniform(-0.25, 0.25)
		out = Vector((math.cos(angle), math.sin(angle), 0.0))
		side = Vector((-out.y, out.x, 0.0)) * rng.uniform(-0.45, 0.45)
		rim = out * rng.uniform(1.6, 2.0) + Vector((0.0, 0.0, 0.4))
		tip = out * rng.uniform(0.25, 0.8) + side + Vector((0.0, 0.0, rng.uniform(0.1, 0.2)))
		b.tube([rim, (rim + tip) * 0.5 + Vector((0.0, 0.0, 0.03)), tip], [0.045, 0.04, 0.025], 6, lambda r: "quenua_bark")
	for _ in range(46):
		angle, reach = rng.uniform(0, 2 * math.pi), 1.15 * math.sqrt(rng.random())
		at = Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.13 + reach * 0.09 + rng.uniform(0.0, 0.05)))
		b.box(at, (rng.uniform(0.3, 0.6), rng.uniform(0.08, 0.16), 0.03), rng.choice(["thatch_b", "thatch_c", "ichu_base"]), Matrix.Rotation(rng.uniform(0, math.pi), 3, "Z") @ Matrix.Rotation(rng.uniform(-0.35, 0.35), 3, "X"))
	for k in range(12):
		angle = 2 * math.pi * k / 12 + rng.uniform(-0.1, 0.1)
		out = Vector((math.cos(angle), math.sin(angle), 0.0))
		foot = out * 1.95 + Vector((0.0, 0.0, 0.1))
		if k % 3 == 0:
			b.tube([foot, foot + out * 0.32 + Vector((0.0, 0.0, rng.uniform(0.5, 0.7)))], [0.04, 0.004], 6, lambda r: "wood_light")
		else:
			lean = Vector((-out.y, out.x, 0.0)) * rng.uniform(-0.6, 0.6) + out * 0.35
			b.tube([foot + Vector((0.0, 0.0, 0.12)), foot + lean + Vector((0.0, 0.0, 0.02))], [0.04, 0.004], 6, lambda r: "wood_light")
	b.to_object("pch_pit_sunk", bpy.context.scene.collection, smooth=True)


def build_potato(rng):
	"""Mata de papa: hojas anchas a ras del surco."""
	builder = MeshBuilder(double_sided=True)
	for _ in range(13):
		heading = rng.uniform(0.0, 2.0 * math.pi)
		out = Vector((math.cos(heading), math.sin(heading), 0.0))
		side = Vector((-out.y, out.x, 0.0))
		reach, lift = rng.uniform(0.12, 0.27), rng.uniform(0.1, 0.3)
		wide = rng.uniform(0.045, 0.075)
		middle = out * reach * 0.6 + Vector((0.0, 0.0, lift))
		tip = out * reach + Vector((0.0, 0.0, lift * 0.75))
		mat = "crop_leaf" if rng.random() < 0.6 else "crop_leaf_light"
		builder.face([out * 0.02, middle - side * wide, tip, middle + side * wide], mat)
	builder.to_object("potato", bpy.context.scene.collection)


def build_quinoa(rng):
	"""Mata de quinua: tallos altos con hojas y panoja ocre o rojiza."""
	builder = MeshBuilder(double_sided=True)
	for _ in range(3):
		lean = Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), 0.0))
		height = rng.uniform(0.75, 1.1)
		root = lean * 0.4
		top = root + lean + Vector((0.0, 0.0, height))
		builder.tube([root, top], [0.012, 0.008], 3, lambda r: "crop_leaf_light")
		for k in range(6):
			t = 0.2 + 0.1 * k
			heading = rng.uniform(0.0, 2.0 * math.pi)
			out = Vector((math.cos(heading), math.sin(heading), 0.0))
			side = Vector((-out.y, out.x, 0.0)) * 0.035
			at = root.lerp(top, t)
			tip = at + out * rng.uniform(0.1, 0.17) + Vector((0.0, 0.0, 0.03))
			middle = at.lerp(tip, 0.55) + Vector((0.0, 0.0, 0.03))
			builder.face([at, middle - side, tip, middle + side], "crop_leaf")
		tint = rng.choice(["quinoa_ochre", "quinoa_ochre", "quinoa_red"])
		for step in range(3):
			at = top + lean * 0.3 * step + Vector((0.0, 0.0, 0.07 * step - 0.05))
			builder.blob(at, (0.045 - 0.01 * step, 0.04 - 0.008 * step, 0.075), tint, rng, rows=3, segments=5)
	builder.to_object("quinoa", bpy.context.scene.collection)


def build_pedestal(rng):
	"""Poyo de pirca de 0,6 × 0,6 × 0,8 m con una losa tosca encima, donde se
	dejan el quero y el pututu (sustituye a la caja del bloqueo)."""
	collection = bpy.context.scene.collection
	side, height, slab = 0.6, 0.72, 0.08
	half = side * 0.5
	core = MeshBuilder()
	stones = MeshBuilder()
	core.box((0.0, 0.0, height * 0.5), (side - 2 * MORTAR_DEPTH, side - 2 * MORTAR_DEPTH, height), "mud")
	x_axis, y_axis, z_axis = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
	frames = [
		(Vector((-half, half, 0.0)), x_axis, z_axis, y_axis),
		(Vector((half, -half, 0.0)), -x_axis, z_axis, -y_axis),
		(Vector((half, half, 0.0)), -y_axis, z_axis, x_axis),
		(Vector((-half, -half, 0.0)), y_axis, z_axis, -x_axis),
	]
	for frame in frames:
		stone_course(stones, rng, side, height, lambda _u: height, frame, lambda *a: False, ["stone_a", "stone_b", "stone_c"])
	outline = []
	for k in range(10):
		angle = 2.0 * math.pi * k / 10
		c, s_ = math.cos(angle), math.sin(angle)
		r = 1.0 / ((abs(c) ** 4.0 + abs(s_) ** 4.0) ** 0.25) * rng.uniform(0.9, 1.0)
		outline.append((c * r * 0.37, s_ * r * 0.36))
	stones.prism(outline, slab, "stone_c", (Vector((0.0, 0.0, height)), x_axis, y_axis, z_axis))
	core.to_object("pch_pedestal_core", collection)
	stones.to_object("pch_pedestal_stones", collection)


# --- Objetos --------------------------------------------------------------

def build_quero(rng):
	"""Quero de madera con decoración incisa geométrica en bandas (PCH-004)."""
	collection = bpy.context.scene.collection
	builder = MeshBuilder()
	height = 0.22
	rows = 22
	segments = 32
	wall = 0.008
	outer = []
	for r in range(rows + 1):
		t = r / rows
		# Base plana, cintura leve y boca abocinada.
		radius = 0.066 + 0.024 * t * t - 0.006 * math.sin(math.pi * t)
		outer.append((radius, height * t))

	def incised(s, r):
		if r in (1, 2, rows - 3, rows - 2):
			return "incision"
		if 6 <= r <= 15:
			# Banda de zigzag: triángulos alternos entre dos líneas.
			band = r - 6
			phase = (s % 8) / 8.0
			tri = abs(phase * 2.0 - 1.0) * 9.0
			if r in (5, 16) or abs(band - tri) < 0.9:
				return "incision"
		if r in (5, 16):
			return "incision"
		return "wood"

	builder.lathe(outer, segments, incised, cap_bottom=True)
	inner = [(radius - wall, z) for radius, z in reversed(outer)]
	inner = [p for p in inner if p[1] >= 0.02]
	# Borde: une el anillo exterior superior con el interior.
	rim_profile = [outer[-1], (outer[-1][0] - wall, height)]
	builder.lathe(rim_profile, segments, lambda s, r: "wood", cap_bottom=False)
	builder.lathe(list(reversed(inner)), segments, lambda s, r: "wood_light", cap_bottom=True)
	# Superficie de la chicha.
	surface = 0.16
	builder.lathe([(0.0, surface), (0.0815 - wall, surface)], segments, lambda s, r: "chicha", cap_bottom=False)
	builder.to_object("pch_quero", collection)


def build_pututu(rng):
	"""Pututu de caracola Strombus sobre una piedra plana (PCH-009).

	Espira corta con nódulos en el hombro, última vuelta que se estrecha
	hacia el canal y labio abocinado hacia +Y; la embocadura está en la punta
	de la espira."""
	collection = bpy.context.scene.collection
	stone = MeshBuilder()
	stone_h = 0.05
	stone.lathe([(0.2, 0.0), (0.22, 0.015), (0.21, stone_h - 0.01), (0.18, stone_h)], 9,
		lambda s, r: "stone_b", cap_bottom=True, cap_top=True,
		radial_fn=lambda s, r: 1.0 + 0.12 * math.sin(s * 2.3 + 0.7))
	stone.to_object("pch_pututu_stone", collection)

	shell = MeshBuilder()
	length = 0.4
	segments = 16
	rows = 20
	profile = []
	for r in range(rows + 1):
		t = r / rows
		# t=0 punta de la espira (embocadura), t=1 canal sifonal.
		if t <= 0.25:
			whorl = math.floor(t / 0.0625)
			radius = 0.016 + 0.09 * (t / 0.25) + 0.008 * (t / 0.0625 - whorl)
		elif t <= 0.35:
			radius = 0.13
		else:
			radius = 0.13 * (1.0 - (t - 0.35) / 0.65) ** 1.1 + 0.018
		profile.append((radius, length * t))

	def lip_weight(s):
		angle = 2.0 * math.pi * s / segments
		return max(0.0, math.cos(angle - math.pi / 2.0)) ** 4

	def lip_rows(r):
		return 6 <= r <= 17

	def shape(s, r):
		scale = 1.0
		if lip_rows(r):
			scale += 1.5 * lip_weight(s) * math.sin(math.pi * (r - 6) / 11.0)
		if r in (5, 6) and s % 3 == 0 and lip_weight(s) < 0.2:
			scale += 0.16
		return scale

	def shell_mat(s, r):
		if lip_rows(r) and lip_weight(s) > 0.3:
			return "shell_lip"
		if r > 2 and (s + int(2.5 * math.sin(r * 0.9))) % 4 == 0:
			return "shell_mottle"
		return "shell"

	# Eje tendido sobre la piedra, a lo largo de X; ligeramente aplanado.
	axis_z = stone_h + 0.11
	lie = (Matrix.Translation((-length * 0.5, 0.0, axis_z))
		@ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Scale(0.85, 4, (1, 0, 0)))
	shell.lathe(profile, segments, shell_mat, axis_frame=lie, cap_bottom=True, cap_top=True, radial_fn=shape)
	# Embocadura en la punta de la espira.
	shell.lathe([(0.011, 0.0), (0.011, 0.01)], 8, lambda s, r: "shell_mottle",
		axis_frame=Matrix.Translation((-length * 0.5 + 0.002, 0.0, axis_z)) @ Matrix.Rotation(-math.pi / 2, 4, "Y"),
		cap_bottom=True, cap_top=True)
	shell.to_object("pch_pututu_shell", collection)


def build_offering_shrine(rng):
	"""Adoratorio bajo de piedra con ofrenda de maíz y coca (PCH-012)."""
	collection = bpy.context.scene.collection
	core = MeshBuilder()
	stones = MeshBuilder()
	size = 0.7
	height = 0.24
	half = size * 0.5
	core.box((0.0, 0.0, height * 0.5), (size - 0.04, size - 0.04, height), "mud")
	x_axis, y_axis, z_axis = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
	mats = ["stone_a", "stone_b", "stone_warm"]
	frames = [
		(Vector((-half, half, 0.0)), x_axis, z_axis, y_axis),
		(Vector((half, -half, 0.0)), -x_axis, z_axis, -y_axis),
		(Vector((half, half, 0.0)), -y_axis, z_axis, x_axis),
		(Vector((-half, -half, 0.0)), y_axis, z_axis, -x_axis),
	]
	for frame in frames:
		v = 0.0
		for course in (0.13, 0.11):
			u = -rng.uniform(0.0, 0.1)
			while u < size:
				stone_len = rng.uniform(0.16, 0.3)
				u0, u1 = max(u, 0.0), min(u + stone_len, size)
				u += stone_len
				if u1 - u0 < 0.06:
					continue
				origin, axis_u, axis_v, normal = frame
				center = origin + axis_u * ((u0 + u1) * 0.5) + axis_v * (v + course * 0.5) + normal * rng.uniform(-0.035, -0.015)
				basis = Matrix((axis_u, axis_v, normal)).transposed()
				stones.box(center, (u1 - u0 - 0.015, course - 0.015, 0.08), rng.choice(mats), basis)
			v += course
	# Losa superior irregular.
	# Losa casi cuadrada que cubre la plataforma, con esquinas desiguales.
	slab = []
	for i in range(8):
		angle = 2 * math.pi * i / 8 + math.pi / 4
		reach = (half + 0.01) * (math.sqrt(2.0) if i % 2 == 0 else 1.0) * rng.uniform(0.94, 1.0)
		if i % 2 == 0:
			reach -= 0.06
		slab.append((math.cos(angle) * reach, math.sin(angle) * reach))
	stones.prism(slab, 0.06, "stone_c", (Vector((0.0, 0.0, height)), Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))))
	top = height + 0.06
	# Plato de cerámica con maíz.
	stones.lathe([(0.06, 0.0), (0.1, 0.03), (0.095, 0.035), (0.055, 0.012)], 14,
		lambda s, r: "ceramic", axis_frame=Matrix.Translation((-0.05, 0.05, top)), cap_bottom=True, cap_top=True)
	for i in range(14):
		a = rng.uniform(0.0, 2 * math.pi)
		r = rng.uniform(0.0, 0.055)
		stones.box((math.cos(a) * r - 0.05, math.sin(a) * r + 0.05, top + 0.03), (0.014, 0.012, 0.01), "maize", rot_z(a))
	# Mazorca y hojas de coca extendidas.
	stones.lathe([(0.0, 0.0), (0.022, 0.02), (0.024, 0.09), (0.0, 0.13)], 8, lambda s, r: "maize",
		axis_frame=Matrix.Translation((0.06, -0.08, top + 0.022)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Rotation(0.4, 4, "X"),
		cap_bottom=False)
	for i in range(11):
		a = rng.uniform(0.0, 2 * math.pi)
		r = rng.uniform(0.02, 0.13)
		leaf = [(0.0, 0.0), (0.018, 0.012), (0.04, 0.0), (0.018, -0.012)]
		heading = rng.uniform(0.0, 2 * math.pi)
		axis_u = Vector((math.cos(heading), math.sin(heading), 0.0))
		axis_v = Vector((-math.sin(heading), math.cos(heading), 0.0))
		origin = Vector((0.1 + math.cos(a) * r * 0.6, 0.08 + math.sin(a) * r * 0.6, top + 0.001 + i * 0.0006))
		stones.prism(leaf, 0.002, "coca", (origin, axis_u, axis_v, Vector((0, 0, 1))))
	core.to_object("pch_offering_core", collection)
	stones.to_object("pch_offering_shrine", collection)


def build_offering_gift(rng):
	"""Atado de coca y mazorca que el jugador deja en el adoratorio (PCH-012).

	Va aparte del adoratorio para que la interacción tenga una respuesta
	visible: el adoratorio conserva su plato y el jugador añade su propia
	ofrenda, un paño doblado con hojas de coca, granos de maíz, una mazorca y
	un cordel. Es reconstrucción (R), como la ofrenda concreta de PCH-012.
	"""
	collection = bpy.context.scene.collection
	gift = MeshBuilder(double_sided=True)
	# Paño doblado, con un segundo pliegue encima y el cordel que lo ata.
	gift.box((0.0, 0.0, 0.009), (0.26, 0.20, 0.018), "wool_ochre", rot_z(0.12))
	gift.box((0.0, 0.0, 0.025), (0.22, 0.16, 0.014), "wool_cream", rot_z(-0.2))
	gift.box((0.0, 0.0, 0.034), (0.21, 0.012, 0.006), "rope", rot_z(0.5))
	gift.box((0.0, 0.0, 0.034), (0.012, 0.17, 0.006), "rope", rot_z(0.5))
	# Hojas de coca extendidas sobre el paño, en dos capas.
	leaf = [(0.0, 0.0), (0.02, 0.008), (0.045, 0.0), (0.02, -0.008)]
	for i in range(16):
		angle = rng.uniform(0.0, 2.0 * math.pi)
		radius = rng.uniform(0.0, 0.085)
		heading = rng.uniform(0.0, 2.0 * math.pi)
		axis_u = Vector((math.cos(heading), math.sin(heading), 0.0))
		axis_v = Vector((-math.sin(heading), math.cos(heading), 0.0))
		origin = Vector((math.cos(angle) * radius, math.sin(angle) * radius,
			0.041 + float(i % 3) * 0.002))
		gift.prism(leaf, 0.002, "coca", (origin, axis_u, axis_v, Vector((0.0, 0.0, 1.0))))
	# Unas hojas alzadas para que el atado se lea desde lejos.
	for i in range(6):
		angle = 2.0 * math.pi * float(i) / 6.0 + rng.uniform(-0.25, 0.25)
		origin = Vector((math.cos(angle) * 0.055, math.sin(angle) * 0.055, 0.04))
		axis_u = Vector((math.cos(angle), math.sin(angle), 0.0))
		axis_v = Vector((0.0, 0.0, 1.0))
		gift.prism(leaf, 0.002, "coca", (origin, axis_u, axis_v,
			Vector((-math.sin(angle), math.cos(angle), 0.0))))
	# Granos de maíz y una mazorca sobre el paño.
	for i in range(10):
		angle = rng.uniform(0.0, 2.0 * math.pi)
		radius = rng.uniform(0.02, 0.075)
		gift.box((math.cos(angle) * radius, math.sin(angle) * radius, 0.041 + rng.uniform(0.0, 0.006)),
			(0.012, 0.01, 0.009), "maize", rot_z(angle))
	gift.lathe([(0.0, 0.0), (0.018, 0.018), (0.022, 0.07), (0.0, 0.1)], 8, lambda s, r: "maize",
		axis_frame=Matrix.Translation((0.05, -0.035, 0.047)) @ Matrix.Rotation(-0.4, 4, "Z")
		@ Matrix.Rotation(math.pi * 0.5, 4, "Y"), cap_bottom=False)
	gift.to_object("pch_offering_gift", collection)


def build_loom(rng):
	"""Telar de cintura tendido desde una estaca, con tejido a medio hacer
	(PCH-010). El extremo de la tejedora está en el origen y el telar se
	extiende hacia −Y (detrás, al exportar: +Z de Godot)."""
	collection = bpy.context.scene.collection
	builder = MeshBuilder()
	length = 1.5
	width = 0.42
	# Extremo de la tejedora a la altura de su regazo, arrodillada (la cinta
	# del telar de cintura le rodea la cadera).
	near = Vector((0.0, 0.0, 0.3))
	far = Vector((0.0, -length, 0.62))
	direction = (far - near).normalized()
	side = Vector((1.0, 0.0, 0.0))
	up = direction.cross(side).normalized()
	if up.z < 0:
		up = -up
	# Estaca clavada y cuerda hasta la barra del fondo.
	post = Vector((0.0, -length - 0.35, 0.0))
	builder.lathe([(0.035, 0.0), (0.03, 0.78), (0.02, 0.82)], 7, lambda s, r: "wood",
		axis_frame=Matrix.Translation(post), cap_top=True)
	rope_mid = (post + Vector((0, 0, 0.7)) + far) * 0.5
	rope_dir = (far - (post + Vector((0, 0, 0.7))))
	builder.box(rope_mid, (0.015, rope_dir.length, 0.015), "rope",
		Matrix.Rotation(math.atan2(rope_dir.z, rope_dir.y), 3, "X"))
	# Barras del telar: fondo, cerca (cintura), lizo, separadora y espada.
	def bar(center, radius, length_x, mat_name):
		builder.lathe([(radius, -length_x * 0.5), (radius, length_x * 0.5)], 7, lambda s, r: mat_name,
			axis_frame=Matrix.Translation(center) @ Matrix.Rotation(math.pi / 2, 4, "Y"), cap_top=True)

	bar(far, 0.018, width + 0.16, "wood")
	bar(near, 0.018, width + 0.16, "wood")
	woven = 0.55
	heddle = near + direction * (woven + 0.12) + up * 0.02
	bar(heddle, 0.008, width + 0.06, "wood_light")
	bar(near + direction * (woven + 0.32) + up * 0.015, 0.014, width + 0.08, "wood_light")
	sword = near + direction * (woven + 0.05) + up * 0.015
	basis = Matrix((side, direction, up)).transposed()
	builder.box(sword, (width + 0.12, 0.05, 0.008), "wood_light", basis)
	# Urdimbre sin tejer: hilos crudos en franjas.
	threads = 12
	start = near + direction * woven
	span = (far - start).length
	for i in range(threads):
		x = -width * 0.5 + width * (i + 0.5) / threads
		mid = start + direction * (span * 0.5) + side * x
		builder.box(mid, (0.01, span, 0.004), "wool_warp" if i % 4 else "wool_red", basis)
	# Tejido terminado: rombos escalonados sobre fondo rojo, con bandas.
	cols = 21
	rows = 26
	cell_w = width / cols
	cell_h = woven / rows
	for row in range(rows):
		for col in range(cols):
			cx = abs(col - cols // 2)
			cy = abs((row % 13) - 6)
			mat_name = "wool_red"
			if row % 13 in (0, 12) or col in (1, cols - 2):
				mat_name = "wool_dark"
			elif cx + cy in (4, 5):
				mat_name = "wool_ochre"
			elif cx + cy <= 1:
				mat_name = "wool_cream"
			elif cx + cy == 7:
				mat_name = "wool_green"
			center = near + direction * (cell_h * (row + 0.5)) + side * (-width * 0.5 + cell_w * (col + 0.5))
			builder.box(center, (cell_w, cell_h, 0.006), mat_name, basis)
	# Bulto de tela donde descansa el extremo de la cintura.
	for layer, (mat_name, lift) in enumerate((("wool_cream", 0.0), ("wool_dark", 0.045), ("wool_cream", 0.06), ("wool_red", 0.105))):
		thickness_layer = 0.045 if layer % 2 == 0 else 0.015
		builder.box((0.0, 0.05, lift + thickness_layer * 0.5), (0.5 - layer * 0.03, 0.26 - layer * 0.02, thickness_layer), mat_name)
	builder.to_object("pch_loom", collection)


# --- Vegetación (PCH-013) -------------------------------------------------

def build_tent(rng):
	"""Tienda de campaña (PCH-074): paños cosidos sobre dos horquetas y una cumbrera.
	Ninguna fuente describe las de los chancas: la forma es reconstrucción (R)."""
	scene = bpy.context.scene.collection
	half, ridge, segments, tiers, pegs = 0.62, 1.92, 60, 11, 12
	panels = ["tent_raw", "tent_grey", "tent_raw", "tent_brown", "tent_raw", "tent_grey",
		"tent_raw", "tent_raw", "tent_brown", "tent_grey", "tent_raw", "tent_grey"]

	def cloth(s, r, inset):
		"""Punto de la tela: `s` recorre el borde desde la entrada y `r` baja."""
		t = r / tiers
		# La entrada se abre hacia abajo; arriba los dos paños se juntan.
		door = 0.50 * max(0.0, t - 0.12) ** 0.8
		angle = door + (2.0 * math.pi - 2.0 * door) * s / segments
		away = Vector((math.sin(angle), math.cos(angle)))
		top = Vector((away.x * 0.04, max(-1.0, min(1.0, away.y * 2.2)) * half))
		foot = Vector((away.x * 1.52, away.y * 1.68))
		slack = abs(math.sin(angle * pegs / 2.0))
		flat = top.lerp(foot, t) * (1.0 - 0.055 * slack * t - 0.11 * math.sin(math.pi * t))
		z = ridge * (1.0 - t) - 0.10 * math.sin(math.pi * t) + 0.035 * slack * t**3
		z -= 0.05 * max(0.0, 1.0 - abs(top.y) / half) * (1.0 - t)
		dent = 0.018 * math.sin(s * 1.7 + r * 0.9) * math.sin(math.pi * t)
		flat -= away * (inset - dent)
		return Vector((flat.x, flat.y, z - inset * 0.5))

	for inset in (0.0, 0.014):
		b = MeshBuilder()
		for r in range(tiers):
			for s in range(segments):
				corners = [cloth(s, r, inset), cloth(s, r + 1, inset), cloth(s + 1, r + 1, inset), cloth(s + 1, r, inset)]
				mat = panels[int(s * pegs / segments)]
				b.face(list(reversed(corners)) if inset == 0.0 else corners, mat if inset == 0.0 else "tent_brown")
		b.to_object("pch_tent_cloth", scene, smooth=True)

	b = MeshBuilder()
	for y in (-half, half):
		for side in (-1.0, 1.0):
			foot = Vector((side * 0.62, y * 1.28, -0.25))
			tip = Vector((-side * 0.13, y * 0.97, ridge + 0.24 + rng.uniform(-0.05, 0.05)))
			b.tube([foot, foot.lerp(tip, 0.5) + Vector((rng.uniform(-0.02, 0.02), 0.0, 0.0)), tip], [0.036, 0.032, 0.024], 7, lambda r: "quenua_bark")
		b.lathe([(0.055, -0.05), (0.062, 0.0), (0.055, 0.05)], 8, lambda s_, r: "rope",
			axis_frame=Matrix.Translation((0.0, y * 0.98, ridge + 0.02)) @ Matrix.Rotation(math.pi / 2, 4, "X"), cap_top=True)
	b.tube([Vector((0.0, -half - 0.22, ridge + 0.03)), Vector((0.0, 0.0, ridge)), Vector((0.0, half + 0.22, ridge + 0.03))], [0.028, 0.030, 0.026], 7, lambda r: "wood")
	# Vientos de cuerda, del remate de las horquetas al suelo.
	for y, x in ((-1.0, 0.0), (1.0, 0.95), (1.0, -0.95)):
		tie = Vector((0.0, y * half, ridge + 0.03))
		peg = Vector((x, y * (2.02 if x == 0.0 else 1.72), 0.02))
		sag = tie.lerp(peg, 0.5) - Vector((0.0, 0.0, 0.05))
		b.tube([tie, sag, peg], [0.010, 0.010, 0.010], 5, lambda r: "rope")
		b.tube([peg - Vector((0.0, 0.0, 0.2)), peg + Vector((0.0, 0.0, 0.10))], [0.018, 0.022], 6, lambda r: "wood")
	# Remiendos cosidos por fuera.
	for s, r, wide, mat in ((17, 6, 3, "tent_brown"), (40, 4, 4, "tent_grey"), (50, 7, 3, "wool_brown")):
		for k in range(wide):
			for down in range(2):
				b.face([cloth(s + k + 1, r + down, -0.008), cloth(s + k + 1, r + down + 1, -0.008), cloth(s + k, r + down + 1, -0.008), cloth(s + k, r + down, -0.008)], mat)
	# Dentro: estera, manta y un atado, para que la entrada no dé a un hueco.
	b.box((0.0, -0.15, 0.02), (1.5, 1.9, 0.04), "thatch_b")
	cloth_slab(b, rng, (-0.32, -0.25, 0.04), (0.62, 1.4, 0.07), ["wool_brown", "wool_grey", "wool_brown"], 1)
	b.to_object("pch_tent_frame", scene)

	b = MeshBuilder()
	for k in range(26):
		angle = 2.0 * math.pi * (k + rng.uniform(-0.3, 0.3)) / 26
		if abs((angle + math.pi) % (2.0 * math.pi) - math.pi) < 0.52:
			continue
		size = rng.uniform(0.09, 0.17)
		at = Vector((math.sin(angle) * 1.52, math.cos(angle) * 1.68, size * 0.25))
		b.blob(at, (size, size * rng.uniform(0.75, 1.1), size * 0.7), rng.choice(["stone_a", "stone_b", "stone_warm"]), rng, rows=4, segments=7)
	b.blob(Vector((0.42, -0.75, 0.22)), (0.26, 0.22, 0.2), "wool_red", rng, rows=6, segments=10)
	b.to_object("pch_tent_stones", scene, smooth=True)


def build_club(rng):
	"""Porra (PCH-024): mango de madera y cabeza de piedra en estrella. El origen
	queda donde la agarra la mano."""
	b = MeshBuilder()
	b.lathe([(0.015, -0.13), (0.019, -0.12), (0.016, 0.0), (0.017, 0.25), (0.020, 0.47), (0.014, 0.52)], 9, lambda s_, r: "wood", cap_top=True)
	b.lathe([(0.020, -0.075), (0.020, 0.06)], 9, lambda s_, r: "rope", cap_top=True)
	head = [(0.024, 0.385), (0.050, 0.392), (0.060, 0.42), (0.050, 0.448), (0.024, 0.455)]
	b.lathe(head, 24, lambda s_, r: "stone_b", radial_fn=lambda s_, r: 1.0 + (0.42 * max(0.0, math.cos(s_ * math.pi / 2.0)) if 0 < r < 4 else 0.0))
	b.to_object("pch_prop_club", bpy.context.scene.collection, smooth=True)


def build_shield(rng):
	"""Escudo (PCH-024): tablillas forradas de tejido, sin metal. El origen queda en
	el asa y la cara mira a +Y."""
	b = MeshBuilder()
	wide, high, slats = 0.44, 0.56, 9
	for k in range(slats):
		x = (k + 0.5) / slats - 0.5
		curve = 0.045 * (1.0 - (2.0 * x) ** 2)
		b.box((x * wide, curve, 0.0), (wide / slats + 0.002, 0.014, high - 0.03 * abs(2.0 * x) ** 3), "wood" if k % 2 else "wood_light")
		for z0, z1, mat in ((-0.19, -0.08, "wool_brown"), (-0.05, 0.05, "wool_warp" if k % 2 else "wool_dark"), (0.08, 0.19, "wool_brown")):
			b.box((x * wide, curve + 0.010, (z0 + z1) * 0.5), (wide / slats + 0.003, 0.010, z1 - z0), mat)
	for z in (-high * 0.5 + 0.012, high * 0.5 - 0.012):
		b.tube([Vector((((k / 8.0) - 0.5) * wide, 0.045 * (1.0 - (k / 4.0 - 1.0) ** 2), z)) for k in range(9)], [0.013] * 9, 6, lambda r: "rope")
	for x in (-0.5, 0.5):
		b.tube([Vector((x * wide, 0.0, -high * 0.5 + 0.01)), Vector((x * wide, 0.0, high * 0.5 - 0.01))], [0.012, 0.012], 6, lambda r: "rope")
	b.tube([Vector((-0.09, 0.03, 0.0)), Vector((-0.05, -0.03, 0.0)), Vector((0.05, -0.03, 0.0)), Vector((0.09, 0.03, 0.0))], [0.011] * 4, 6, lambda r: "rope")
	b.to_object("pch_prop_shield", bpy.context.scene.collection)


def build_ichu(rng, blades, height):
	"""Mata de ichu: hojas finas que nacen juntas y se arquean hacia fuera.
	Material de doble cara (sin descarte de caras traseras)."""
	collection = bpy.context.scene.collection
	builder = MeshBuilder(double_sided=True)
	for _ in range(blades):
		heading = rng.uniform(0.0, 2.0 * math.pi)
		lean = rng.uniform(0.15, 0.75)
		blade_h = height * rng.uniform(0.65, 1.0)
		root = Vector((math.cos(heading), math.sin(heading), 0.0)) * rng.uniform(0.02, 0.09)
		outward = Vector((math.cos(heading), math.sin(heading), 0.0))
		side = Vector((-math.sin(heading), math.cos(heading), 0.0))
		width = rng.uniform(0.006, 0.011)
		spine = []
		for t in (0.0, 0.08, 0.55, 1.0):
			spread = lean * blade_h * (0.3 * t + 0.45 * t * t)
			spine.append(root + outward * spread + Vector((0.0, 0.0, blade_h * (t - 0.22 * lean * t * t))))
		for k in range(2):
			w0 = width * (1.0 - k / 3.0)
			w1 = width * (1.0 - (k + 1) / 3.0)
			builder.face([spine[k] - side * w0, spine[k] + side * w0, spine[k + 1] + side * w1, spine[k + 1] - side * w1],
				"ichu_base" if k == 0 else "ichu_tip")
		w2 = width / 3.0
		builder.face([spine[2] - side * w2, spine[2] + side * w2, spine[3]], "ichu_tip")
	builder.to_object("ichu", collection)


def build_ichu_a(rng):
	build_ichu(rng, 34, 0.72)


def build_ichu_b(rng):
	build_ichu(rng, 26, 0.5)


def build_quenua(rng):
	"""Queñua (Polylepis): varios troncos retorcidos de corteza rojiza que se
	descascara y follaje menudo en matas oscuras. Un solo objeto para que el
	juego lo repita con MultiMesh."""
	collection = bpy.context.scene.collection
	builder = MeshBuilder()
	stems = rng.randint(3, 4)
	tips = []

	def bark(ring):
		return "quenua_peel" if (ring + rng.randint(0, 1)) % 3 == 0 else "quenua_bark"

	for stem in range(stems):
		heading = 2.0 * math.pi * stem / stems + rng.uniform(-0.4, 0.4)
		out = Vector((math.cos(heading), math.sin(heading), 0.0))
		height = rng.uniform(2.6, 3.6)
		points = []
		radii = []
		for k in range(6):
			t = k / 5.0
			wobble = Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), 0.0)) * (0.0 if k == 0 else 1.0)
			points.append(out * (0.12 + 1.1 * t ** 1.5) + Vector((0.0, 0.0, height * t)) + wobble)
			radii.append(0.15 * (1.0 - 0.7 * t) + 0.025)
		points[0].z = 0.06
		builder.tube(points, radii, 6, bark)
		tips.append(points[-1])
		# Dos ramas laterales desde la mitad superior del tronco.
		for branch in range(2):
			start_index = rng.randint(2, 4)
			start = points[start_index]
			b_heading = heading + rng.uniform(-1.3, 1.3)
			b_out = Vector((math.cos(b_heading), math.sin(b_heading), 0.0))
			length = rng.uniform(0.6, 1.1)
			mid = start + b_out * length * 0.5 + Vector((0.0, 0.0, length * 0.35))
			end = start + b_out * length + Vector((0.0, 0.0, length * 0.55))
			builder.tube([start, mid, end], [radii[start_index] * 0.6, radii[start_index] * 0.4, 0.02], 5, bark)
			tips.append(end)
	# Follaje de hojas sueltas orientadas hacia fuera: las bolas macizas de
	# antes parecían piedras verdes.
	leaves = MeshBuilder(double_sided=True)
	for tip in tips:
		radius = rng.uniform(0.55, 0.8)
		for _ in range(46):
			direction = Vector((rng.gauss(0.0, 1.0), rng.gauss(0.0, 1.0), rng.gauss(0.15, 0.7))).normalized()
			at = tip + Vector((direction.x, direction.y, direction.z * 0.6)) * radius * rng.uniform(0.35, 1.0)
			side = direction.cross(Vector((rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0), 1.0))).normalized()
			up = side.cross(direction).normalized()
			size = rng.uniform(0.13, 0.22)
			tilt = direction * rng.uniform(-0.08, 0.08)
			quad = [at - side * size * 0.6 - up * size * 0.3, at - up * size + tilt,
				at + side * size * 0.6 - up * size * 0.2, at + up * size - tilt]
			mat_name = "quenua_leaf_light" if at.z > tip.z + 0.1 or rng.random() < 0.25 else "quenua_leaf"
			leaves.face(quad, mat_name)
	builder.to_object("quenua", collection)
	leaves.to_object("quenua_leaves", collection)


# --- Props de las viviendas (PCH-019 y PCH-020) ----------------------------

def build_jar(rng):
	"""Cántaro de dos asas inspirado en la cerámica Killke del Cusco (PCH-019):
	cuerpo globular, cuello cóncavo, borde algo abierto, fondo crema con bandas
	rojas bordeadas de negro y triángulos negros colgando del borde. La forma y
	el tamaño de uso doméstico son reconstrucción (R)."""
	collection = bpy.context.scene.collection
	b = MeshBuilder()
	points = [(0.0, 0.05), (0.04, 0.1), (0.13, 0.15), (0.22, 0.13), (0.27, 0.075), (0.31, 0.068), (0.35, 0.085)]
	profile = [(r, z) for r, z in _garment_profile([(z, r) for z, r in points], 18)]
	segments = 16

	def jar_mat(seg, ring):
		if ring in (9, 12):
			return "clay_black"
		if ring in (10, 11):
			return "clay_red"
		if ring >= 15 and (seg % 4 == 0 or (seg % 4 == 1 and ring >= 16)):
			return "clay_black"
		return "clay_buff"

	b.lathe(profile, segments, jar_mat, cap_bottom=True)
	# Boca oscura.
	b.lathe([(0.0, 0.335), (0.08, 0.335)], segments, lambda s_, r: "clay_inside", cap_bottom=False)
	# Asas a los lados del cuerpo.
	for side in (-1.0, 1.0):
		points3 = [Vector((side * 0.14, 0.0, 0.18)), Vector((side * 0.185, 0.0, 0.15)), Vector((side * 0.15, 0.0, 0.11))]
		b.tube(points3, [0.016, 0.016, 0.016], 5, lambda r: "clay_buff")
	b.to_object("pch_prop_jar", collection)


def build_firewood(rng):
	"""Haz de leña de queñua apilada junto a la casa (PCH-020, R a partir de los
	usos de Polylepis en PCH-013)."""
	collection = bpy.context.scene.collection
	b = MeshBuilder()
	rows = [(4, 0.0), (3, 1.0), (2, 2.0)]
	for count, row in rows:
		for i in range(count):
			radius = rng.uniform(0.035, 0.05)
			length = rng.uniform(0.8, 1.0)
			y = (i - (count - 1) * 0.5) * 0.1
			z = radius + row * 0.085
			x0 = -length * 0.5 + rng.uniform(-0.05, 0.05)
			bark = "quenua_bark" if rng.random() < 0.6 else "quenua_peel"
			b.tube([Vector((x0, y, z)), Vector((x0 + length * 0.5, y + rng.uniform(-0.02, 0.02), z)), Vector((x0 + length, y, z))],
				[radius, radius * 0.95, radius * 0.85], 6, lambda r, m=bark: m)
	# Dos amarres de cuerda alrededor del haz.
	for x in (-0.25, 0.25):
		loop = [Vector((x, math.cos(2 * math.pi * i / 10) * 0.22, 0.13 + math.sin(2 * math.pi * i / 10) * 0.15)) for i in range(11)]
		b.tube(loop, [0.012] * len(loop), 5, lambda r: "rope")
	b.to_object("pch_prop_firewood", collection)


def build_chaquitaclla(rng):
	"""Chaquitaclla de madera (PCH-037, R): palo de 1,45 m, hoja plana y
	puntiaguda, estribo doble y ataduras de cuerda. Sin metal: la punta va
	endurecida al fuego, como la variante documentada cuando no hay reja.
	La forma se reconstruye a partir de Gade y Ríos (1972) y la ficha del MOT
	V 95.0347; no copia una pieza concreta."""
	collection = bpy.context.scene.collection
	b = MeshBuilder()
	# Hoja: pala plana, puntiaguda y algo más ancha que el palo.
	frame = (Vector((0.0, -0.014, 0.0)), Vector((1.0, 0.0, 0.0)), Vector((0.0, 0.0, 1.0)), Vector((0.0, 1.0, 0.0)))
	blade = [(0.0, 0.0), (0.05, 0.09), (0.05, 0.37), (-0.05, 0.37), (-0.05, 0.09)]
	b.prism(blade, 0.028, "wood_light", frame)
	# Punta endurecida al fuego, algo más gruesa para que se lea.
	tip = [(0.0, 0.0), (0.035, 0.06), (-0.035, 0.06)]
	b.prism(tip, 0.032, "incision", frame)
	# Palo ligeramente curvado hacia el mango.
	b.tube(
		[Vector((0.0, 0.0, 0.34)), Vector((0.0, 0.015, 0.9)), Vector((0.0, 0.035, 1.44))],
		[0.028, 0.027, 0.024], 7, lambda ring: "wood")
	# Mango curvo, atado al palo; la chaquitaclla no es una pala de T.
	b.tube(
		[Vector((0.0, 0.035, 1.42)), Vector((0.0, 0.10, 1.46)),
		Vector((0.0, 0.15, 1.44)), Vector((0.0, 0.16, 1.38))],
		[0.024, 0.022, 0.021, 0.020], 6, lambda ring: "wood_light")
	# Estribo doble, dos barras paralelas de unos 22 cm.
	for side in (-1.0, 1.0):
		b.box(Vector((0.0, side * 0.035, 0.46)), (0.22, 0.035, 0.04), "wood_light")
	# Ataduras de cuerda en el estribo y en la unión de la hoja.
	for z in (0.36, 0.43, 0.49):
		loop = [Vector((math.cos(2.0 * math.pi * i / 10.0) * 0.045,
			math.sin(2.0 * math.pi * i / 10.0) * 0.045, z)) for i in range(11)]
		b.tube(loop, [0.008] * len(loop), 5, lambda ring: "rope")
	b.to_object("pch_prop_chaquitaclla", collection)


def build_batan(rng):
	"""Batán: losa de moler con la cara algo hundida y maíz a medio moler (PCH-058, R)."""
	b = MeshBuilder()
	ring = [(math.cos(2 * math.pi * i / 14), math.sin(2 * math.pi * i / 14)) for i in range(14)]
	rough = [rng.uniform(0.93, 1.05) for _ in ring]
	def loop(reach, z):
		return [Vector((x * 0.34 * reach * k, y * 0.27 * reach * k, z)) for (x, y), k in zip(ring, rough)]
	loops = [loop(0.9, 0.0), loop(1.04, 0.07), loop(1.0, 0.17), loop(0.86, 0.19), loop(0.45, 0.165)]
	for low, high in zip(loops, loops[1:]):
		for i in range(14):
			j = (i + 1) % 14
			b.face([low[i], low[j], high[j], high[i]], "stone_b" if low is not loops[2] else "stone_a")
	b.face(loops[-1], "stone_c")
	for _ in range(60):
		angle, reach = rng.uniform(0, 2 * math.pi), rng.uniform(0.0, 0.8)
		at = Vector((math.cos(angle) * reach * 0.27, math.sin(angle) * reach * 0.21, 0.172 + 0.012 * reach))
		b.blob(at, (0.012, 0.01, 0.008), rng.choice(["maize", "maize", "wool_cream"]), rng, rows=3, segments=5)
	b.to_object("pch_prop_batan", bpy.context.scene.collection)


def build_tunawa(rng):
	"""Mano del batán: piedra de canto curvo que se mece con las dos manos (PCH-058, R)."""
	b = MeshBuilder()
	profile = [(0.0, -0.17), (0.035, -0.165), (0.052, -0.1), (0.056, 0.0), (0.052, 0.1), (0.035, 0.165), (0.0, 0.17)]
	b.lathe(profile, 12, lambda s_, r: "stone_c" if (s_ + r) % 3 else "stone_a",
		axis_frame=Matrix.Rotation(math.pi / 2, 4, "Y"), radial_fn=lambda s_, r: 1.0 + 0.04 * math.sin(s_ * 2.3 + r))
	b.to_object("pch_prop_tunawa", bpy.context.scene.collection, smooth=True)


# --- Personajes ----------------------------------------------------------
#
# Los personajes no salen de aquí: se montan en Godot con `MannequinLooks` y
# cuerpos Quaternius, ropa propia y clips UAL1/UAL2.

ANIM_FPS = 30


def _garment_profile(points, rows):
	"""Interpola [(altura, radio), ...] en [rows] anillos de abajo arriba."""
	profile = []
	low, high = points[0][0], points[-1][0]
	for r in range(rows + 1):
		z = low + (high - low) * r / rows
		for i in range(len(points) - 1):
			z0, r0 = points[i]
			z1, r1 = points[i + 1]
			if z0 <= z <= z1:
				t = 0.0 if z1 == z0 else (z - z0) / (z1 - z0)
				profile.append((r0 + (r1 - r0) * t, z))
				break
	return profile


MODELS = {
	"pch_house_a": build_house_a,
	"pch_house_b": build_house_b,
	"pch_house_c": build_house_c,
	"pch_house_d": build_house_d,
	"pch_house_e": build_house_e,
	"pch_house_arrabal_a": build_arrabal_a,
	"pch_house_arrabal_b": build_arrabal_b,
	"pch_house_arrabal_c": build_arrabal_c,
	"pch_house_arrabal_a_far": build_far_a,
	"pch_house_arrabal_b_far": build_far_b,
	"pch_house_arrabal_c_far": build_far_c,
	"pch_kitchen": build_kitchen,
	"pch_kitchen_far": build_far_kitchen,
	"pch_kitchen_b": build_kitchen_b,
	"pch_kitchen_b_far": build_far_kitchen_b,
	"pch_sanctuary": build_sanctuary,
	"pch_sanctuary_far": build_far_sanctuary,
	"pch_shelter": build_shelter,
	"pch_shelter_far": build_far_shelter,
	"pch_store": build_store,
	"pch_store_far": build_far_store,
	"pch_stall_a": build_stall_a,
	"pch_stall_b": build_stall_b,
	"pch_stall_c": build_stall_c,
	"pch_stall_far": build_far_stall,
	"pch_prop_sacks": build_sacks,
	"pch_prop_rack": build_rack,
	"pch_room": build_room,
	"pch_bed_home": build_bed_home,
	"pch_bed_fine": build_bed_fine,
	"pch_prop_pot": build_pot,
	"pch_prop_hearth": build_hearth,
	"pch_prop_folded": build_folded,
	"pch_prop_bench": build_bench,
	"pch_prop_mat_open": build_mat_open,
	"pch_prop_mat_rolled": build_mat_rolled,
	"pch_prop_blanket": build_blanket,
	"pch_prop_bundle": build_bundle,
	"pch_prop_wool": build_wool,
	"pch_prop_basket": build_basket,
	"pch_prop_grain": build_grain,
	"pch_prop_rubble": build_rubble,
	"pch_prop_rubble_long": build_rubble_long,
	"pch_prop_sealed": build_sealed,
	"pch_basin": build_basin,
	"pch_pit_open": build_pit_open,
	"pch_pit_covered": build_pit_covered,
	"pch_pit_sunk": build_pit_sunk,
	"pch_crop_potato": build_potato,
	"pch_crop_quinoa": build_quinoa,
	"pch_pedestal": build_pedestal,
	"pch_quero": build_quero,
	"pch_pututu": build_pututu,
	"pch_offering_shrine": build_offering_shrine,
	"pch_offering_gift": build_offering_gift,
	"pch_loom": build_loom,
	"pch_prop_jar": build_jar,
	"pch_prop_firewood": build_firewood,
	"pch_prop_chaquitaclla": build_chaquitaclla,
	"pch_tent": build_tent,
	"pch_prop_club": build_club,
	"pch_prop_shield": build_shield,
	"pch_prop_batan": build_batan,
	"pch_prop_tunawa": build_tunawa,
	"pch_ichu_a": build_ichu_a,
	"pch_ichu_b": build_ichu_b,
	"pch_quenua_a": build_quenua,
	"pch_quenua_b": build_quenua,
}


# --- Exportación y vista previa -----------------------------------------

def reset_scene():
	bpy.ops.wm.read_factory_settings(use_empty=True)


def scene_bounds():
	points = []
	for obj in bpy.context.scene.objects:
		if obj.type != "MESH" or obj.name.endswith("-convcolonly"):
			continue
		points.extend(obj.matrix_world @ Vector(corner) for corner in obj.bound_box)
	low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
	high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
	return low, high


def join_visible(name):
	"""Une en un solo objeto todas las mallas visibles del modelo (las de
	colisión se quedan aparte) para que Godot las dibuje con una llamada."""
	# En los personajes, las piezas se unen con sus grupos de vértices y el
	# modificador del esqueleto (ADR-0015).
	visible = [o for o in bpy.context.scene.objects
		if o.type == "MESH" and not o.name.endswith("-convcolonly")]
	if len(visible) > 1:
		for obj in bpy.context.scene.objects:
			obj.select_set(obj in visible)
		bpy.context.view_layer.objects.active = visible[0]
		bpy.ops.object.join()
	joined = bpy.context.view_layer.objects.active if len(visible) > 1 else visible[0]
	joined.name = name
	joined.data.name = name
	bpy.context.view_layer.update()


def export(name, out_dir):
	path = os.path.join(out_dir, name + ".glb")
	# Solo los personajes llevan esqueleto; cada pista NLA es una animación.
	rigged = any(o.type == "ARMATURE" for o in bpy.context.scene.objects)
	bpy.ops.export_scene.gltf(
		filepath=path,
		export_format="GLB",
		export_yup=True,
		export_apply=True,
		export_animations=rigged,
		export_animation_mode="NLA_TRACKS",
		export_skins=rigged,
		export_cameras=False,
		export_lights=False,
		export_extras=False,
		export_vertex_color="ACTIVE",
	)
	return path


def render_preview(name, preview_dir, pose=""):
	"""Render de comprobación: vista de tres cuartos desde el frente (+Y).
	Con [pose] ("animación:segundo"), los personajes posan en ese instante."""
	scene = bpy.context.scene
	suffix = ""
	for obj in scene.objects:
		if pose and obj.type == "ARMATURE" and obj.animation_data:
			anim_name, _, second = pose.partition(":")
			track = obj.animation_data.nla_tracks.get(anim_name)
			if track is None:
				continue
			for other in obj.animation_data.nla_tracks:
				other.mute = other != track
			scene.frame_set(1 + int(round(float(second or "0") * ANIM_FPS)))
			suffix = "_" + anim_name
	low, high = scene_bounds()
	center = (low + high) * 0.5
	extent = max((high - low).length, 0.1)
	cam_data = bpy.data.cameras.new("PreviewCamera")
	cam_data.lens = 50
	cam = bpy.data.objects.new("PreviewCamera", cam_data)
	scene.collection.objects.link(cam)
	cam.location = center + Vector((0.9, 1.6, 0.9)).normalized() * extent * 1.45
	cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
	scene.camera = cam
	sun_data = bpy.data.lights.new("PreviewSun", "SUN")
	sun_data.energy = 3.5
	sun = bpy.data.objects.new("PreviewSun", sun_data)
	sun.rotation_euler = (math.radians(45), math.radians(10), math.radians(30))
	scene.collection.objects.link(sun)
	world = bpy.data.worlds.new("PreviewWorld")
	world.use_nodes = True
	world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.62, 0.7, 1.0)
	world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.6
	scene.world = world
	# Material solo para el render: los modelos se exportan sin material.
	preview = bpy.data.materials.new("PreviewVertexColor")
	preview.use_nodes = True
	color_node = preview.node_tree.nodes.new("ShaderNodeVertexColor")
	color_node.layer_name = "Color"
	preview.node_tree.links.new(color_node.outputs["Color"], preview.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
	for obj in scene.objects:
		if obj.name.endswith("-convcolonly"):
			obj.hide_render = True
		elif obj.type == "MESH" and not obj.data.materials:
			obj.data.materials.append(preview)
	scene.render.engine = "BLENDER_EEVEE"
	scene.render.resolution_x = 900
	scene.render.resolution_y = 700
	scene.render.filepath = os.path.join(preview_dir, name + suffix + ".png")
	bpy.ops.render.render(write_still=True)
	for obj in (cam, sun):
		bpy.data.objects.remove(obj)


def main():
	argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
	parser = argparse.ArgumentParser(description="Genera los modelos .glb de la campaña 01.")
	parser.add_argument("--out", default=DEFAULT_OUT)
	parser.add_argument("--preview", default="")
	parser.add_argument("--pose", default="", help="animación:segundo para la vista previa de personajes")
	parser.add_argument("names", nargs="*")
	args = parser.parse_args(argv)
	names = args.names if args.names else list(MODELS.keys())
	os.makedirs(args.out, exist_ok=True)
	if args.preview:
		os.makedirs(args.preview, exist_ok=True)
	for name in names:
		if name not in MODELS:
			raise SystemExit("Modelo desconocido: %s" % name)
		reset_scene()
		MODELS[name](random.Random(name))
		join_visible(name)
		low, high = scene_bounds()
		path = export(name, args.out)
		meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
		tris = sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons)
		print("MODELO %s -> %s | min %s max %s | triángulos %d | mallas %d" % (
			name, path, tuple(round(c, 3) for c in low), tuple(round(c, 3) for c in high), tris, len(meshes)))
		if args.preview:
			render_preview(name, args.preview, args.pose)


main()
