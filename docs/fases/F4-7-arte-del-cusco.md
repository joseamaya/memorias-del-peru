# F4 · Bloque 4.7 — Arte del resto del Cusco

**Estado:** **aprobado por el responsable** (K1, K2 y K3 según lo recomendado); Z1 aprobada el 2026-12-23; Z2 aprobada el 2026-12-23; Z3 aprobada el 2026-12-23; Z4 aprobada el 2026-12-23; Z5 aprobada el 2026-12-23. Las cinco zonas están aprobadas; el cierre espera la fusión de los PR y la partida del responsable · **Fecha:** 2026-12-22, actualizado el 2026-12-23.
**Manda:** [ficha de F4](F4-produccion-campana-01.md) §3 (bloque 4.7) y la [guía visual](../../campaigns/01_pachacutec/documentation/guia_visual.md).
**Ya aprobado:** el arrabal y los 28 vecinos.

## 1. Punto de partida

![Plaza, santuario, mercado, ayllus, taller y almacén en maqueta](../../campaigns/01_pachacutec/documentation/img/cusco_maqueta/hoy.jpg)

*De izquierda a derecha y de arriba abajo: plaza, santuario, mercado, ayllus, taller y almacén. 10:00.*

| Pieza en maqueta | Cantidad |
|---|---|
| Casas de los ayllus | 26 |
| Casas del taller | 2, más tres postes que hacen de telar |
| Puestos de trueque | 6 |
| Depósitos del almacén | 4 |
| Santuario del Sol | 1: terraza, escalinata, muros y recinto |
| Plaza y acequia | 1 y 1 |
| Interiores | 4: casa de Yauri, casa de Chanan, taller y casa del ayllu |
| Fosos | 4 |

**Lo que se ve en las fotos:** el problema no son solo las cajas. Las casas están en cuadrícula, cada 30 m, sobre hierba sin calles, patios ni huertos. Con textura seguirían pareciendo casetas en un prado.

**Margen medido** (Medio, 1080p, `noticia`, 2026-12-22, una pasada):

| | Hoy | Límite |
|---|---|---|
| Draw calls, peor punto | 172 | 350 |
| Triángulos, peor punto | 0,78 millones | 1,2 millones |
| Memoria de vídeo | 230 MB | 250 MB |
| FPS medio | 89,9 | 60 como mínimo |

Hay dos cosas escasas. **Memoria:** quedan 20 MB, así que se reutilizan las texturas y los materiales ya cargados. **Triángulos:** 28 casas como las del arrabal (unos 17 000 cada una) sumarían hasta 0,48 millones si se vieran todas a la vez, y se pasaría el límite; las lejanas necesitan una versión sencilla.

## 2. Decisiones del responsable

### K1 — ¿Solo vestir las casas, o también agruparlas en barrios?

| Opción | Qué se ve | Coste |
|---|---|---|
| **A. Agrupar (recomendada)** | Las 28 casas se quedan donde están. Alrededor se levantan pircas de patio, cocinas y depósitos pequeños, huertos y senderos entre puertas | Hay obstáculos nuevos: se recalculan los caminos de los vecinos y se repiten sus pruebas |
| B. Solo vestir | Casas como las del arrabal, igual de separadas | Menos trabajo y ningún cambio en lo jugable, pero la ciudad sigue vacía |

En las dos se conservan puertas, misiones, puntos de interés y partidas guardadas. El trazado de los patios es reconstrucción (R) y se registra como tal.

### K2 — ¿Cómo es el recinto del santuario?

Hoy es un bloque dorado, aprobado en la ficha [PCH-027](../../campaigns/01_pachacutec/documentation/registro_historico.md) como reconstrucción.

**Recomendación:** piedra y barro ocre con techo de paja, más grande y cuidado que una casa, y sin oro en la fachada. La misma ficha pide un santuario modesto y reserva el «recinto de oro» para la obra posterior a 1438; así el cambio se notará si la campaña llega a mostrarla. **Alternativa:** conservar un detalle dorado, como una franja en el muro.

