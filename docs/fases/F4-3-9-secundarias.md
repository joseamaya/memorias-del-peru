# F4 · 4.3.9 — Lo que queda por decidir en el arrabal

**Estado:** **aprobado por el responsable el 2026-12-30** (T1–T8); **4.3.9a, 4.3.9b y 4.3.9c hechas** el 2026-12-30, sin prueba humana · **Fecha:** 2026-12-30.
**Manda:** la [ficha del bloque 4.3](F4-3-carmenca.md) §4 y [docs/11](../11_diseno_de_mundo.md) §8.4: dos secundarias, un encargo, dos acontecimientos y tres lugares. Eso ya está aprobado y no se vuelve a preguntar.
**Qué es:** el guion de esas piezas y el plan de entrega. Las decisiones están en §7 y sus veredictos en §11.

**Orden:** la prueba humana de la batalla **sigue pendiente**. Este guion se puede aprobar sin ella, pero conviene jugarla antes de programarlo: si cambia la batalla, cambian los fosos y los heridos.

## 1. Qué se añade

| Pieza | Cuándo | Qué hace el jugador |
|---|---|---|
| `s02_turno`, «El turno que queda libre» | Desde el día siguiente a la batalla | Pregunta a dos personas y decide quién riega la chacra del agricultor |
| `s02_reproche`, «Lo que no dijiste» | Desde el día siguiente | Responde por lo que contó o calló en M02 |
| Encargo: agua para los heridos | Los tres días en que hay heridos | Lleva un cántaro, una vez al día |
| Reparar un foso hundido | Desde la batalla | Lo vuelve a tapar |
| Acontecimiento: la bajada | La mañana de la batalla | Ve el polvo en la cuesta |
| Acontecimiento: la noche sin fuegos | La primera noche tras ganar | Ve la loma a oscuras |
| Tres lugares | Después de la batalla | Los descubre al llegar |

Nada de esto es obligatorio ni bloquea la fase 3.

## 2. Lo que se ha encontrado al contrastarlo

Leído en el código y en los datos el 2026-12-30:

| Hallazgo | Qué implica |
|---|---|
| **La acequia no llega a la chacra.** Pasa a unos 75 m, al otro lado del río; el río, en cambio, corre a unos 10 m del cerco | La chacra se riega a cántaros desde el río. Encaja con lo que dice la molendera si el agua fue para la chacra: «Hoy se la habría llevado yo misma, en cántaros» |
| **Chanan prometió estar delante.** En M02 dice: «Algún día nos preguntarán por qué callamos, y tendrás que estar delante» | El reproche ocurre con ella presente |
| **Un lugar no puede pedir «después de la batalla».** Solo sabe de fases del mundo, y la fase `guerra` empieza antes de la víspera | Hace falta una condición nueva en los lugares, o el campamento «vacío» se podría descubrir con los chancas dentro |
| **Un encargo tampoco sabe caducar.** Los seis de hoy se abren al acabar M01 y no se cierran | Hace falta una condición nueva en los encargos |
| **No hay pircas rotas que arreglar.** La batalla no rompe ninguna, y el muro de la pausa se retira al terminar | La ficha del bloque hablaba de «fosos y pircas»: quedan solo los fosos |
| **El anciano y el muchacho no tienen ninguna conversación**, aunque llevan en la calle desde el principio | Pueden ser la familia del reproche sin añadir a nadie |

## 3. `s02_turno` — El turno que queda libre

**Contexto:** la chacra se seca desde el segundo día. **Conflicto:** hay dos personas que la regarían, y las dos por algo que no es la papa. **Decisión:** quién. **Consecuencia:** se ve en la chacra y en quién deja de estar en otro sitio.

**1. Chanan lo pide**, en el arrabal, al preguntarle:
> Hay una chacra sin nadie. Si pregunto yo, me dirán lo que quiero oír. Pregunta tú.

**2. La molendera**, según cómo acabó el turno del agua:

| El agua fue | Dice |
|---|---|
| Para la molienda | Me diste el agua cuando él vivía. Ahora me toca devolverla. La riego yo. |
| Para la chacra | Si ahora se seca, ¿para qué me quedé sin harina? La riego yo. |
| Por turnos | Su turno sigue ahí. Lo riego yo y no le debo nada a nadie. |
| Sin decidir | No llegamos a arreglarlo. Déjame regarla. Es tarde, pero la tierra no lo sabe. |

