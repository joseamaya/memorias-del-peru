# F4 · 4.3.10 — Las personas y el campamento de Carmenca

**Estado:** **aprobada por el responsable el 2026-12-31** (M1–M8); la muestra (4.3.10a) está hecha y **aprobada en imagen** ese mismo día (§10); 4.3.10b y 4.3.10c esperan a la partida de la batalla (M8) · **Fecha:** 2026-12-31.
**Manda:** la [ficha del bloque 4.3](F4-3-carmenca.md) §5 y §6 y la [guía visual](../../campaigns/01_pachacutec/documentation/guia_visual.md). El criterio ya está fijado: aprobado por ti en imagen, con capturas fijas y medición.
**Qué es:** qué se modela, con qué fuentes, cuánto puede pesar y en qué orden. No hay nada modelado. Las decisiones están en §6.

**Orden:** la ficha del bloque pide que juegues la batalla antes de vestirla. Esa partida sigue pendiente. La muestra de §7 se puede hacer sin ella; lo demás conviene que espere.

## 1. Qué hay hoy

Leído en el código el 2026-12-31:

| Quién o qué | Cómo se ve hoy |
|---|---|
| Guerreros chancas | Una cápsula rojiza con un cono de tela, sin arma a la vista ni animación |
| **Los seis vecinos que pelean contigo** | **También cápsulas.** La ficha del bloque no los nombraba |
| Heridos en la batalla | La misma cápsula, aplastada |
| Cusi Yupanqui | El modelo del principal de la ciudad |
| Sus tres capitanes | Modelos de vecinos del barrio |
| Quienes dejan la ciudad en M03 | Siete cápsulas en fila |
| Campamento chanca | Doce conos lisos |

Un chanca derribado desaparece a los 1,4 segundos.

## 2. Qué se sabe de su aspecto