### K3 — ¿Por dónde se empieza?

**Recomendación:** por el grupo de casas del sudeste, alrededor de la casa del ayllu. Es una muestra pequeña de K1: se aprueba sobre imagen antes de repetirla en el resto. **Alternativa:** plaza y santuario, que lucen más pero no responden a si la ciudad deja de parecer vacía.

## 3. Zonas y orden

Una zona es una rama y un PR. Ninguna empieza sin el visto bueno de la anterior sobre imagen.

| Zona | Qué entra | Se acepta cuando |
|---|---|---|
| **Z1. Muestra: ayllu del sudeste** | Las casas de alrededor de (75, 75), con lo que se decida en K1 | Apruebas las fotos; los vecinos llegan a sus sitios; medido |
| **Z2. Los demás ayllus** | El resto de las 26 casas, sin dos grupos iguales | Igual que Z1, en todos los grupos |
| **Z3. Plaza, acequia y santuario** | Suelo de tierra y piedra, canal con borde, terraza y recinto | La escalinata apoya en el suelo y se sube andando; medido |
| **Z4. Trueque, taller y almacén** | Puestos con techo de paja y género, telares, depósitos y costales | Misiones y encargos de esos sitios se completan igual |
| **Z5. Interiores y objetos** | Las cuatro salas, sus residentes a la vista, fosos, pila del agua y cargas de los encargos | Entrar, dormir, guardar y cargar funcionan; los fosos se leen abiertos y cubiertos |

### Z1 — resultado (2026-12-23)

Nueve casas, de (45, 45) a (105, 105), en siete patios. Imágenes: [antes y después](../../campaigns/01_pachacutec/documentation/img/barrio_sudeste/antes_despues.jpg) y [recorrido](../../campaigns/01_pachacutec/documentation/img/barrio_sudeste/recorrido.jpg). Medición en [docs/08](../08_entorno_y_rendimiento.md).

### Z2 — resultado (2026-12-23)

Diecisiete casas en cuatro barrios: sudoeste (8), nordeste (4), este (3) y ladera del este (2). Con esto están vestidas todas las viviendas de los ayllus. [Recorrido](../../campaigns/01_pachacutec/documentation/img/barrios_cusco/recorrido.jpg).

### Z3 — resultado (2026-12-23)

Plaza, acequia con dos pasos, camino de losas, terraza con escalinata y recinto. Imágenes: [antes y después](../../campaigns/01_pachacutec/documentation/img/plaza_santuario/antes_despues.jpg) y [otras horas](../../campaigns/01_pachacutec/documentation/img/plaza_santuario/horas.jpg).

| Criterio | Resultado |
|---|---|
| La escalinata apoya en el suelo | Sí: nace en el lado más bajo de su pie |
| Se sube andando | Sí: 9,0 m en 7 segundos, y se entra en la terraza (`sanctuary_check`) |
| Medido | Medio 1080p, `noticia`: 71 FPS, 267 draw calls, 218 MB |

**Cambia lo jugable:** antes la escalinata acababa en el aire y contra un muro cerrado, así que a la terraza no se entraba. Ahora sí. Los vecinos la rodean.

**Margen que queda para Z4 y Z5:** 83 draw calls, 0,42 millones de triángulos y 32 MB de memoria de vídeo.

### Z4 — resultado (2026-12-23)

Seis puestos, taller con dos telares y tendedero, y cuatro filas de almacén. Imágenes: [antes y después](../../campaigns/01_pachacutec/documentation/img/trueque_taller_almacen/antes_despues.jpg) y [otras horas](../../campaigns/01_pachacutec/documentation/img/trueque_taller_almacen/horas.jpg).

