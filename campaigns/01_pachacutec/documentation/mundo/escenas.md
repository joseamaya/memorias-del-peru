# Escenas de la campaña 01

Fichas con el formato de [docs/10](../../../../docs/10_plantilla_guion_de_escena.md). Se escriben con la misión que las usa; el marco de cada una está en el [detalle del bloque 4.2](../../../../docs/fases/F4-2-fase-1.md) §3.

### F1.1 · La mañana del arrabal

**Tipo:** escena de mundo
**Sector y lugar:** S1, arrabal de Chocos-chacona; un encargo en el taller y otro en el almacén del ayllu
**Momento:** primer día · mañana · fase `paz`
**Duración:** sin cronometrar · **Estado:** Implementado
**Objetivo narrativo:** enseñar qué tiene el protagonista antes de que lo amenacen: una casa, un oficio y un barrio que cuenta con él.
**Objetivo del jugador:** cumplir tres encargos y levantar el tramo caído de la pirca del norte.

**Presentes y bloqueo:**
- Chanan Cury Coca, en la plaza del arrabal por la mañana y en la plaza de la ciudad por la tarde. Reparte el trabajo.
- Molendera, tejedora y agricultor, en su rutina; cada una pide lo suyo.
- La madre y la hermana, en casa o en la calle según la hora (PCH-043).
- En la pirca no hay nadie: es trabajo de una persona.

**Cámara y sonido:**
- Cámara al interlocutor en cada diálogo. Sin cámara propia en la pirca. Sin sonido de piedra todavía.

**Textos:**
- `PCH_M01_CURACA_1`, `PCH_M01_CURACA_2`: el encargo. Un día corriente; ya no anuncia la guerra, que llega en M02.
- `PCH_M01_MOLENDERA_1`: el agua está en la pila del arrabal (E5).
- `PCH_M01_E1_CUERPO`: la entrada del diario, con dónde está la pirca.
- `PCH_PIRCA_HILADA_1` a `_3` y `PCH_PIRCA_NORTE_HECHA`: el trabajo y su final.

**Decisiones:**
- En qué orden hacerlo. La decisión del agua es la secundaria `s01_agua`.

**Estado del mundo:**
- Fija: `m01_agua`, `m01_lana`, `m01_maiz`, `m01_pirca`; al reunir las cuatro, `m01_fin`.
- Lee: los pedidos de cada vecina. La pirca no espera a ningún pedido: es su oficio y puede empezarla antes de hablar con nadie.
- Descubrimientos: ninguno.
- Cambio físico: `pirca_norte`, de 0 a 3 hiladas.

**Consecuencias:**
- El muro queda en pie en todas las fases y cierra el paso por el hueco.
- Llega el mensajero: empieza M02.

**Persistencia:**
- Se guarda: las hiladas puestas, también a medias, y las banderas.
- Se recupera: el muro con sus hiladas. Una partida que ya había pasado de M01 lo encuentra en pie.

**Aceptación:**
- [x] Se completa sin marcador: el diario y Chanan dicen dónde está.
- [x] Con dos hiladas se guarda, se carga y se termina.
- [x] Sin la pirca, M01 no se cierra.
- [x] Terminado, el hueco ya no se cruza.
- [ ] Una persona encuentra la pirca con la indicación, sin ayuda.

**Ficha histórica:** PCH-046 · R / N; PCH-043 · N
**Clasificación geográfica:** GN (el trazado del muro)
**Deuda:** sonido y animación de manos propios.

### F1.2 · Lo que trae el camino

**Tipo:** escena de mundo
**Sector y lugar:** S1 (arrabal, plaza, mercado, Coricancha) y S2 (mirador de Carmenca)
**Momento:** al terminar M01 · cualquier hora · `paz` → `noticia`
**Duración:** sin cronometrar · **Estado:** Implementado
**Objetivo narrativo:** que la guerra llegue como duda antes que como certeza, y que sea el jugador quien la confirme.
**Objetivo del jugador:** oír al mensajero, escuchar tres versiones, subir a verlo y decidir a quién contárselo.

