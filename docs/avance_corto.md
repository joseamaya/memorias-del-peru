# Avance corto — «Me quedo»

- **Versión:** 1.0 — 2026-12-23
- **Estado:** guion aprobado el 2026-12-23 con las cinco propuestas (V1–V5). Vídeos regrabados con los oficios y aprobados por el responsable ese mismo día. Sin publicar.
- **Para qué:** ganar seguidores y opiniones mientras se desarrolla la campaña 01. El tráiler completo se hace después de Carmenca.
- **Duración:** 36 s. **Formatos:** vertical 9:16 (TikTok, Reels, Shorts) y horizontal 16:9 (YouTube y página del juego), de la misma grabación.

## 1. La idea

> No eres el Inca. Eres alguien del barrio que se quedó.

El vídeo va de la calma a la decisión: una mañana cualquiera, la noticia, los que se marchan y una respuesta de dos palabras. Termina antes de la batalla.

## 2. Guion

| # | Tiempo | Plano | Texto en pantalla | Sonido |
|---|---|---|---|---|
| 1 | 0–3 s | La tejedora en su telar; detrás, las casas del taller. Entra ya en movimiento, sin logotipo | **No eres el Inca.** | Golpe seco del telar y viento |
| 2 | 3–6 s | El barrio desde la ladera: techos de paja, humo, muro de piedra. 7:20 | **Eres Yauri. Levantas muros.** | Viento |
| 3 | 6–9 s | A la altura de los ojos: el muro caído sube hilada a hilada | — | Piedra sobre piedra |
| 4 | 9–13 s | Tres cortes: la cosecha, el batán y los puestos de trueque | **Cusco, siglo XV. Todavía no es un imperio.** | Telar, grano, murmullo |
| 5 | 13–16 s | El mensajero en la plaza, de frente, junto al curaca, 16:30 | **«No hay refuerzos.»** | El murmullo se corta; pututu |
| 6 | 16–20 s | Al anochecer, desde el arrabal: una casa y, detrás de la loma, el resplandor de los fuegos | **Los chancas están al oeste.** | Tambor, lejano |
| 7 | 20–23 s | La plaza casi vacía, 16:30 | **El inca se va. Muchos se van detrás.** | Viento y pasos que se alejan |
| 8 | 23–28 s | La caja de diálogo del juego: la madre habla de la hermana | La frase del juego: *«Dicen que hay sitio para tu hermana. Para ella sola.»* | Respiración |
| 9 | 28–31 s | La casa de Yauri al atardecer, con la puerta abierta | **Me quedo.** | Silencio y un golpe de tambor |
| 10 | 31–36 s | Tarjeta final sobre el valle | **Memorias del Perú / Pachacútec — El despertar del Sol / En desarrollo** y el enlace | Viento |

**Versión de 15 s:** planos 1, 2, 5, 6, 9 y 10.

Los textos van en español. En la versión horizontal, los subtítulos en inglés se entregan aparte; en la vertical van quemados y en pequeño, porque suele verse sin sonido.

## 3. Reglas de imagen

- **Todo sale del juego**, sin retoques que prometan otra cosa. El plano 8 enseña la interfaz tal como es. Los planos están compuestos: no son una partida grabada, y no se dice que lo sean.
- **Luz de 7:20 a 9:00 y hacia las 16:30.** Probado el 2026-12-23: a las 6:36 y a las 17:30 la imagen queda demasiado oscura.
- **Personas en plano medio y haciendo algo.** Nada de primeros planos de caras.
- **Pocos cerros vacíos.** De lejos se ven lisos; se tapan con casas, muros o humo.
- **El campamento chanca, solo el resplandor.** De cerca y de día, las tiendas son conos lisos.
- **Fuera de cuadro** la mancha blanca que se ve en los cerros del fondo: de lejos parece flotar.
- **Nada de batalla.** La que hay ahora es la provisional de la vertical slice y se va a rehacer.

![Doce fotogramas del montaje horizontal, en orden](../campaigns/01_pachacutec/documentation/img/avance/encuadres.jpg)

*Montaje horizontal de 36 s, en orden.*

## 4. Qué es historia y qué no

| Lo que se dice | Clase | Apoyo |
|---|---|---|
| El Cusco del siglo XV todavía no era un imperio | Documentado | Memoria de la plaza, en el diario del juego |
| El inca Viracocha se fue al acercarse los chancas | Documentado, con discrepancias | Betanzos y Sarmiento; Garcilaso lo cuenta de otro rey |
| Los chancas acampan al oeste, junto a Carmenca | Documentado; su aspecto es reconstrucción | [PCH-039](../campaigns/01_pachacutec/documentation/registro_historico.md) |
| Yauri, su familia, el mensajero y sus frases | Ficción | [Registro histórico](../campaigns/01_pachacutec/documentation/registro_historico.md) |

La descripción de cada publicación lleva esta frase: «Ficción dentro de un tiempo documentado. La ciudad y la ropa son una reconstrucción».

## 5. Sonido

**Propuesta: sin música, solo sonidos del juego.** Todos son propios o CC0 ([licencias](../shared_assets/audio/LICENSE.md)). Sale distinto de los demás tráileres y evita la música hecha con IA, que parte del público rechaza y algunas tiendas piden declarar.

- El pututu es una caracola de sustitución, no andina. Vale para el avance; no se presenta como grabación auténtica.
- **Alternativa:** «Over The Andes», ya registrada. Permite uso comercial y está generada con IA.

## 6. Decisiones del responsable

Aprobadas las cinco el 2026-12-23, tal como se proponían.

| # | Decisión | Propuesta |
|---|---|---|
| V1 | Frase central | «No eres el Inca» al abrir y «Me quedo» al cerrar |
| V2 | Sonido | Solo sonidos del juego |
| V3 | A dónde lleva | Página gratuita en itch.io, creada por el responsable antes de publicar |
| V4 | Contar lo de la hermana (plano 8) | Sí: es lo que más lo distingue, y no revela qué se decide |
| V5 | Dónde se publica | Vertical primero; horizontal para YouTube y la página |

## 7. Cómo se hace

```bash
godot --path . --disable-vsync --fixed-fps 30 --resolution 320x180 res://tests/scenes/capture_avance.tscn -- --out=$PWD/build/avance/planos_v --tam=1080x1920
```

```bash
python3 tools/avance_montar.py --planos build/avance/planos_v --formato vertical
```

Para el horizontal, `--tam=1920x1080`, otra carpeta y `--formato horizontal`. Salen la versión de 36 s, la de 15 s y los subtítulos en inglés, en `build/avance/`, fuera de Git.

El montaje solo añade textos, sonido y el desenfoque de la tarjeta final. No retoca la imagen.

**Publicar es siempre cosa del responsable.** Antes hace falta la página de itch.io (V3): la tarjeta final todavía no lleva enlace.

**Se da por bueno si** alguien que no conoce el juego lo ve sin sonido y sabe decir quién es el protagonista y qué decide.

## 8. Sin comprobar

- El sonido no lo ha escuchado nadie: el agente solo mide el volumen.
- Falta verlo en un teléfono.
- No se ha comprobado si el nombre está libre en las tiendas.