**3. El vecino del vado**, por la mañana, en la chacra:
> Sé en qué surco se quedó. Si hay que regarla, que no sea alguien que la mire de lejos. Pero no es mía, y no quiero que lo parezca.

**4. La decisión**, con Chanan. Las dos primeras opciones aparecen cuando se ha hablado con esa persona.

| Yauri dice | Chanan contesta | Qué cambia |
|---|---|---|
| Que la riegue la molendera. | Molerá menos. Que lo sepan los que esperan harina. | La chacra revive en dos días. Por la tarde ella está allí y su batán, vacío |
| Que la riegue el vecino del vado. | Bien. Pero que nadie diga que es suya. Todavía no. | La chacra revive en dos días. Él pasa allí el día entero y falta en la calle |
| Que descanse este año. | Entonces la veremos secarse. También es una manera de acordarse. | La chacra sigue seca. Nadie toca la herramienta |
| Aún no lo sé. | No tardes. La tierra no espera a que nos pongamos de acuerdo. | Nada; se puede volver |

**La herramienta** sigue en el surco en los tres casos. Nadie la usa.

**En el diario:**

| Final | Texto |
|---|---|
| Encargo | La chacra del agricultor se está secando. Chanan quiere que pregunte quién la regaría: la molendera, junto a los puestos, y el vecino que peleó en el vado, que va por las mañanas. |
| Molendera | La molendera riega la chacra del agricultor con agua del río. Muele menos y no se queja. |
| Vecino | El vecino que estuvo con él riega la chacra. Dice que no es suya. |
| Descanso | Este año no se riega la chacra del vado. |

## 4. `s02_reproche` — Lo que no dijiste

**Quién:** el **anciano del ayllu** y el **muchacho del arrabal**. Que sean abuelo y nieto es nuevo, y es ficción.
**Dónde:** en el arrabal, con Chanan al lado y el muchacho cerca, desde el día siguiente.

### Si en M02 se calló

> **Anciano:** Chanan lo sabía. Tú también. Yo no tenía adónde ir, pero el muchacho sí. ¿Por qué no me lo dijiste?

| Yauri dice | El anciano contesta | Qué cambia |
|---|---|---|
| Tendría que habértelo dicho. | Sí. Con eso no se arregla. Pero ya no tengo que preguntarlo otra vez. | Los dos siguen en el arrabal y saludan |
| No quise dar miedo a nadie. | El miedo era mío. No tenías que guardármelo. | Siguen en el arrabal, pero el anciano ya no contesta |
| Fue Chanan quien decidió callar. | Ella me lo ha dicho a la cara. Tú me lo dices señalándola. | Se lleva al muchacho a su ayllu: falta en la calle |

Chanan, después de la tercera:
> Lo callamos los dos. Dilo así la próxima vez.

### Si en M02 se contó a todos

> **Anciano:** Lo dijiste, y mi hijo se fue esa misma noche. El muchacho no quiso ir con él. ¿Volverías a decirlo?

| Yauri dice | El anciano contesta | Qué cambia |
|---|---|---|
| Sí. Teníais que saberlo. | Eso le dije yo a mi hijo. Luego cerré la puerta. | Los dos siguen en el arrabal y saludan |
| No lo sé. | Bien. Los que lo saben todo me cansan. | Igual que la anterior |
| Ojalá se hubiera quedado. | ¿Para qué? ¿Para contarlo también? | El anciano espera por las tardes en el camino del oeste |

**Partida antigua, sin decisión en M02:** la secundaria no aparece. No hay nada que reprochar.

**En el diario:**

| Caso | Texto |
|---|---|
| Se calló | El anciano del ayllu me preguntó por qué no le dije lo que vi en Carmenca. Chanan estaba delante. |
| Se contó | El hijo del anciano se marchó la noche en que conté lo de Carmenca. El muchacho se quedó. |

## 5. El encargo, los fosos y los acontecimientos

**Agua para los heridos.** Un cántaro junto a la pila del arrabal, que se lleva a los que están junto a las casas. Aparece con los heridos y se va con ellos.