**Presentes y bloqueo:**
- Mensajero: no existe en `paz`; aparece con la noticia, por la mañana en el camino del oeste y después en la plaza.
- Tres vecinos sin nombre, uno por lugar: `npc_vecino_16` en el mercado, `npc_vecino_02` en la plaza, `npc_vecino_11` junto al Coricancha.
- Chanan Cury Coca, en el arrabal o en la plaza según la hora.

**Cámara y sonido:**
- Cámara al interlocutor. En el mirador no se quita el control. Sin sonido propio.

**Textos:**
- `PCH_M02_MENSAJERO_*`, `PCH_M02_RUMOR_*`, `PCH_M02_CURACA_*`, `PCH_M02_AVISO_*`.
- `PCH_M02_FUEGOS_AVISO`: la primera noche en el arrabal.
- `PCH_FRASE_CHARLA_AVISADOS_*` y `PCH_FRASE_CHARLA_CALLADOS_*`: lo que se oye después.

**Decisiones:**
- Contarlo a todo el barrio (`m02_aviso = 1`) o solo a Chanan (`m02_aviso = 2`).

**Estado del mundo:**
- Fija: `m02_noticia`, `m02_rumor_mercado`, `m02_rumor_plaza`, `m02_rumor_coricancha`, `m02_mirador`, `m02_aviso`, `m02_fuegos`.
- Lee: la fase y la hora.
- Descubrimientos: `poi_31`, que ahora se abre con la noticia.
- Cambio visible: el campamento aparece con la noticia; de noche, sus fuegos.

**Consecuencias:**
- Si se avisa a todos: cuatro vecinos se van y tres pasan el día en la plaza del arrabal.
- Si se calla: no falta nadie, y los corrillos sospechan.
- Empieza La partida.

**Persistencia:**
- Se guarda: las banderas, también a media misión.
- Se recupera: la etapa, el campamento y quién falta. Una partida anterior a M02 la da por hecha, sin decisión y sin ausencias.

**Aceptación:**
- [x] Las dos decisiones se juegan enteras y dejan una calle distinta.
- [x] Se guarda y se carga a mitad de los rumores y después de decidir.
- [x] De noche, los fuegos se ven desde el arrabal.
- [ ] Una persona encuentra los tres rumores y el mirador sin ayuda.

**Ficha histórica:** PCH-039 · H / R; PCH-047 · N / R
**Clasificación geográfica:** GN (mirador)
**Deuda:** el reproche a quien calló, que llega después de Carmenca; sonido de la plaza.

### F1.3 · La partida

**Tipo:** escena de mundo
**Sector y lugar:** S1, la casa de Yauri y el arrabal
**Momento:** al terminar M02 · cualquier hora · `noticia` → `guerra`
**Duración:** sin cronometrar · **Estado:** Implementado
**Objetivo narrativo:** que quedarse cueste algo antes de decir «Me quedo».
**Objetivo del jugador:** decidir si su hermana se va con los parientes y después responder a Chanan.

**Presentes y bloqueo:**
- La madre, en casa o en la calle del arrabal a media mañana. Es quien pregunta.
- La hermana, que también opina si se le pregunta.
- Chanan Cury Coca: primero manda a casa; después ofrece quedarse.
- La columna del inca, que ya existía. El inca no aparece como personaje.
- Tres parientes, o cuatro si va la hermana, que salen hacia el oeste cuando el jugador deja la casa.

**Cámara y sonido:**
- Cámara al interlocutor. La despedida ocurre en el mundo, sin quitar el control. Sin sonido propio.

**Textos:**
- `PCH_M03_*`; `PCH_M01_PARTIDA_*` para «Me quedo», sin cambios.
- `PCH_CASA_MADRE_SOLA_*` y `PCH_CASA_HERMANA_QUEDA`: la casa después.
- `PCH_FRASE_GUERRA_AVISADOS_*` y `PCH_FRASE_GUERRA_CALLADOS_*`: lo decidido en M02, ya en la guerra.

**Decisiones:**
- La hermana se va (`m03_hermana = 1`) o se queda (`m03_hermana = 2`). Se puede dejar para otro día.

**Estado del mundo:**
- Fija: `m03_hermana`, `m01_queda`.
- Lee: `m02_aviso`, para saber cuántas casas se cierran.