| Fuente | Qué dice | Qué permite |
|---|---|---|
| Cieza de León, *La crónica del Perú*, cap. XC, ed. Calpe (Madrid, 1922), pp. 289–290 ([texto](https://archive.org/stream/lacrnicadelper00ciez/lacrnicadelper00ciez_djvu.txt)). **Nueva en el proyecto** | Los chancas visten manta y camiseta de lana. Casi todos llevan el pelo largo en trenzas muy menudas, con cordones de lana que caen por debajo de la barba | Reconocerlos por el pelo, no por el color |
| PCH-024 | Hondas, porras y escudos andinos; forma y medidas reconstruidas | Porra con cabeza de piedra y escudo de fibra o madera |
| PCH-030 | Sin caricatura de «bárbaros» y sin insignias incas | Ropa de viaje cuidada; ni pieles, ni pintura, ni cráneos |
| PCH-025, armadura acolchada | Sin fuentes: pendiente | **No se usa** |
| PCH-001 | No hay retratos auténticos de Cusi Yupanqui | Su cara es reconstrucción |
| Bauer, Kellett y Aráoz Silva (2013), caps. 6 y 8 | Nada sobre ropa, pelo ni aspecto | — |

**Dos cautelas:**

- Cieza escribe un siglo después de la batalla y describe a los chancas que él conoció. Llevar ese peinado a 1438 es **reconstrucción**.
- **No he encontrado ninguna fuente sobre tiendas chancas.** Tampoco pude abrir la relación de Jerez sobre el campamento de Atahualpa. La forma de las tiendas sería reconstrucción declarada.

## 3. Cuánto cabe

| Límite | Hoy, peor caso | Tope | Queda |
|---|---|---|---|
| Memoria de vídeo | **235 MB**, medido otra vez el 2026-12-31 | 250 MB | 15 MB |
| Triángulos en batalla | 1,71 M (2026-12-27) | 1,8 M | 0,09 M |
| Dibujos por fotograma, con mapa | 323 (2026-12-31) | 350 | 27 |
| FPS en Medio, con mapa | 59,5–60,1 (2026-12-30) | 60 | **Nada** |

- **Hay sitio en memoria.** Los 249 MB que cita la ficha del bloque son de antes de reducir el relieve de los personajes.
- **Esas medidas ya cuentan catorce combatientes con modelo de vecino, animación y porra.** Cambiarlos por chancas de peso parecido no debería añadir triángulos ni bajar los FPS. Hay que comprobarlo.
- Los FPS del 31 no valen: el equipo estaba ocupado y las pasadas salieron muy dispares.

**Peso previsto.** Una persona con malla propia pesa unos 1,9 MB (0,9 de malla, 0,3 de relieve y 0,7 de color). Otra que comparte malla, 0,7 MB.

| Pieza | Mallas | Colores | MB |
|---|---|---|---|
| Chancas | 2 | 3 | 4,4 |
| Cusi Yupanqui | 1 | 1 | 1,9 |
| Tres capitanes | 1 | 3 | 3,2 |
| Vecinos que pelean y gente de M03 | 0 | 0 | 0 |
| Armas, tiendas y enseres (estimado) | — | — | 1,5 |
| **Total** | **4** | **7** | **11** |

La previsión es de unos 246 MB. **Límite de esta entrega: 247 MB**, para dejar algo a 4.3.12.

## 4. Qué se haría

**Chancas.** Dos cuerpos y tres juegos de color. Pelo largo en muchas trenzas finas, cordones de lana bajo la barba, camiseta y manta recogida para pelear. Lana parda, gris y crema, con poco tinte. Porra en la mano; uno de los dos cuerpos lleva además escudo.

**Que se distingan de un vecino a 15 m,** también para quien no distingue bien los colores: trenzas sueltas frente a la vincha o el gorro de los vecinos, manta cruzada y silueta con porra y escudo. El color ayuda, pero no es la única señal.

**Movimiento.** Andar, correr, golpear, cubrirse, encajar un golpe y caer. Las seis animaciones ya están en las bibliotecas del proyecto; faltan prepararlas y ajustarlas a la porra. **El daño, el alcance y los tiempos no cambian**: el gesto se ajusta a los 0,28 segundos que hoy tarda en salir el golpe.

**Vecinos que pelean.** Usan modelos del elenco ya aprobado, con porra u honda. Los heridos se sientan en el suelo en vez de aplastarse.

**Cusi Yupanqui y sus capitanes.** Un cuerpo propio para él y otro que comparten los tres capitanes, con ropa distinta. Túnica fina y manta, sin corona ni oro: todavía no es inca. Los capitanes siguen sin nombre.

**Quienes se marchan en M03.** Siete personas del elenco con bultos a la espalda. Los tres nobles usan los cuerpos de los capitanes. Andan despacio y nadie mira atrás a la vez.

**Campamento.** Doce tiendas de tela sobre palos y cuerdas, con remiendos y piedras que sujetan el borde. Dentro y alrededor: mantas, leña, piedras de fogón y ollas. Cada tienda conserva **su sitio, su radio y su colisión**, porque la batalla y las pruebas dependen de ello.

## 5. Qué no se haría

- Descargar modelos o añadir addons.
- Cambiar daño, vida, número de enemigos o ritmo.
- Sangre o heridas abiertas.
- Sonido de batalla, que es del bloque 4.7.
- Jefes chancas con nombre, o llamas de carga (PCH-014 sigue sin fuente).

## 6. Decisiones del responsable

### M1 — ¿Se visten también los vecinos que pelean?

**Recomendación: sí.** Unos chancas con cuerpo junto a seis cápsulas se verían peor que ahora. No pesan más en memoria, porque sus modelos ya están cargados.

**Alternativa:** solo los chancas, como decía la ficha.

### M2 — ¿Se reconoce a los chancas por el pelo que describe Cieza?

**Recomendación: sí,** declarado como reconstrucción. Es la única descripción que he encontrado y da una silueta propia.

**Alternativa:** distinguirlos solo por el color de la ropa. Es más barato, pero sin fuente y peor para quien confunde colores.

### M3 — ¿Cuántos chancas distintos?

**Recomendación: dos cuerpos y tres colores,** seis combinaciones para ocho enemigos a la vez.

**Alternativa:** un cuerpo y tres colores. Ahorra 1,2 MB y se nota más que se repiten. Es lo primero que se recorta si algo no cabe.

### M4 — ¿Qué pasa con quien cae?

**Recomendación: cae y se queda en el suelo unos 10 segundos,** cuatro como mucho a la vez, y se retira cuando no lo miras. Desaparecer a los 1,4 segundos se nota mucho con un cuerpo de verdad.

**Alternativa:** que sigan ahí hasta el final de la batalla. Pesa más y cambia el tono; la crueldad que cuenta Cieza ya se trata en la ficha de 4.3.11.

### M5 — ¿Cómo es Cusi Yupanqui?

**Recomendación: un hombre joven, vestido como un principal,** con manta y sin insignias de inca. Se le reconoce por el porte y por quienes lo rodean.

**Alternativa:** dejarle el modelo del principal con otra ropa. Ahorra 1,2 MB, pero compartiría la cara con otro personaje.

### M6 — ¿Cómo son las tiendas?

**Recomendación: tela sobre palos y cuerdas,** como reconstrucción declarada y sin decir en ningún texto que fueran así.

**Alternativa:** abrigos de ramas y paja. Tampoco tienen fuente y se confundirían con las casas del arrabal.

### M7 — ¿Entra aquí la gente que se marcha en M03?

**Recomendación: sí, al final.** Usa cuerpos que ya existirán y no coincide con la batalla. No estaba en la fila de 4.3.10: es una ampliación pequeña.

**Alternativa:** dejarla para el repaso de las misiones de la ciudad.

### M8 — ¿Se hace la muestra antes de que juegues la batalla?

**Recomendación: sí, solo la muestra.** El resto espera a tu partida: si la batalla cambia, cambian las animaciones que hacen falta.

**Alternativa:** hacerlo todo ya y asumir que parte se repita.

## 7. Entrega

| PR | Contenido | Criterio | Prueba |
|---|---|---|---|
| **4.3.10a** Muestra | Un chanca, Cusi Yupanqui y una tienda, fuera del juego | **Lo apruebas en imagen** antes de seguir | Capturas de cerca, a 5 y a 15 m, junto a un vecino |
| **4.3.10b** La batalla | Todos los chancas, los vecinos que pelean, los heridos y sus animaciones | No queda ninguna cápsula; el combate da los mismos resultados | Pruebas de batalla sin cambiar sus valores; capturas; medición con mapa |
| **4.3.10c** El resto | Capitanes, campamento y gente de M03 | Mismas huellas de las tiendas; el discurso no pasa de 1,2 M de triángulos | Recorridos del mirador y del campamento; capturas; medición |

En cada PR: ficha histórica nueva para lo que se modele, y `LICENSE.md` al día.

**Si no cabe,** se recorta en este orden: segundo cuerpo de chanca, escudo como pieza aparte, enseres del campamento, cuerpo propio de los capitanes. La gente de M03 no compite: no coincide con la batalla.

## 8. Riesgos

| Riesgo | Qué se hace |
|---|---|
| Los FPS ya están en el límite de 60 | Se mide antes y después en el mismo sitio. Si baja más de 0,5 FPS, se recorta |
| Muchas trenzas finas suman triángulos | Unas pocas son malla y el resto, relieve. Límite de 25.000 por persona, como los vecinos |
| Las trenzas quedan tiesas al agacharse, como ya pasa hoy | Se dejan cortas por la espalda y se mira en la caída |
| Los golpes dejan de leerse a tiempo | El gesto empieza cuando hoy empieza el ataque; lo juzgas tú jugando |
| El discurso ya va a unos 50 FPS y pesa 1,08 M de triángulos | Los cuerpos nuevos no pueden pesar más que los que sustituyen |

**Sin verificar:** todo lo de §4 es un plan. El peso de las piezas es una previsión a partir de tres modelos actuales. No se ha medido en Windows ni en otra gráfica.

**Clasificación:** el aspecto de los chancas, de Cusi Yupanqui, de los capitanes y del campamento es reconstrucción (R), aunque el peinado y las prendas se apoyen en Cieza.

## 9. Hoja de respuesta

| # | Recomendación del agente | Veredicto |
|---|---|---|
| M1 | Vestir también a los vecinos que pelean | Aceptada |
| M2 | Reconocer a los chancas por el pelo que describe Cieza | Aceptada |
| M3 | Dos cuerpos y tres colores | Aceptada |
| M4 | Quien cae se queda unos 10 segundos | Aceptada |
| M5 | Cusi Yupanqui, joven, sin insignias | Aceptada |
| M6 | Tiendas de tela sobre palos | Aceptada |
| M7 | La gente de M03, al final de esta entrega | Aceptada |
| M8 | La muestra ya; el resto, después de tu partida | Aceptada |

Respondida el 2026-12-31.

## 10. La muestra (4.3.10a)

**Estado:** hecha y **aprobada por el responsable el 2026-12-31**, en imagen. [Imagen](../../campaigns/01_pachacutec/documentation/img/carmenca_arte/muestra.jpg). El juego no la usa todavía.

| Pieza | Triángulos | Memoria |
|---|---|---|
| Chanca | 24.788 | 2,0 MB |
| Cusi Yupanqui | 21.786 | 1,9 MB |
| Tienda | 4.236 | sin textura propia |
| Porra y escudo | 350 y 704 | sin textura propia |

- **Memoria:** como se preveía en §3.
- **Triángulos:** el chanca tiene unos 3.000 más que un vecino, por las trenzas. Ocho, con su sombra, sumarían como mucho 0,05 M a los 1,71 M de la batalla. El tope es 1,8 M. Se mide en 4.3.10b.
- **Sin medir:** FPS con ellos peleando. Las posturas de la imagen son fotos fijas de clips del proyecto; aún no hay animación de combate.
- **Conocido:** las trenzas son rígidas; el chanca, Cusi Yupanqui y los vecinos comparten cabeza base y se nota el parecido; las manos quedan abiertas cuando no pelean, aunque lleven porra.

**Un fallo antiguo, encontrado al hacerla:** la ropa de los doce vecinos se reparte mal entre los huesos de la espalda y hace un pequeño escalón en el pecho. En ropa lisa no se nota. Los dos modelos nuevos ya no lo tienen; los vecinos aprobados no se han tocado.
