# Guía visual — campaña 01

**Estado:** aspecto del arrabal aprobado por el responsable sobre imagen (2026-12-22) · **Dirección elegida por el responsable (2026-12-22):** realismo sencillo.

Piedra, barro, paja y tierra con textura de verdad, formas simples y mucha luz. Cada sitio nuevo se aprueba sobre imagen, como el arrabal.

## Materiales

| Material | Color base (sRGB) | Dónde |
|---|---|---|
| Piedra | grises pardos, 0,40–0,52 | muros, pircas, zócalos |
| Barro | 0,55 / 0,43 / 0,31 | enlucidos y juntas |
| Paja | 0,49–0,68, ocre apagado | techos |
| Hierba seca | 0,43 / 0,41 / 0,28 | terreno llano |
| Roca | 0,45 / 0,41 / 0,36 | pendientes |
| Tierra pisada | 0,45 / 0,36 / 0,26 | plazas y caminos |

Todas salen de las mismas texturas CC0 ([licencias](../../../shared_assets/textures/LICENSE.md)) y las reparte `SurfaceMaterials`.

## Presupuesto por pieza

| Pieza | Triángulos | Regla |
|---|---|---|
| Casa | 15 000–20 000 | una malla y un material; la sombra la da una silueta simple |
| Mata de ichu | 260–340 | repetida, sin sombra, hasta 52 m |
| Queñua | 2 650 | repetida |
| Piedra de pirca | menos de 60 | repetida por tramos de 40 m |

## Vecinos

**Estado:** el piloto de tres quedó aprobado por el responsable (2026-12-22). Los 28 vecinos del Cusco llevan modelo y el elenco completo está aprobado («me convence», 2026-12-22).

Doce personas tienen cuerpo y ropa propios. Los 16 vecinos sin nombre se reparten ocho variantes: misma malla que otro vecino, con otra piel, otro pelo y otras telas. Quién es quién está en `pch_elenco.py`.

| Regla | Valor |
|---|---|
| Piezas por persona | una malla y un material |
| Triángulos | menos de 25 000 |
| Color | 1024 × 1024 en el juego (se pinta a 2048); a distancia de conversación se ve igual |
| Relieve | uno por malla, 1024; las variantes usan el de la malla que comparten |
| Brillo | una imagen común: ojos húmedos, piel media, lana mate |
| Colores | lana natural y rojo, ocre y azul apagados |
| Sombra | solo a menos de 40 m, la distancia a la que se mueven |

Los genera `pch_vecinos.py`. La ropa se modela con los brazos bajados y cuelga del cuerpo, no copia la musculatura. Imágenes: [de cerca](img/piloto_vecinos/retratos.jpg) y [gestos](img/piloto_vecinos/gestos.jpg) del piloto, y del elenco los [retratos](img/piloto_vecinos/elenco_retratos.jpg) y los [grupos](img/piloto_vecinos/elenco_grupo.jpg); se repiten con `tests/scenes/capture_vecinos.tscn`.

**Aspecto vigente (2026-12-24):** piel, tela y pelo con relieve, aprobado por el responsable ([antes y después](img/personajes_relieve/antes_despues.jpg)). Las arrugas son relieve, no trazos oscuros. Las imágenes del piloto y del elenco son anteriores.

**Límites conocidos:** las trenzas quedan tiesas al agacharse; solo hay una cabeza base por sexo, con rasgos variados, así que persiste un aire de familia; la boca no se mueve al hablar; el muchacho es un cuerpo adulto a escala, con la cabeza mayor; descansar es un gesto genérico.

**Oficios:** quien trabaja con un objeto tiene su puesto (`WorkSpot`), su gesto y lo que lleva en las manos. Son cinco labores: tejer, moler, escoger grano o lana, acarrear y cosechar, esta solo delante de un huerto ([imagen](img/oficios/todos.jpg)). En la plaza y el santuario se conversa.

## Barrios