**Consecuencias:**
- Si se va: la madre no deja la casa sola, habla de ella y su manta queda enrollada.
- Si se queda: sigue en casa, con otra conversación.
- En los dos casos se van el principal y dos vecinos, y se cierran tres casas del arrabal; cinco si M02 avisó al barrio.
- «Me quedo» cierra la fase 1 y abre Carmenca.

**Persistencia:**
- Se guarda: las banderas. La despedida no se repite al cargar.
- Se recupera: quién hay en casa, su manta, las casas cerradas y las conversaciones. Una partida anterior que esperaba en La partida recibe la pregunta; una que ya estaba en Carmenca conserva a la hermana en casa.

**Aceptación:**
- [x] Las dos decisiones se juegan enteras.
- [x] La casa cambia y se conserva al cargar, en la noticia y en la guerra.
- [x] Pasar la noche sin decidir no pierde la pregunta.
- [ ] Una persona entiende que las casas están cerradas.

**Ficha histórica:** PCH-043 · N / R; PCH-048 · N / R
**Clasificación geográfica:** GR
**Deuda:** la vuelta de la hermana, si la hay, se decide en la fase 4; las puertas cerradas son piedra de blockout.

### S01.3 · La pirca entre dos casas

**Tipo:** secundaria de mundo
**Sector y lugar:** S1, entre la casa de POI-21 y la de su vecino del este
**Momento:** `noticia` en adelante, con la pirca del norte ya hecha · cualquier hora
**Duración:** sin cronometrar · **Estado:** Implementado
**Objetivo narrativo:** el oficio de Yauri tiene consecuencias: un muro bien hecho también quita algo.
**Objetivo del jugador:** decidir por dónde va el muro y levantarlo.

**Presentes y bloqueo:**
- La vecina, en su patio de día y dentro de su casa de noche.
- El vecino, en el suyo. Cada uno sitúa el muro viejo junto a la casa del otro.
- Dos montones de piedra, uno en cada trazo.

**Textos:** `PCH_S01_PIRCA_*`; una frase de ambiente, `PCH_FRASE_CHARLA_PIRCA`, dice que riñen por el muro.

**Decisiones:**
- No hay menú: decide la primera piedra que se asienta. El otro trazo queda descartado.
- Nadie dice quién tiene razón.

**Estado del mundo:**
- Fija: `s01_pirca_pedido`; cambios `pirca_ayllu_oeste` y `pirca_ayllu_este`; `s01_pirca` (1 = del lado de la vecina, 2 = del lado del vecino).

**Consecuencias:**
- El muro queda en pie en todas las fases y los dos cambian de conversación.
- El vecino se marcha en M03, siempre. Su casa se cierra y ella habla del patio según a quién se le diera.
- Si no se aceptó a tiempo, ella todavía deja levantarlo.

**Persistencia:** se guarda por hiladas, también a medias.

**Aceptación:**
- [x] Los dos trazos y el caso tardío se juegan y se conservan al cargar, también en la guerra.
- [ ] Una persona entiende que hay dos sitios posibles antes de poner la primera piedra.

**Ficha histórica:** PCH-049 · N / R
**Clasificación geográfica:** GR
**Deuda:** los vecinos no rodean el muro nuevo, porque la navegación no se vuelve a calcular; no se les ha visto cruzarlo.

### S01.4 · La cuenta del almacén

**Tipo:** secundaria de mundo
**Sector y lugar:** S1, almacén del ayllu (POI-22)
**Momento:** `noticia`, antes de La partida · el principal está allí de día
**Duración:** sin cronometrar · **Estado:** Implementado
**Objetivo narrativo:** el maíz que se subió en M01 era de todos; ahora alguien quiere su parte.
**Objetivo del jugador:** decidir qué hace con lo que ha visto.

**Presentes y bloqueo:**
- El agricultor, que avisa de que el principal cuenta el maíz.
- El principal, junto a los costales.
- Chanan, si se le quiere contar. La opción solo aparece tras hablar con el principal.

**Textos:** `PCH_S01_ALMACEN_*`.

