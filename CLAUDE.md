# CLAUDE.md

Guía para trabajar en este proyecto.

## Qué es

Implementación del **Juego de la Vida de Conway** con un giro de **dos equipos** y
una mecánica de **comida**, como una aplicación web standalone. Todo vive en un único
archivo [index.html](index.html) (HTML + CSS + JS vanilla, sin dependencias ni build).
Se abre con doble click en el navegador.

## Restricciones del proyecto

- **Un solo archivo:** todo el CSS y JS va inline en `index.html`. No agregar archivos
  `.js`/`.css` externos ni dependencias/CDN.
- **Sin build steps:** debe funcionar abriendo el HTML directamente.
- **Rendimiento:** usar Canvas (no cientos de nodos DOM). El estado se guarda en
  arrays planos (`Uint8Array`/`Float32Array`) indexados como `r * cols + c`.
- **Estética:** dark mode, celdas con glow, animación suave de nacimiento/muerte
  por interpolación de alpha (no transiciones CSS por celda).

## Modelo de celdas

Cada celda en `grid` (`Uint8Array`) tiene uno de tres valores:

| Valor | Constante | Significado            | Color            |
|-------|-----------|------------------------|------------------|
| `0`   | `DEAD`    | Muerta                 | fondo            |
| `1`   | `TEAM_A`  | Equipo verde/cian      | `#2dd4bf`        |
| `2`   | `TEAM_B`  | Equipo naranja         | `#fb923c`        |

`food` es un `Uint8Array` separado (`1` = celda de comida). La comida se coloca en
**bloques 2×2** de color amarillo claro (`#fef08a`).

## Reglas de simulación (dos equipos)

Vecindario de Moore (8 vecinos), bordes finitos (no toroidales). En cada generación,
para cada celda se cuentan los vecinos por equipo (`cntA`, `cntB`):

**Celda viva** (de equipo `cur`, con `same` vecinos del mismo equipo y `diff` del rival):
1. **Sobrepoblación rival:** si `diff` ≥ 4 (vecinos del equipo contrario) → muere.
2. **Supervivencia:** si `same` es exactamente 2 o 3 → sobrevive.
3. En cualquier otro caso (sin 2-3 vecinos del mismo equipo) → muere.

**Celda muerta** (reproducción):
- Si exactamente 3 vecinos de un equipo (y no 3 del otro) → nace de ese equipo.
- Si 3 de ambos equipos → nace de un equipo al azar.

## Regla de comida (duplicación de cluster)

Cuando **cualquier celda viva toca un bloque de comida** (adyacencia de Moore):
1. Se hace **BFS** sobre el cluster conectado de ese color (`findCluster`).
2. Se calcula la frontera (celdas vacías adyacentes al cluster).
3. El cluster se **duplica**: se agregan `min(tamaño_cluster, frontera_libre)` celdas
   nuevas del mismo color en la frontera (`doubleCluster`).
4. El bloque de comida se consume y desaparece.
5. Aparece un popup flotante **"×2"** del color del equipo.

Un cluster solo se duplica una vez por generación aunque toque varios bloques.
La comida se regenera (`FOOD_BLOCKS_REGEN`) cada `FOOD_REGEN_EVERY` generaciones.

## Sistema de puntos

Cada equipo acumula puntaje (`scoreA`/`scoreB`), visible en el header y usado por los agentes:

- **Kill points** (`KILL_POINTS = 10`): cuando una celda muere por **rodeo rival** (`diff ≥ 4`),
  el equipo contrario suma 10 puntos por cada celda eliminada. Los capitanes (inmunes) no cuentan.
  Aparece un popup flotante `+N pts` sobre el capitán.
- **Survival points** (`SURVIVAL_POINTS_PER_CELL = 0.02`): cada generación, cada equipo suma
  un valor pequeño por cada celda viva (más generaciones vivas = más puntos).

Los kills se cuentan en el loop de reglas de `computeNextGeneration()` (`killsByA`/`killsByB`)
y se aplican tras el reconteo de población. El objetivo del juego **sigue siendo eliminar al rival**;
los puntos sólo guían las decisiones de los agentes.

