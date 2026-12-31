# Licencias de los modelos de la campaña 01

## Modelos de `pch_models.py`

Viviendas, objetos, vegetación, telar, cántaros, leña y la chaquitaclla del
Agricultor. Son de autoría propia del proyecto
(ADR-0010, histórico; registro en la [bitácora](../../../../docs/bitacora.md)).

Las viviendas D y E (`pch_house_d.glb`, `pch_house_e.glb`) se añadieron el
2026-11-15 con el mismo generador y la misma licencia propia. D es una casa
mayor enlucida y E una casa menor de piedra; no introducen una tipología nueva,
solo variación de planta, altura y acabado.

Las viviendas del arrabal (`pch_house_arrabal_a.glb`, `_b` y `_c`) y la nueva
versión de `pch_quenua_*` y `pch_ichu_*` son del 2026-12-22, con el mismo generador
y la misma licencia propia.

Las cocinas de patio (`pch_kitchen.glb` y `pch_kitchen_b.glb`), las siluetas lejanas (`*_far.glb`) y las
matas de papa y quinua (`pch_crop_*.glb`) son del 2026-12-23, con el mismo
generador y la misma licencia propia.

Los puestos (`pch_stall_a/b/c.glb`), el cuarto del almacén (`pch_store.glb`), sus siluetas lejanas, los
costales (`pch_prop_sacks.glb`) y el tendedero (`pch_prop_rack.glb`) son del 2026-12-23, con el mismo
generador y la misma licencia propia.

El foso hundido (`pch_pit_sunk.glb`) es del 2026-12-30, con el mismo generador y la
misma licencia propia.

La sala (`pch_room.glb`), los lechos (`pch_bed_*.glb`), los fosos (`pch_pit_*.glb`), la pila
(`pch_basin.glb`) y los objetos `pch_prop_*` de interiores y encargos (olla, fogón, telas dobladas,
asiento, esteras, manta, atado, lana, cesta, grano, piedra y puerta tapiada) son del 2026-12-23, con el
mismo generador y la misma licencia propia.

El recinto del santuario (`pch_sanctuary.glb`) y su silueta lejana son del 2026-12-23, con el mismo
generador y la misma licencia propia.

El batán y su mano (`pch_prop_batan.glb`, `pch_prop_tunawa.glb`) son del 2026-12-23, con el mismo
script y la misma licencia.

Las rocas de la quebrada (`pch_rock_a.glb`, `pch_rock_b.glb`, `pch_crag_a.glb`, `pch_crag_b.glb` y
`pch_crag_slab.glb`) son del 2026-12-26, generadas con `pch_rocas.py`, de autoría y licencia propias.

El refugio del paso (`pch_shelter.glb`, `pch_shelter_far.glb`) es del 2026-12-26, generado con
`pch_models.py`, de autoría y licencia propias.

La chaquitaclla (`pch_prop_chaquitaclla.glb`) se añadió el 2026-11-18 con el
mismo generador y licencia propia. Es un prop de madera con punta endurecida y
sin metal; su forma y fuentes están en la ficha PCH-037 del
[registro histórico](../../documentation/registro_historico.md).

## Elenco Quaternius (`pch_npc_*_q.glb`)

Los diez modelos Q son el **único elenco del juego**: cuerpo, ropa, esqueleto y
clips de Universal Base Characters/UAL. Se generan con
`../blender/pch_quaternius.py`.

| Parte | Origen | Licencia | Añadido |
|---|---|---|---|
| Cuerpo, cara, ojos, manos y peinados | Universal Base Characters (Standard gratuito), Quaternius, https://quaternius.com/packs/universalbasecharacters.html | CC0 1.0 | 2026-11-16 |
| Texturas de cara por personaje | Derivadas de UBC por `tools/build_face_textures.py`; tono, labios y líneas de edad son reconstrucción (R) | CC0 1.0 (base) + propia | 2026-11-17 |
| Ropa, trenzas, cintas, faja, chuspa, tupu y sandalias | Autoría propia, generada por `pch_quaternius.py` | Propia | 2026-11-16 |
| Clips de locomoción, conversación, trabajo y combate | UAL1 y UAL2, `shared_assets/characters/mannequin/ual1_standard.glb` y `shared_assets/characters/quaternius/animations/UAL2_Prototype.glb` | CC0 1.0 | 2026-11-17 |

Los GLB **incluyen el atlas textil de la ropa** (768×1024 por personaje), que
da las franjas, rombos y cenefas. Las texturas de cuerpo, cara, pelo y ojos no
se embeben: `QuaterniusMaterials` las carga desde
`shared_assets/characters/quaternius/base/` y `faces/`, y las comparte.
El detalle de la procedencia, las texturas reducidas y los packs descartados
está en `shared_assets/characters/quaternius/LICENSE.md`. La versión Source de
pago no se usó.

## Librería de telas (`pch_people.py`, `pch_dressed.py`)

El pipeline de personajes MakeHuman/Rocketbox está **retirado**: no quedan GLB
de ese elenco en el juego. `pch_people.py` y `pch_dressed.py` se conservan
únicamente como librería de clases de malla y tejido que usa
`pch_quaternius.py` (`Garment`, `BodyInfo`, el lienzo textil y utilidades). No
generan personajes del juego.

| Parte | Origen | Licencia | Añadido |
|---|---|---|---|
| Clases de malla, `BodyInfo`, `Garment`, lienzo textil y paleta | Autoría propia del proyecto | Propia | 2026-11-14 |
| Utilidades de malla, material de tela y `paint_textile` | Autoría propia del proyecto | Propia | 2026-11-14 |

Los antiguos recursos de MakeHuman, CMU y Rocketbox **no se versionan ni se
usan**. Las cabezas, cuerpos y animaciones del elenco anterior se borraron.

## Vecinos vigentes (2026-12-22)

Las doce personas `pch_*.glb` de `pch_elenco.py`, con sus atlas, y los ocho
atlas `pch_calle_*.webp` (`pch_madre`, `pch_hermana`, `pch_vecino`…) los genera
`campaigns/01_pachacutec/assets/blender/pch_vecinos.py`. Sustituyen a los elencos
descritos arriba, que ya no están en el repositorio.

`pch_chanca` y `pch_cusi` (2026-12-31) salen del mismo generador, con las piezas de
`pch_chancas.py` (trenzas menudas, cordones y manta cruzada, de autoría propia). La
tienda (`pch_tent.glb`), la porra (`pch_prop_club.glb`) y el escudo
(`pch_prop_shield.glb`), del mismo día, son de `pch_models.py` y de autoría propia.
Es una muestra: el juego aún no los usa.

| Parte | Origen | Licencia |
|---|---|---|
| Cuerpo, cara, ojos y pelo | Universal Base Characters (Standard gratuito), Quaternius | CC0 1.0 |
| Ropa, trenzas, gorros, bolsas, atados, ojotas, tupu, telas, cejas y surcos de edad | Autoría propia | Propia |
| Relieve (`pch_*_normal.webp`, 2026-12-24; se importa a 512 desde el 2026-12-30): piel y pelo | Derivado de los mapas de Universal Base Characters | CC0 1.0 (base) + propia |
| Relieve: tejido, pliegues, poros y arrugas; brillo por zonas (`pch_rugosidad.webp`) | Autoría propia | Propia |
| Animaciones | UAL1 y UAL2, Quaternius | CC0 1.0 |
