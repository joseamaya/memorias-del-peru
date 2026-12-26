"""Rocas de la quebrada: bloques sueltos, peñas y una losa, para componer
afloramientos, el salto de agua, la cueva y la cantera.

Cada roca nace de una esfera densa a la que se le cortan caras planas, se le
marcan estratos y se le da ruido; después se reduce. El color va por vértice
(grietas oscuras, aristas claras y liquen) y la textura la pone el juego, igual
que en `pch_models.py`. Es determinista y no representa ningún lugar concreto.

    blender --background --factory-startup \
        --python campaigns/01_pachacutec/assets/blender/pch_rocas.py -- \
        [--out DIR] [--preview DIR] [nombre ...]
"""

import argparse
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_OUT = os.path.normpath(os.path.join(HERE, "..", "models"))
# Capa ROCK de SurfaceMaterials + 1.
ROCK_CLASS = 8.0
CRACK = Vector((0.045, 0.038, 0.032))
STONE = Vector((0.170, 0.150, 0.125))
WARM = Vector((0.205, 0.160, 0.115))
EDGE = Vector((0.290, 0.265, 0.225))
LICHEN = Vector((0.215, 0.215, 0.120))

# medio tamaño (x, y, z), cortes, estratos (fuerza, por metro), triángulos
ROCKS = {
	"pch_rock_a": ((0.62, 0.50, 0.42), 11, (0.03, 3.0), 420),
	"pch_rock_b": ((0.85, 0.55, 0.60), 13, (0.05, 2.4), 520),
	"pch_crag_a": ((2.1, 1.25, 1.9), 16, (0.16, 1.5), 1500),
	"pch_crag_b": ((1.5, 1.2, 2.6), 15, (0.13, 1.2), 1500),
	"pch_crag_slab": ((2.7, 2.2, 0.62), 14, (0.12, 2.6), 1200),
}


def fbm(point, octaves):
	total, reach = 0.0, 0.5
	for _ in range(octaves):
		total += noise.noise(point) * reach
		point = point * 2.1
		reach *= 0.5
	return total


def cut(points, normal, reach):
	"""Aplana lo que sobresale del plano; deja un resto para que no sea un corte de sierra."""
	for point in points:
		over = point.co.dot(normal) - reach
		if over > 0.0:
			point.co -= normal * over * 0.93


def shape(bm, rng, half, cuts, strata):
	size = Vector(half)
	seed = Vector((rng.uniform(-90, 90), rng.uniform(-90, 90), rng.uniform(-90, 90)))
	for v in bm.verts:
		# Entre esfera y bloque.
		p = v.co.copy()
		p = p / max(abs(p.x), abs(p.y), abs(p.z)) * 0.55 + p * 0.45
		v.co = Vector((p.x * size.x, p.y * size.y, p.z * size.z))
	for _ in range(cuts):
		tilt = rng.uniform(-0.35, 0.75)
		turn = rng.uniform(0.0, math.tau)
		normal = Vector((math.cos(turn), math.sin(turn), tilt)).normalized()
		support = abs(normal.x) * size.x + abs(normal.y) * size.y + abs(normal.z) * size.z
		cut(bm.verts, normal, support * rng.uniform(0.56, 0.80))
	small = min(size)
	force, rate = strata
	for v in bm.verts:
		p = v.co.copy()
		out = Vector((p.x, p.y, 0.0))
		out = out.normalized() if out.length > 0.001 else Vector((0.0, 0.0, 1.0))
		# Cada estrato entra o sale entero, con el borde ondulado.
		level = p.z * rate + 0.6 * noise.noise(p * 0.7 + seed)
		step = noise.cell(Vector((math.floor(level) * 7.3, seed.x, seed.y)))
		groove = 1.0 - min(abs(level - round(level)) / 0.09, 1.0)
		v.co += out * (force * (step - 0.5) - force * 0.45 * groove)
		v.co += p.normalized() * fbm(p * (1.1 / small) + seed, 4) * small * 0.24