Ambos agentes RL reciben `blue_score`/`orange_score` en `serializeBoard()` y aprenden con una
recompensa basada en puntos (`compute_reward` en `rl_common.py`).

## Condiciones de victoria (`checkWin` → `endGame`)

Se evalúan cada generación, por prioridad:

1. **Eliminación:** un equipo se queda sin células → gana el otro.
2. **Puntaje meta** (`SCORE_LIMIT = 5000`): el **primero en alcanzar 5000 puntos** gana.
3. **Límite de generaciones** (`GEN_LIMIT = 5000`): al llegar a la generación 5000 gana el
   de **mayor puntaje** (desempate por población).

`GEN_LIMIT`/`SCORE_LIMIT` se envían en `serializeBoard()` (`gen_limit`/`score_limit`) para que
los cerebros LLM conozcan los objetivos.

## Capitanes (Agentes de Reinforcement Learning)

Cada equipo tiene un **capitán** (celda distintiva con ★) controlado por un **agente RL local**
(Q-learning en Python). Ya **no se usa Gemini ni ningún LLM**.

| Aspecto | Descripción |
|---------|-------------|
| **Inmunidad** | Nunca muere por las reglas normales (último en morir) |
| **Poder x2** | Cuenta como 2 vecinos enemigos para celdas rivales |
| **Movimiento** | 1 celda vacía adyacente (8 direcciones + quieto) |
| **Reproducción** | Cuenta como 1 vecino propio (normal) |

**Cerebros intercambiables (arquitectura de "brains") — ver [ROADMAP.md](ROADMAP.md).**

El objetivo es enfrentar dos IAs bajo **distintos algoritmos de RL** para entenderlos
en acción. El proyecto tiene **dos fases**:

- **Fase 1 (offline, actual):** cerebros locales pre-creados (RL tabular). Tres
  algoritmos disponibles, **comparables lado a lado** (misma representación de estado
  y misma recompensa, sólo cambia la regla de aprendizaje):
  - `qlearning` — Q-Learning (off-policy): `target = r + γ·max Q(s',·)`.
  - `sarsa` — SARSA (on-policy): `target = r + γ·Q(s',a')`.
  - `expected_sarsa` — Expected SARSA (valor esperado de la política).
- **Fase 2 (online, implementada — coexiste con la Fase 1):** cerebros vía API
  (`anthropic` / `gemini`), clase `ApiBrain`. **No reemplaza** a la Fase 1: cada capitán
  elige su cerebro por separado, así que valen RL vs RL, RL vs API y API vs API. Las
  llamadas se hacen server-side (Python/urllib); la clave API se queda en localhost.
  El LLM es **token-efficient**: system prompt cacheado + estado compacto (ventana local
  + agregados + direcciones) y salida JSON mínima. Si falla, cae a heurística local.
  Detalles y diseño de tokens en [ROADMAP.md](ROADMAP.md).

**Dos capitanes:**

- 🟢 **Capitán Verde (Team A)** — [green_captain_rl_agent.py](green_captain_rl_agent.py), puerto 5001.
  Algoritmo por defecto **Q-Learning**. **Elige su estrategia automáticamente**
  (`choose_strategy_auto`): defensiva / equilibrada / agresiva.
- 🟠 **Capitán Naranja (Team B)** — [orange_captain_rl_agent.py](orange_captain_rl_agent.py), puerto 5000.
  Algoritmo por defecto **SARSA**. **La estrategia la elige el humano** desde la UI.

El algoritmo de cada capitán se cambia en caliente desde su modal (menú 🧠 *Algoritmo
de RL*), que llama a `POST /set_algorithm`. Cada algoritmo conserva su propia Q-table.

**Funcionamiento (ambos):**
- Cada **100 generaciones** piden un **plan de 10 movimientos** (`/rl_move`) y envían
  feedback del plan anterior (`/rl_feedback`) con la recompensa sobre ese horizonte.
- Cada **10 generaciones** el capitán ejecuta un movimiento del plan — y **siempre
  cambia de posición** (si el plan está bloqueado/quieto, se fuerza un movimiento).