| Criterio | Resultado |
|---|---|
| Misiones y encargos se completan igual | Sí: las pruebas de la mañana, los encargos, la manta y la cuenta del almacén pasan sin cambiar sus datos de juego |
| Se llega y se entra | Sí: a los seis puestos y a los doce cuartos (`trade_check`) |
| Medido | Medio 1080p: 71 FPS en `noticia` y 62 en `guerra`, 278 draw calls, 223 MB |

**Cambia lo jugable:** los puestos eran cajas macizas y ahora se entra bajo la paja. Puestos y almacén se recortan del navmesh: antes una ruta de vecino podía atravesarlos.

**Sigue en maqueta, es de Z5:** las cargas de los encargos, como la caja junto al almacén y la de la puerta del taller, y la manta terminada que cuelga del tendedero.

**Margen que queda para Z5:** 72 draw calls, 0,42 millones de triángulos y 27 MB de memoria de vídeo. En `guerra`, solo 2 FPS sobre el objetivo.

### Z5 — resultado (2026-12-23)

Las cuatro salas, los fosos, la pila del agua, las cargas de los encargos, los atados, las casas cerradas y la manta terminada. Imágenes, antes y después: [salas](../../campaigns/01_pachacutec/documentation/img/interiores_objetos/salas.jpg) y [fosos y objetos](../../campaigns/01_pachacutec/documentation/img/interiores_objetos/objetos.jpg).

| Criterio | Resultado |
|---|---|
| Entrar, dormir, guardar y cargar funcionan | Sí: `interiors_check`, las pruebas de la casa familiar, los encargos, los fosos y el guardado pasan |
| Los fosos se leen abiertos y cubiertos | Sí, a juicio del responsable sobre las imágenes (2026-12-23) |
| Medido | Medio 1080p: 71 FPS en `noticia` y 64 en `guerra`, 275 draw calls, 0,83 millones de triángulos, 226 MB |
| Interiores | Entre 2 y 10 draw calls por sala; el tope es 15 |

**Cambia lo jugable, poco:** el asiento ya no está delante de la puerta de salida. Los fosos siguen la pendiente. Colisiones, puntos de uso, banderas e IDs no cambian.

**Límite del terreno:** no se cava. El hoyo es un borde de tierra removida de medio metro con el fondo oscuro, no un agujero bajo el suelo.

**Sin modelo:** la puerta de salida de cada sala sigue siendo un marco liso.

### Oficios — muestra (2026-12-23)

Pedida por el responsable al ver que los vecinos se agachan sin nada delante. Tres puestos: telar, batán y acarreo. [Imagen](../../campaigns/01_pachacutec/documentation/img/oficios/muestra.jpg).

| Criterio | Resultado |
|---|---|
| Se entiende qué hace cada uno | Sí, a juicio del responsable (2026-12-23) |
| Nadie comparte puesto y las manos caen sobre la labor | Sí: `test_work_spots` |
| Medido | Solo llamadas de dibujo: entre 73 y 120 junto a los tres puestos. FPS sin medir |

### Oficios — todos (2026-12-23)

Tras la muestra, el responsable pidió seguir con todos. Son 26 puestos en la calle y uno para la casa de Yauri. [Imagen](../../campaigns/01_pachacutec/documentation/img/oficios/todos.jpg).

| Dónde | Qué se hace |
|---|---|
| Taller | Tejer en dos telares y escoger lana |
| Mercado | Moler, escoger grano y llevar cántaros |
| Almacén | Llevar costales y escoger grano |
| Ayllus, patios y puerta sur | Cosechar delante de las matas; en el ayllu este, también moler y escoger grano |
| Arrabal y camino del oeste | Llevar leña y costales, moler y escoger grano |
| Casa de Yauri | Escoger grano |
| Plaza y santuario | Conversar: nadie trabaja la tierra |