| Momento | Texto |
|---|---|
| Coger | Llenar un cántaro para los heridos |
| Lo que se lleva | Llevas agua para los heridos. Están junto a las casas del arrabal. |
| Dejar | Dejar el agua |
| Gracias | Beben todos. El último guarda un poco para luego. |

**Reparar un foso hundido.** Rótulo: «Volver a tapar el foso». Gasta una hora y media, como en la víspera, y el foso queda cubierto.

**La bajada.** La mañana de la batalla, desde el arrabal, se ve polvo sobre la loma de Carmenca hasta que se sale por el oeste. Aviso, una sola vez:
> Hay polvo en la cuesta. Ya bajan.

**La noche sin fuegos.** La primera noche tras ganar, tres vecinos salen a la entrada del oeste y miran hacia arriba. Aviso, una sola vez y solo en el arrabal:
> En Carmenca no hay ningún fuego.

Quien duerma antes de que anochezca no lo ve. No se le guarda para otro día.

## 6. Los tres lugares

| ID | Nombre | Sector | Texto del diario |
|---|---|---|---|
| POI-34 | La entrada del oeste | S1 | Por aquí quisieron entrar. La pirca aguantó, y la gente también. |
| POI-35 | El campamento vacío | S2 | Las tiendas siguen en pie y no hay nadie. Se fueron con lo que llevaban. |
| POI-36 | La chacra del vado | S1 | Papa y quinua junto al río. El agricultor no quiso dejarla. |

Se descubren al llegar, sin marcador, y solo después de ganar. El campamento se queda como está; su arte es de 4.3.10. Lo que Cieza cuenta de los cuerpos va en la Memoria con 4.3.11.

**Para ajustar:** POI-36 dice «no quiso dejarla». Si se decide regarla, el texto sigue valiendo.

## 7. Decisiones del responsable

### T1 — ¿Puede regarla Yauri?

**Recomendación: no.** En la fase 3 deja la ciudad, y la chacra quedaría otra vez sin nadie. Además, ofrecerlo lo convierte en la respuesta evidente y las otras dejan de pesar.

### T2 — ¿Hay una respuesta buena en el turno?

**Recomendación: no.** Regarla cuesta harina o cuesta un vecino en la calle; dejarla secar no se castiga. Ningún texto da la razón.

**Alternativa:** que la cosecha cuente en la fase 4. Da más peso, pero obliga a diseñar ahora algo de un bloque que no se ha abierto.

### T3 — ¿Son el anciano y el muchacho la familia del reproche?

**Recomendación: sí.** Llevan en la calle desde el principio y nadie ha hablado nunca con ellos. Usarlos no cuesta rendimiento. El parentesco es canon nuevo y lo decides tú.

**Alternativa:** la vecina de la pirca. Ya tiene conversaciones y su propia historia, y se pisarían.

### T4 — ¿Puede marcharse el muchacho?

**Recomendación: sí,** en una de las seis respuestas. Se va con su abuelo al otro lado de la ciudad, no desaparece. Es la única consecuencia que se nota sin hablar con nadie.

### T5 — ¿Llevar agua cura antes a los heridos?

**Recomendación: no.** Aprobaste tres días (A3) y se quedan en tres. El encargo se agradece y se recuerda.

**Alternativa:** que con agua se levanten un día antes. Es fácil, pero premia con que haya menos que ver.

### T6 — ¿Para qué sirve reparar un foso?

**Recomendación: para nada más que verlo reparado.** La segunda batalla es en Xaquixaguana y el arrabal no se vuelve a atacar. Es el oficio de Yauri y una elección del jugador, sin premio ni aviso que lo prometa.

**Alternativa:** quitarlo de esta entrega y dejar los fosos hundidos. Es lo más barato.

### T7 — ¿Valen los textos de §3 a §6?

Son canon y los decides tú, sobre todo las respuestas del anciano.

### T8 — ¿Cuándo pelea Chanan en la segunda entrada?

La ficha del bloque dice que «Chanan Cury Coca aguanta» allí, y sigue sin estar hecho ni asignado. **Recomendación: en 4.3.12,** con el equilibrio y después de tu partida, porque un aliado más cambia lo que cuesta ese momento.

**Alternativa:** una entrega propia antes de 4.3.10.

## 8. Estado y persistencia