**Decisiones y consecuencias:**
- Callar (`s01_deposito = 1`): no queda ningún costal.
- Avisar a Chanan (`2`): queda la mitad.
- Plantarse (`3`): se queda todo, y el principal no lo olvida.
- No decir nada hasta que se van cuenta como callar.
- El agricultor habla de lo que quedó, también en la guerra.

**Persistencia:** la bandera; los costales, las conversaciones y el diario se recuperan de ella.

**Aceptación:**
- [x] Los tres finales y el silencio se juegan y se conservan al cargar.
- [ ] Una persona relaciona los costales que faltan con lo que decidió.

**Ficha histórica:** PCH-050 · H / R; PCH-051 · N / R
**Clasificación geográfica:** GR
**Deuda:** el maíz que queda todavía no influye en la fase 2 más allá de lo que se dice; el bloque 4.3 lo decide.

### E1 · Los encargos del barrio

**Tipo:** actividad repetible
**Sector y lugar:** S1, arrabal, mercado, taller, almacén y casa de Yauri
**Momento:** desde que termina M01, en cualquier fase y a cualquier hora · **Estado:** Implementado
**Objetivo del jugador:** ninguno obligatorio. Coger algo en un sitio y dejarlo en otro.

| Encargo | De | A | Distancia aproximada |
|---|---|---|---|
| Agua | Pila del arrabal | Mercado, donde muele la molendera | 160 m |
| Lana | Taller | Ayllus del este, casa de la tejedora | 150 m |
| Maíz | Mercado | Almacén del ayllu | 230 m |
| Leña | Este del arrabal | Casa de Yauri | 50 m |
| Piedra | Este del arrabal | Pie de la pirca del norte | 65 m |
| Grano | Mercado | Casa de Yauri | 170 m |

**Reglas:** una carga a la vez, que se puede devolver; uno de cada por día; al dormir vuelven.
**Pago:** una frase y la cuenta de veces. Si ese día se llevó leña o grano, en casa hay una olla en el fuego.
**Persistencia:** `encargo_*` guarda el último día; `encargo_*_carga`, lo que se lleva; el cambio de mundo `encargo_*`, el total.

**Aceptación:**
- [x] Los seis se hacen, no se repiten el mismo día y vuelven al dormir.
- [x] Se ignoran sin que la historia cambie.
- [ ] Una persona los encuentra sin que se los expliquen.

**Ficha histórica:** PCH-052 · R / N
**Deuda:** la carga no se ve en las manos; los cestos y la olla son cajas de blockout.

### M1 · La memoria de la fase 1

**Tipo:** entradas del diario
**Dónde está:** `data/memoria/fase_1.tres`; las lee `scripts/world/discovery_notes.gd`
**Objetivo:** que el jugador distinga lo documentado de lo reconstruido y de lo inventado sin salir del juego.

| Nota | Se abre | Sello | Ficha |
|---|---|---|---|
| El mirador de Carmenca | Al llegar (POI-31) | N | PCH-039 |
| La plaza del Cusco | Al llegar (POI-17) | R | PCH-022 |
| El Santuario del Sol | Al llegar (POI-18) | R | PCH-027 |
| Los puestos de trueque | Al llegar (POI-19) | R | PCH-027 |
| El taller | Al llegar (POI-20) | A | PCH-010 |
| Una casa del ayllu | Al llegar (POI-21), desde `noticia` | R | PCH-007 |
| El almacén del ayllu | Al llegar (POI-22), desde `noticia` | R | PCH-050 |
| Las terrazas de maíz | Al llegar (POI-09) | A | PCH-008 |
| El inca deja la ciudad | Al terminar M02 | H | PCH-015 |
| Lo que vi, dicho a todos / a Chanan | Según la decisión de M02 | N | PCH-047 |
| Mi hermana se fue / se quedó | Según la decisión de M03 | N | PCH-048 |

**Persistencia:** ninguna propia. Las notas se reconstruyen de los lugares descubiertos y de las banderas de la historia.

**Aceptación:**
- [x] Los ocho lugares de la fase y las dos decisiones escriben su nota, y vuelven al cargar.
- [x] El sello se lee en palabras: Documentado, Arqueología, Reconstrucción o Ficción.
- [ ] Una persona entiende la diferencia entre los cuatro.

**Clasificación geográfica:** la de cada lugar
