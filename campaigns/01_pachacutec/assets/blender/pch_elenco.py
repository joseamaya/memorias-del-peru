"""Quién es quién en el arrabal, el Cusco y el campamento chanca: datos que lee `pch_vecinos.py`.

Los rasgos, colores y prendas son reconstrucción (R, PCH-018): dan variedad, no
retratan a nadie ni reproducen una pieza concreta.

Rasgos (1,0 = cabeza base): `jaw` mandíbula, `long` largo de la cara, `cheek`
pómulos, `nose` nariz, `lips` labios, `brow` grosor de ceja.
"""


def woman(**changes):
	base = dict(
		gender="Female", hair="Hair_Long", skin=(0.75, 0.73, 0.70), age=0.0, grey=0.0, width=1.0, head=1.0,
		jaw=1.0, long=1.0, cheek=1.0, nose=1.0, lips=1.0, brow=1.0,
		dress="brown", dress_bands=("cream", "red"), belt=("red", "cream"),
		shawl="cream", shawl_bands=("red", "brown"), hem=0.13, mantle=0.93,
		braids="back", cloth=None, band=None, bag=None, bundle=None,
		plaits=0, cross=None, frown=0.0, even_spine=False,
	)
	base.update(changes)
	return base


def man(**changes):
	base = dict(
		gender="Male", hair="Hair_Long", skin=(0.72, 0.70, 0.68), age=0.0, grey=0.0, width=0.88, head=1.0,
		jaw=1.0, long=1.0, cheek=1.0, nose=1.0, lips=1.0, brow=1.0,
		dress="cream", dress_bands=("brown", "red"), belt=None,
		shawl=None, shawl_bands=("brown", "red"), hem=0.52, mantle=0.80,
		braids=None, cloth=None, band="red", bag=None, bundle=None,
		plaits=0, cross=None, frown=0.0, even_spine=False,
	)
	base.update(changes)
	return base