| ID | Tipo | Valores |
|---|---|---|
| `s02_turno` | Bandera | 1 molendera, 2 vecino, 3 descanso |
| `s02_turno_dia` | Bandera | Día de la decisión: de ahí sale cuánto ha revivido la chacra |
| `s02_reproche` | Bandera | 1–3 si se calló, 4–6 si se contó |
| `encargo_heridos` | Bandera y cambio, como los demás encargos | Último día y total |
| `defensa_1`…`defensa_4` | Cambio que ya existe | 1 hecho, 2 hundido, **3 reparado** |
| `m05_bajada`, `m05_noche` | Banderas | El aviso ya se dio |

**Condiciones nuevas para los datos:** `turno` y `reproche`, para horarios, conversaciones y frases.

**Dos campos nuevos en los datos, sin código de campaña en `core/`:** los lugares podrán pedir una bandera, y los encargos, unas condiciones del mundo. Vacíos significan «como hasta ahora», así que los que ya existen no cambian.

**Al empezar la fase 3** se cierra lo que quede abierto: el turno sin decidir cuenta como descanso, y el reproche sin contestar se retira del diario. Lo aplica 4.4; aquí solo queda preparado.

**Partidas antiguas.** No hace falta otra versión del guardado. Una partida ya ganada recibe las dos secundarias; si ya han pasado los tres días, no ve el encargo.

## 9. Entrega en tres PR

| PR | Contenido | Criterio | Prueba |
|---|---|---|---|
| **4.3.9a** El turno | `s02_turno`, la chacra que revive y reparar fosos | Los tres finales, y no decidir, dejan huella visible y guardada | Recorrido nuevo por cada final y por cada resultado del agua |
| **4.3.9b** El reproche | `s02_reproche` | Las seis respuestas se juegan; sin decisión en M02 no aparece; nadie queda sin conversación | El mismo recorrido, con cada respuesta, guardado y carga |
| **4.3.9c** Lo demás | Encargo, dos acontecimientos y tres lugares | Ningún lugar se abre antes de ganar; el encargo se va con los heridos; los avisos salen una vez | Encargos y lugares ampliados; capturas; medición |

**Si no cabe,** se recorta en este orden: reparar fosos, `s02_reproche` (ya estaba en la lista de recortes del bloque) y la bajada.

### Lo que se añadió al programar 4.3.9a

El guion no daba texto para lo que se dice en los días siguientes. **Aprobado por el responsable el 2026-12-30**, con el aspecto:

| Quién | Día 1 | Día 2 | Día 3 |
|---|---|---|---|
| Chanan, si no se decide | (el del guion) | La chacra del vado sigue ahí. ¿Has hablado con alguien? | Esta mañana he pasado por el vado. Alguien tendrá que decidirlo. |
| La molendera, si riega | Por la mañana muelo y por la tarde riego. La harina que falte, que me la pidan a mí. | El río pesa más que el grano. Ya me voy haciendo. | Tenía los surcos muy derechos. Eso nunca se lo dije. |
| El vecino, si riega | Empecé por el surco donde él lo dejó. La herramienta no la toco. | Del río aquí, y otra vez al río. No hay que pensar mucho. Mejor. | Si alguien pregunta, yo solo traigo el agua. |

- **Chanan, después de decidir:** «Hemos ganado un día. No sé cuántos más.» Se le quita «y una chacra sin nadie», que ya no sería verdad.
- **Títulos en la Memoria:** «El agua de la molendera», «El que sigue yendo al vado» y «La chacra que descansa».
- **Al tapar un foso:** «El foso vuelve a estar cubierto».

**Diferencias con el guion:** se riega desde el vado, a la entrada del cerco, y no dentro de los surcos; quien acarrea va en línea recta y el cerco solo se abre por un lado. Un foso solo se repara de seis de la mañana a ocho de la tarde. En la calle deja de oírse «Nadie se ha puesto en su sitio» en cuanto se decide el turno.

### Lo que se añadió al programar 4.3.9b

El guion decía «saludan» y no daba las palabras. **Aprobado por el responsable el 2026-12-30**, con la escena:

| Quién | Cuándo | Día 1 | Día 2 | Día 3 |
|---|---|---|---|---|
| Anciano | «Tendría que habértelo dicho» | Siéntate, si quieres. Hoy no te pregunto nada. | El muchacho duerme mejor. Yo también, un poco. | Paso más tiempo en esta calle que en la mía. Aquí me saludan. |
| Anciano | Se culpó a Chanan | Aquí estamos bien. Los dos. | El muchacho ya conoce a los de este lado. | No tengo nada más que decirte. Ni tú a mí. |
| Anciano | «Sí» o «No lo sé» | Mi hijo ya sabrá que ganamos. Las noticias andan más que él. | De noche el muchacho pregunta por su padre. De día se le olvida. | Le guardo su sitio junto al fuego. No estorba. |
| Anciano | «Ojalá se hubiera quedado» | Por este camino se fue. Por alguno tendrá que volver. | Ha pasado gente. No era él. | No espero. Miro el camino. |
| Muchacho | «Tendría que habértelo dicho» | Mi abuelo dice que ya está hablado. | Se ha quedado conmigo. Ronca. | Yo no me habría ido. Pero quería saberlo. |
| Muchacho | «No quise dar miedo» | Conmigo sí habla. De ti, no. | Le he dicho que te conteste. Hace como que no oye. | Se le pasará. O no. Es viejo. |
| Muchacho | Se culpó a Chanan | Aquí todavía no conozco a casi nadie. | Mi abuelo no quiere que vuelva a tu calle. | Desde aquí no se ve Carmenca. Mejor, dice él. |
| Muchacho | Se contó a todos | Mi padre quería que me fuera con él. Le dije que no. | Cuando vuelva, me va a encontrar más alto. | Mi abuelo no lo dice, pero mira hacia el oeste. |

- **Títulos en la Memoria:** «Lo que no dije» y «El que se fue esa noche».
- **Chanan contesta en la misma conversación,** no después: ya está delante.
- **El anciano se muda** a la calle del muchacho desde que espera a Yauri, salvo si se lo lleva a su ayllu.
- **Chanan pasa el día entero en el arrabal** hasta que Yauri contesta al anciano.

### Lo que se decidió al programar 4.3.9c

No hay textos nuevos: son los de §5 y §6. Tres detalles que el guion no concretaba:

- **Si los heridos se levantan mientras Yauri lleva su cántaro,** se le quita de las manos y no cuenta. Si no, no podría coger ningún otro encargo.
- **Los avisos esperan** a que no haya otro texto en pantalla, para no salir tarde.
- **Los tres vecinos salen con Chanan,** que esa noche ya estaba en la entrada del oeste.

## 10. Riesgos

| Riesgo | Qué se hace |
|---|---|
| El rendimiento del arrabal: medido el 2026-12-30, entre 42 y 47 FPS en la peor dirección | Ningún modelo ni vecino nuevo. El polvo de la bajada se quita al empezar la batalla. Se mide en 4.3.9c |
| Demasiado que leer el mismo día | El turno y el reproche empiezan el día siguiente y ninguno llama al jugador |
| Dos cántaros junto a la pila: el de la molendera y el de los heridos | Se separan y cada uno dice para quién es |
| El reproche parece un castigo por callar | Quien contó la noticia también recibe una pregunta incómoda |
| Chanan acumula conversaciones: la cuenta, el turno, el reproche y las de cada día | Orden fijo: primero la cuenta, luego el turno. En el reproche solo escucha, salvo una frase |

**Sin verificar:** nada de esto se ha probado; es un guion. No se ha buscado ninguna fuente nueva.

**Clasificación:** el turno, el reproche, el parentesco y todas las conversaciones son ficción (N). Los lugares se apoyan en PCH-039 y PCH-067. No se afirma cómo repartía un ayllu la tierra de un muerto: **el registro no tiene ninguna ficha sobre ello**, y por eso Chanan dice «todavía no». Tendrán ficha propia con la entrega.

## 11. Hoja de respuesta

| # | Recomendación del agente | Veredicto |
|---|---|---|
| T1 | Yauri no la riega | Aceptada |
| T2 | Sin respuesta buena, y sin cosecha en la fase 4 | Aceptada |
| T3 | El anciano y el muchacho, abuelo y nieto | Aceptada |
| T4 | El muchacho puede marcharse a otro barrio | Aceptada |
| T5 | El agua no cura antes | Aceptada |
| T6 | Reparar un foso solo lo repara | Aceptada |
| T7 | Los textos de §3 a §6 | Aceptada |
| T8 | Chanan pelea en 4.3.12 | Aceptada |

Respondida el 2026-12-30.