| Criterio | Resultado |
|---|---|
| El aspecto convence | Sí, a juicio del responsable sobre la imagen y los vídeos (2026-12-23) |
| Nadie se agacha sin nada delante | Sí: `test_work_spots` exige puesto a todo trabajo en la calle |
| Nadie comparte puesto | Sí, en cada fase, jornada y media hora: `test_work_spots` |
| Los puestos y los recorridos de carga están despejados | Sí: `day_turns_check` |
| Medido | Medio, `noticia`: 71,2 / 68,2 / 70,9 FPS, igual que sin los oficios. 67,6 en `guerra`. Hasta 279 llamadas de dibujo de 350. [Detalle](../08_entorno_y_rendimiento.md) |

### Los vados del río

El río separa el arrabal de la plaza y no había por dónde cruzarlo. [Imagen](../../campaigns/01_pachacutec/documentation/img/rio/vados.jpg).

| Lugar | Función | Medida |
|---|---|---|
| Camino principal, junto al arrabal | Entrada a la ciudad | 4,8 m de ancho |
| Ruta del río, al oeste | Atajo hacia la llacta | 4,8 m |
| Calle del arrabal | De las casas a la plaza | 2 m, pasaderas |

| Criterio | Resultado |
|---|---|
| El aspecto convence | Sí, a juicio del responsable sobre la imagen (2026-12-23) |
| Ningún vecino cruza por el agua | Sí, en las 88 rutas que cruzan el río: `river_check` |
| El jugador pasa andando cada vado, de ida y de vuelta | Sí: `river_check` |
| El agua se apoya en el cauce | Sí: 0,38 m como mucho sobre el suelo, en toda la región |
| Medido | Medio, en calma: 70,8 y 70,1 FPS en `noticia`; 71,0 y 70,9 en `guerra`. Igual que sin los vados. Hasta 280 llamadas de dibujo de 350. Bajo, sin medir. [Detalle](../08_entorno_y_rendimiento.md) |

### La llacta (S3)

Encargo del responsable del 2026-12-24, adelantado del bloque 4.4: solo el arte. [Imagen](../../campaigns/01_pachacutec/documentation/img/llacta/antes_despues.jpg).

| Criterio | Resultado |
|---|---|
| El aspecto convence | Sí, a juicio del responsable sobre la imagen (2026-12-24) |
| Las casas tapan su colisión y la calle no pisa ninguna | Sí: `test_llacta_art` |
| Las rutas y el paso siguen libres | Sí: `llacta_blockout_check` |
| Medido, Medio a 1080p real | 63,0 y 63,5 FPS, 217 draw calls, 0,75 millones de triángulos, 244,5 MB. [Detalle](../08_entorno_y_rendimiento.md) |

**Hallazgo:** con ese método de medida el Cusco daba 47,5 FPS, por debajo de los 60. Corregido el 2026-12-26: 67,9 FPS. [Detalle](../08_entorno_y_rendimiento.md).

### La quebrada (S4)

Mismo encargo, también adelantado del 4.4: solo el arte. [Imagen](../../campaigns/01_pachacutec/documentation/img/quebrada/antes_despues.jpg).

| Criterio | Resultado |
|---|---|
| El aspecto convence | Sí, a juicio del responsable sobre la imagen (2026-12-26) |
| Los senderos se recorren, también hasta dentro de la cueva | Sí: 14 recorridos de ida y vuelta con un cuerpo como el del jugador, con un guion de un solo uso. `test_quebrada_art` vigila los árboles |
| La navegación rodea poza, cueva, andenes y refugio | Sí: `route_network_check` y `region_walkthrough_check` |
| Nada flota ni queda enterrado | Sí: `blockout_float_audit` |
| Medido, a 1080p real | Medio 74,0 y 65,3 FPS; Bajo 59,4 y 58,6, con otro programa ocupando el equipo. 167 draw calls de 180. [Detalle](../08_entorno_y_rendimiento.md) |

**Corral de altura**, añadido el 2026-12-26. [Imagen](../../campaigns/01_pachacutec/documentation/img/quebrada/corral.jpg).