# Con malla propia.
SPECS = {
	"madre": woman(skin=(0.72, 0.70, 0.68), age=1.0, grey=0.30),
	"hermana": woman(
		skin=(0.78, 0.76, 0.73), width=0.96, dress="tan", dress_bands=("brown", "ochre"),
		belt=("ochre", "brown"), shawl="red", shawl_bands=("cream", "ochre"), hem=0.15,
	),
	"vecino": man(age=0.35),
	# PCH-040: curaca del arrabal, sin insignias incaicas.
	"chanan": woman(
		skin=(0.70, 0.67, 0.64), age=0.55, jaw=1.09, cheek=1.05, nose=1.10, brow=1.35,
		width=1.05, dress="dark", dress_bands=("red", "ochre"), belt=("ochre", "red"),
		shawl="red", shawl_bands=("dark", "ochre"), braids="front", band="ochre", mantle=0.86,
	),
	"tejedora": woman(
		skin=(0.74, 0.71, 0.67), age=0.45, jaw=0.95, long=1.05, nose=1.06, lips=1.1,
		dress="blue", dress_bands=("cream", "ochre"), belt=("cream", "blue"),
		shawl="ochre", shawl_bands=("blue", "cream"), cloth="cream",
	),
	"molendera": woman(
		skin=(0.70, 0.68, 0.66), age=0.8, grey=0.12, jaw=1.12, cheek=1.09, long=0.96, nose=1.14,
		width=1.08, dress="grey", dress_bands=("dark", "cream"), belt=("dark", "cream"),
		shawl="brown", shawl_bands=("cream", "ochre"), cloth="dark", bundle="tan", braids="front",
	),
	"vecina": woman(
		skin=(0.77, 0.74, 0.71), age=0.2, jaw=1.03, cheek=1.07, long=0.95, lips=1.2, brow=0.8,
		dress="ochre", dress_bands=("dark", "cream"), belt=("dark", "ochre"),
		shawl="grey", shawl_bands=("dark", "red"), braids="front",
	),
	"agricultor": man(
		skin=(0.66, 0.63, 0.61), age=0.7, jaw=1.08, cheek=1.05, nose=1.15, width=0.92,
		dress="tan", dress_bands=("dark", "brown"), band=None, cloth="brown", bag="red",
	),
	"mensajero": man(
		skin=(0.70, 0.67, 0.65), jaw=0.93, long=1.05, nose=1.02, width=0.84,
		dress="grey", dress_bands=("dark", "ochre"), hem=0.62, band="ochre", bag="brown", bundle="cream",
	),
	"principal": man(
		skin=(0.72, 0.69, 0.66), age=0.9, grey=0.18, jaw=1.10, long=1.04, nose=1.12, brow=1.2,
		width=0.93, dress="dark", dress_bands=("ochre", "red"), hem=0.44,
		shawl="blue", shawl_bands=("ochre", "cream"), band="ochre",
	),
	"anciano": man(
		skin=(0.69, 0.66, 0.64), age=1.4, grey=0.75, jaw=0.92, long=1.07, cheek=0.95, nose=1.2,
		width=0.84, dress="brown", dress_bands=("cream", "dark"), hem=0.42,
		shawl="cream", shawl_bands=("brown", "dark"), band=None, cloth="grey",
	),
	"muchacho": man(
		skin=(0.76, 0.73, 0.70), jaw=0.88, long=0.90, cheek=1.04, nose=0.86, brow=0.7,
		width=0.80, head=1.20, dress="cream", dress_bands=("ochre", "brown"), band=None,
	),
	# PCH-074: guerrero chanca. Trenzas y cordones según Cieza; lana sin apenas tinte.
	"chanca": man(
		skin=(0.68, 0.65, 0.62), age=0.35, jaw=1.07, cheek=1.06, nose=1.10, brow=1.15,
		width=0.93, dress="brown", dress_bands=("cream", "dark"), hem=0.56, belt=("cream", "dark"),
		shawl_bands=("dark", "cream"), band="red", plaits=22, cross="grey", frown=9.0, even_spine=True,
	),
	# PCH-001: Cusi Yupanqui, joven y sin insignias de inca. No es un retrato.
	"cusi": man(
		skin=(0.74, 0.71, 0.68), age=0.1, jaw=1.03, long=1.02, cheek=1.03, nose=1.08, brow=1.05,
		width=0.90, dress="cream", dress_bands=("red", "ochre"), hem=0.46,
		shawl="red", shawl_bands=("dark", "ochre"), band="ochre", frown=5.0, even_spine=True,
	),
}

# Misma malla que otro vecino, con otra piel, otro pelo y otras telas.
VARIANTS = {
	"calle_a": ("vecino", dict(skin=(0.66, 0.63, 0.61), dress="brown", dress_bands=("cream", "ochre"), band="blue")),
	"calle_b": ("agricultor", dict(grey=0.35, dress="grey", dress_bands=("red", "dark"), cloth="ochre", bag="cream")),
	"calle_c": ("mensajero", dict(skin=(0.76, 0.73, 0.70), dress="ochre", dress_bands=("dark", "cream"), band="dark", bag="red", bundle="brown")),
	"calle_d": ("principal", dict(grey=0.0, age=0.3, dress="tan", dress_bands=("brown", "dark"), shawl="brown", shawl_bands=("cream", "red"), band="red")),
	"calle_e": ("hermana", dict(skin=(0.71, 0.68, 0.65), age=0.4, dress="dark", dress_bands=("cream", "red"), belt=("red", "cream"), shawl="grey", shawl_bands=("cream", "dark"))),
	"calle_f": ("vecina", dict(skin=(0.71, 0.68, 0.66), dress="blue", dress_bands=("cream", "red"), belt=("cream", "red"), shawl="cream", shawl_bands=("blue", "red"))),
	"calle_g": ("tejedora", dict(age=1.0, grey=0.45, dress="brown", dress_bands=("ochre", "cream"), belt=("red", "ochre"), shawl="dark", shawl_bands=("red", "cream"), cloth="red")),
	"calle_h": ("molendera", dict(age=0.4, grey=0.0, dress="red", dress_bands=("cream", "dark"), belt=("cream", "red"), shawl="tan", shawl_bands=("dark", "red"), cloth="cream", bundle="blue")),
}
