# Escenas de la campaña 01

Fichas con el formato de [docs/10](../../../../docs/10_plantilla_guion_de_escena.md). Se escriben con la misión que las usa; el marco de cada una está en el [detalle del bloque 4.2](../../../../docs/fases/F4-2-fase-1.md) §3.

### F1.1 · La mañana del arrabal

**Tipo:** escena de mundo
**Sector y lugar:** S1, arrabal de Chocos-chacona; un encargo en el taller y otro en los depósitos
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
- Empieza La partida (`m03`), hasta que 4.2.7 ponga M02 en medio.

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
**Deuda:** sonido y animación de manos propios; conexión con M02.