**Estado:** los cinco barrios, aprobados (2026-12-23). El trazado de cada barrio es un dato en `data/barrios/`.

| Pieza | Regla |
|---|---|
| Pirca de patio | 1,15 m; piedras sueltas a menos de 34 m, muro liso con textura de piedra más lejos |
| Casa y cocina | modelo detallado a menos de 58 m; silueta de 114–126 triángulos más lejos |
| Barrio entero | desde fuera, siluetas y muros son una sola pieza |
| Suelo pisado | sigue la inclinación del terreno y no refleja |
| Huerto | surcos que siguen la ladera; plantas a menos de 38 m |
| Entradas | huecos de unos 4 m, para que pasen los vecinos |

## Río y vados

**Estado:** aprobados por el responsable (2026-12-23). [Imagen](img/rio/vados.jpg).

| Elemento | Regla |
|---|---|
| Agua | 9 m, de orilla a orilla, 12 cm sobre el suelo; sigue la ladera también a lo ancho |
| Vado de camino | Losas toscas de 1,2 m en filas trabadas, 4,8 m de ancho, 34 cm sobre el fondo |
| Pasaderas | Las mismas piedras, más pequeñas, en 2 m de ancho |
| Orillas | La cara baja hasta el suelo en el último 1,2 m; cantos sueltos a los lados |

## Plaza, acequia y santuario

**Estado:** aprobados por el responsable (2026-12-23). [Antes y después](img/plaza_santuario/antes_despues.jpg) y [otras horas](img/plaza_santuario/horas.jpg).

| Pieza | Regla |
|---|---|
| Plaza | tierra pisada, losas gastadas a ras de suelo y borde de piedras hincadas |
| Acequia | 0,9 m de agua a nivel; el borde de ladera abajo es más alto |
| Cruces | losas donde pasa un camino; el agua va por debajo |
| Terraza | piedra tosca en hiladas a nivel, con talud; lisa a más de 80 m |
| Recinto | zócalo de piedra, barro ocre y paja; nada dorado |
| Piedra tumbada | más oscura que la de muro, porque recibe el sol de lleno |

## Trueque, taller y almacén

**Estado:** aprobados por el responsable (2026-12-23). [Antes y después](img/trueque_taller_almacen/antes_despues.jpg) y [otras horas](img/trueque_taller_almacen/horas.jpg).

| Pieza | Regla |
|---|---|
| Puesto | cuatro palos, techo de paja y tarima de piedra; el frente mira ladera arriba y se entra a ras de suelo |
| Género | cosecha, telas o loza, sobre un poyo de piedra; sin moneda ni balanza |
| Lanas | pardo, crudo y gris; el rojo, solo en franjas |
| Taller | dos casas del arrabal, una pirca baja, dos telares de cintura y un tendedero |
| Almacén | cuatro filas de tres cuartos de piedra que suben con la ladera; puerta baja |
| Costales | lana a rayas, atados con soga; donde los pone la fase del mundo |

## Interiores y objetos

**Estado:** aprobados por el responsable (2026-12-23). Antes y después: [salas](img/interiores_objetos/salas.jpg) y [fosos y objetos](img/interiores_objetos/objetos.jpg).

| Pieza | Regla |
|---|---|
| Sala | piedra a la vista abajo, barro encima, suelo pisado y paja sobre palos; sin techo plano |
| Lecho | poyo de piedra bajo, estera y manta doblada; sin patas ni cabecero |
| Luz | cálida y baja; el fogón manda en su rincón |
| Enseres | arrimados a la pared, con el centro libre para andar |
| Foso abierto | borde de tierra removida, fondo oscuro y piedras |
| Foso cubierto | ramas cruzadas, paja y púas inclinadas hacia fuera |
| Cargas | cada encargo se reconoce por su forma: cántaro, vellones, costal, leña, piedra o grano |

Una sala se dibuja en una sola malla, con el lecho aparte: el tope es de 15 draw calls.

## Llacta