- Estado discreto: población, ventaja poblacional, ventaja de puntos, fragmentación, estrategia, comida.
- Recompensa según estrategia (defensiva→crecer, agresiva→destruir rival, equilibrada→ventaja de puntos).
- Si el servidor no responde, usan la estrategia local greedy (`moveCaptain`/`evaluateCaptainMove`).

Detalles: [ROADMAP.md](ROADMAP.md), [AGENT_PROMPTS.md](AGENT_PROMPTS.md),
[GREEN_CAPTAIN_AGENT.md](GREEN_CAPTAIN_AGENT.md), [ORANGE_CAPTAIN_AGENT.md](ORANGE_CAPTAIN_AGENT.md),
[CAPTAIN_STRATEGY.md](CAPTAIN_STRATEGY.md) (fallback local).

### Archivos Python
- `agents.py` — **cerebros intercambiables**: `BaseBrain`, `TabularBrain` y los tres
  algoritmos (`QLearningBrain`/`SarsaBrain`/`ExpectedSarsaBrain`), `ApiBrain` (Fase 2,
  Anthropic/Gemini vía urllib), registro `BRAIN_REGISTRY` + `API_PROVIDERS` y fábrica `make_brain`.
- `rl_common.py` — acciones, análisis del tablero (clusters/aisladas), buckets, recompensa,
  heurística, `build_move_plan`/`moves_payload` (plan de N movimientos).
- `green_captain_rl_agent.py` / `orange_captain_rl_agent.py` — servidores Flask **delgados**
  (rutas HTTP + mapeo de claves del equipo). Rutas: `/rl_move`, `/rl_feedback`,
  `/set_algorithm`, `/health`, `/save_*`.
- `requirements.txt` — `flask`, `flask-cors`, `numpy`.

## Arquitectura del código (dentro del IIFE en index.html)

- **Estado:** `grid`, `nextGrid`, `food`, `ageA`/`ageB`/`ageFood` (alpha animado),
  `cols`/`rows`/`cellSize`, `generation`, `popA`/`popB`/`popB`, `activeTeam`,
  `captainA`/`captainB` (posición del capitán o null).
- `initGrid()` / `resizeCanvas()` — crean/redimensionan buffers preservando estado.
- `computeNextGeneration()` — aplica reglas → swap de buffers → procesa comida → mueve capitanes.
- `findCluster()` / `doubleCluster()` — BFS y expansión por comida.
- `placeFood(n)` — coloca `n` bloques 2×2 en celdas libres.
- `evaluateCaptainMove()` — puntúa posiciones del capitán según daño/beneficio potencial.
- `moveCaptain()` — elige el mejor movimiento para el capitán (o aleatorio 12%).
- `render()` — dibuja malla + comida + equipo A + equipo B + capitanes (con ★).
- `animateAges()` — interpola alpha hacia el estado real (nacer/morir suave).
- `frame(ts)` — loop con `requestAnimationFrame`, avanza cada `1000/gps`.
- Interacción: `onPointerDown/Move/Up` (click/drag pinta con `activeTeam`),
  `placePattern()`, controles (`togglePlay`, `step`, `clear`, `randomize`).

## Controles / UI

- Botones: Play/Pause, Step, Clear, Random.
- Toggle de equipo a pintar: Verde / Naranja / Borrar.
- Slider de velocidad (1–60 gen/s), selector de patrones (glider, blinker, pulsar, gun).
- Marcador: `🟢 popA vs 🟠 popB · 🟡 bloques · Gen N`.
- Atajos de teclado: `Espacio` play/pause, `S` step, `C` clear, `R` random,
  `1`/`2`/`0` (o `e`) seleccionan equipo verde/naranja/borrar.

## Cómo verificar cambios

Abrir `index.html` en el navegador y comprobar:
- Patrones clásicos se comportan bien (blinker oscila, glider se desplaza).
- Las celdas mueren por subpoblación (≤1) y por rodeo rival (≥4 enemigos).
- Al tocar un bloque amarillo, el cluster se duplica y aparece el popup "×2".
- Play/Pause, Step, Clear, Random, slider y pintar (click/drag) funcionan.
- Redimensionar la ventana re-ajusta la malla sin romper el estado.