| Criterio | Resultado |
|---|---|
| El aspecto convence | Sí, a juicio del responsable sobre la imagen (2026-12-26) |
| Se entra y se sale andando, y el muro cierra | Sí: ida y vuelta a los dos recintos y 12 direcciones contra el muro del grande, con el jugador real y un guion de un solo uso. `test_quebrada_corral` vigila los huecos |
| Se descubre y queda en el diario | Sí: POI-32, en `poi_discovery_check` |
| Medido, a 1080p real | Medio 64,0 FPS; Bajo 72,3. 177 draw calls de 180. [Detalle](../08_entorno_y_rendimiento.md) |

**Fuera:** recoger recursos y las llamas.

### El paso (S5)

Mismo encargo, también adelantado del 4.4: solo el arte. [Imagen](../../campaigns/01_pachacutec/documentation/img/paso/antes_despues.jpg).

| Criterio | Resultado |
|---|---|
| El aspecto convence | Sí, a juicio del responsable sobre la imagen (2026-12-26) |
| Los caminos se recorren, también hasta dentro del refugio y al mirador | Sí: nueve tramos con el jugador real, con un guion de un solo uso. `test_paso_art` vigila los montones de piedra |
| La navegación rodea el refugio y el altar | Sí: `route_network_check` y `region_walkthrough_check` |
| Nada flota ni queda enterrado | Sí: `blockout_float_audit` |
| Medido, a 1080p real | Medio 67,4 y 67,1 FPS; Bajo 76,1. 150 draw calls de 150, sin margen. [Detalle](../08_entorno_y_rendimiento.md) |

**Fuera:** niebla, viento, nieve según la estación y gente en el paso.

### El caserío del camino (S7)

El caserío que preveía el mapa conceptual. En la quebrada no hay suelo de 10° o menos para casas; el responsable eligió un rellano natural entre la llacta y la quebrada, con sector propio. [Imagen](../../campaigns/01_pachacutec/documentation/img/caserio/antes_despues.jpg).

| Criterio | Resultado |
|---|---|
| El aspecto convence | Sí, a juicio del responsable sobre la imagen (2026-12-26) |
| Las casas están en suelo casi llano | Sí: 8,2° la peor, en `test_house_ground` |
| Se llega andando y ninguna casa se atraviesa | Sí: del camino al patio, al corral y a la era, y contra las siete construcciones, con el jugador real y un guion de un solo uso. `test_caserio` vigila puertas y senderos |
| Se descubre y queda en el diario | Sí: POI-33, en `poi_discovery_check` |
| La navegación lo rodea y enlaza con los vecinos | Sí: `route_network_check` y `region_walkthrough_check` |
| Nada flota | Sí: `blockout_float_audit` |
| Medido, a 1080p real | Medio 71,0 FPS; Bajo 84,3. 219 draw calls de 220. [Detalle](../08_entorno_y_rendimiento.md) |

**Fuera:** vecinos, rutinas, diálogos, interiores y animales.

## 4. Límites

- **Se para y se consulta** si una zona rompe cualquiera de los límites de §1.
- Sin descargas ni addons: modelos con script de Blender y las texturas CC0 del repositorio.
- No se tocan misiones, diálogos ni las casas ya aprobadas del arrabal.
- **Fuera:** los demás sectores (salvo el arte de la llacta, la quebrada, el paso y el caserío, pedido después), el audio y Carmenca (4.3), que necesita su propio detalle.

## 5. Riesgos

| Riesgo | Qué se hace |
|---|---|
| Las casas pasan el límite de triángulos | La versión sencilla para lejos se hace y se mide en Z1, antes de repetir casas |
| Un patio corta el paso de un vecino o de una misión | Se recorren todas las rutas entre anclas antes de abrir el PR |
| Una partida guardada deja al jugador dentro de una pirca nueva | Prueba de carga con posiciones dentro de los patios |
| Los barrios se ven repetidos | Varios trazados de patio; se revisa en Z2 desde la plaza |

## 6. Sin verificar

El margen sale de una sola pasada en este equipo. El coste real de los patios no se conoce hasta medir Z1.