**Estado:** aprobada por el responsable (2026-12-24). [Antes y después](img/llacta/antes_despues.jpg). El trazado es un dato: `data/barrios/s3_llacta.tres`.

| Elemento | Regla |
|---|---|
| Casas | Las mismas 17, en el mismo sitio; la puerta mira a la plaza. El tamaño se ajusta para tapar justo la caja que choca |
| Calle | Un anillo de tierra pisada de 3,2 m tras la primera fila de casas, con ramales a la plaza y a los caminos |
| Corrales, huertos y manantial | Piedra suelta en los corrales, surcos en los huertos y agua a nivel en la pila |
| Paja | No crece en la plaza, el manantial ni la acequia |
| Montaje | A trozos si el jugador está a más de 180 m; de golpe si está más cerca |

## Lo que no se hace

1. Bordes rectos entre camino y hierba.
2. Colores saturados o blancos puros en piedra, paja o plantas.
3. Un modelo que cambie la huella, la colisión o el paso de lo ya jugable.

## Quebrada

**Estado:** aprobada por el responsable (2026-12-26). [Antes y después](img/quebrada/antes_despues.jpg). El trazado es un dato: `data/barrios/s4_quebrada.tres`.

| Elemento | Regla |
|---|---|
| Rocas | Cinco modelos repetidos con giro y tamaño distintos (`RockPile`); lo que mide más de 0,75 m cierra el paso |
| Agua | El arroyo va pegado al suelo, salta en dos caídas a la poza y baja hasta el río |
| Cueva | Se entra andando por el este; dentro, una ofrenda como las de PCH-012 |
| Andenes | Cuatro, de una curva de nivel a la siguiente, con muro de piedra seca y papa |
| Corral de altura | Cerca de piedra seca irregular, con la entrada ladera abajo y los palos apoyados al lado. Sin telas ni enseres de casa. [Imagen](img/quebrada/corral.jpg) |
| Caserío del camino | Casas con la puerta al patio común y vista al valle; era con cerco bajo, huertos con pirca y corral aparte. Piedras sueltas, sin peñas grandes. [Imagen](img/caserio/antes_despues.jpg) |
| Entradas del arrabal | Cada paso, estrechado por muro, cerco o vado, con un foso en medio; el camino principal queda libre. La chacra del agricultor, cercada, junto al vado. [Imagen](img/entradas/entradas.jpg) |
| Queñual | Los troncos no cortan los senderos ni el arroyo |
| Montaje | A trozos si el jugador está a más de 230 m; de golpe si está más cerca |

## Paso

**Estado:** aprobado por el responsable (2026-12-26). [Antes y después](img/paso/antes_despues.jpg). El trazado es un dato: `data/barrios/s5_paso.tres`.

| Elemento | Regla |
|---|---|
| Refugio | Tres muros de piedra y techo de paja, abierto al camino; se entra por una rampa de tierra |
| Mirador | Murete bajo, que no tape el valle |
| Altar | Una piedra larga en pie, cercada de cantos, con ofrendas |
| Montones de piedra | Junto al camino, nunca sobre él |
| Peñas | Las mismas de la quebrada, a 3,2 m o más del eje de cada camino |
| Nieve | Manchas viejas de borde roto, fuera de los senderos; no es clima |
| Montaje | Todas las piedras en una sola zona de dibujo: aquí se ve todo desde todas partes |

## Piloto: antes y después

Mismo sitio y misma hora; a la izquierda, la maqueta.

| Hora | Imagen |
|---|---|
| 7:30 | [mañana](img/piloto_arrabal/manana.jpg) |
| 12:00 | [mediodía](img/piloto_arrabal/mediodia.jpg) |
| 17:00 | [tarde](img/piloto_arrabal/tarde.jpg) |

Se repiten con `tests/scenes/capture_arrabal.tscn`. **Fuera del piloto:** interiores, fosos, la pila del agua y el resto del Cusco, que siguen en maqueta: [plan por zonas](../../../docs/fases/F4-7-arte-del-cusco.md).