def paint(mesh, seed):
	"""Grieta, piedra o arista según lo hundido que está cada vértice."""
	bm = bmesh.new()
	bm.from_mesh(mesh)
	bm.normal_update()
	low = min(v.co.z for v in bm.verts)
	tones = []
	for v in bm.verts:
		around = sum((e.other_vert(v).co for e in v.link_edges), Vector()) / max(len(v.link_edges), 1)
		length = sum(e.calc_length() for e in v.link_edges) / max(len(v.link_edges), 1)
		hollow = (around - v.co).dot(v.normal) / max(length, 0.001)
		tone = STONE.lerp(WARM, min(max(0.5 + 1.3 * noise.noise(v.co * 0.8 + seed), 0.0), 1.0))
		tone = tone.lerp(CRACK, min(max(hollow * 2.6, 0.0), 0.8)).lerp(EDGE, min(max(-hollow * 1.1, 0.0), 0.65))
		moss = noise.noise(v.co * 1.9 + seed * 1.3) * 1.6 + v.normal.z * 0.5 - 0.35
		tone = tone.lerp(LICHEN, min(max(moss, 0.0), 0.6))
		tone *= 0.78 + 0.22 * min((v.co.z - low) / 0.6, 1.0)
		tones.append(tone)
	bm.free()
	return tones


def build(name):
	half, cuts, strata, triangles = ROCKS[name]
	rng = random.Random(name)
	bm = bmesh.new()
	bmesh.ops.create_icosphere(bm, subdivisions=6, radius=1.0)
	shape(bm, rng, half, cuts, strata)
	mesh = bpy.data.meshes.new(name)
	bm.to_mesh(mesh)
	bm.free()
	obj = bpy.data.objects.new(name, mesh)
	bpy.context.scene.collection.objects.link(obj)
	bpy.context.view_layer.objects.active = obj
	obj.select_set(True)
	reduce = obj.modifiers.new("Reduce", "DECIMATE")
	reduce.ratio = triangles / len(mesh.polygons)
	bpy.ops.object.modifier_apply(modifier=reduce.name)
	mesh = obj.data
	# El origen queda en la base.
	low = min(v.co.z for v in mesh.vertices)
	for v in mesh.vertices:
		v.co.z -= low
	tones = paint(mesh, Vector((rng.uniform(-50, 50), rng.uniform(-50, 50), rng.uniform(-50, 50))))
	colors = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
	surface = mesh.uv_layers.new(name="Surface")
	for loop in mesh.loops:
		colors.data[loop.index].color = [*tones[loop.vertex_index], 1.0]
		surface.data[loop.index].uv = (ROCK_CLASS, 0.0)
	mesh.color_attributes.active_color = colors
	bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38.0))
	return obj


def preview(obj, folder):
	scene = bpy.context.scene
	size = max(obj.dimensions)
	camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
	scene.collection.objects.link(camera)
	middle = Vector((0.0, 0.0, obj.dimensions.z * 0.5))
	camera.location = middle + Vector((0.8, 1.6, 0.6)).normalized() * size * 2.3
	camera.rotation_euler = (middle - camera.location).to_track_quat("-Z", "Y").to_euler()
	scene.camera = camera
	sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
	sun.data.energy = 5.0
	sun.rotation_euler = (math.radians(50), 0.0, math.radians(120))
	scene.collection.objects.link(sun)
	material = bpy.data.materials.new("Vista")
	material.use_nodes = True
	node = material.node_tree.nodes.new("ShaderNodeVertexColor")
	node.layer_name = "Color"
	material.node_tree.links.new(node.outputs[0], material.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
	obj.data.materials.append(material)
	scene.world = bpy.data.worlds.new("Cielo")
	scene.render.engine = "BLENDER_EEVEE"
	scene.render.resolution_x, scene.render.resolution_y = 640, 480
	scene.render.filepath = os.path.join(folder, obj.name + ".png")
	bpy.ops.render.render(write_still=True)


def main():
	argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
	parser = argparse.ArgumentParser()
	parser.add_argument("--out", default=DEFAULT_OUT)
	parser.add_argument("--preview", default="")
	parser.add_argument("names", nargs="*")
	args = parser.parse_args(argv)
	for name in args.names or ROCKS:
		bpy.ops.wm.read_factory_settings(use_empty=True)
		obj = build(name)
		bpy.ops.export_scene.gltf(
			filepath=os.path.join(args.out, name + ".glb"), export_format="GLB", export_yup=True,
			export_apply=True, export_animations=False, export_extras=False, export_vertex_color="ACTIVE",
		)
		print("ROCA %s | %s | triángulos %d" % (
			name, tuple(round(c, 2) for c in obj.dimensions), len(obj.data.polygons)))
		if args.preview:
			preview(obj, args.preview)


main()
