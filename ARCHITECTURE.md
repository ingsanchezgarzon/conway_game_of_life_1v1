# Arquitectura técnica

## Visión general

Juego de la Vida multiplayer basado en Canvas. Stack: vanilla JS + HTML5 Canvas.
Single-file deployment (index.html contiene todo: HTML, CSS, JS).

## Estructura de datos principal

### Grillas (Uint8Array planos)

```javascript
grid     // Uint8Array[cols*rows], valores: 0 (DEAD), 1 (TEAM_A), 2 (TEAM_B)
nextGrid // Uint8Array[cols*rows], buffer de escritura durante reglas
food     // Uint8Array[cols*rows], valores: 0 o 1 (bloque de comida)

// Indexación: idx = r * cols + c
```

### Animación

```javascript
ageA    // Float32Array[cols*rows], alpha interpolado (0..1) para equipo A
ageB    // Float32Array[cols*rows], alpha interpolado (0..1) para equipo B
ageFood // Float32Array[cols*rows], alpha interpolado (0..1) para comida
```

### Estado de juego

```javascript
cols, rows          // dimensiones de la malla
cellSize            // píxeles por celda (calculado dinámicamente)
generation          // contador de generaciones
popA, popB          // población actual de cada equipo
foodCells           // cantidad de celdas de comida activas
running             // booleano, está pausado o corriendo
gps                 // generaciones por segundo (de slider)
captainA, captainB  // {r, c} posición del capitán o null
```

## Loop principal

```javascript
frame(ts) {
  // 1. Avanzar generación si es tiempo
  if (running && ts - lastTick >= 1000/gps) {
    lastTick = ts;
    computeNextGeneration();
  }
  
  // 2. Animar transiciones de nacimiento/muerte
  const animating = animateAges();
  
  // 3. Redibujar si hay cambios
  if (running || animating) render();
  
  // 4. Siguiente frame
  requestAnimationFrame(frame);
}
```

**Ventaja:** desacoplamiento entre lógica (generaciones discretas) y rendering (continuo).
Incluso en pausa, se ve la animación de transición de celdas.

## Computación de una generación: `computeNextGeneration()`

### Fase 1: Aplicar reglas (O(cols × rows))

```javascript
for (let r = 0; r < rows; r++) {
  for (let c = 0; c < cols; c++) {
    const cur = grid[...];
    const { cntA, cntB } = getNeighborCounts(r, c, cur);
    // Determinar next basado en reglas
    nextGrid[...] = next;
  }
}
```

### Fase 2: Movimiento de capitanes (O(8) por capitán)

```javascript
if (captainA) captainA = moveCaptain(captainA, TEAM_A, nextGrid);
if (captainB) captainB = moveCaptain(captainB, TEAM_B, nextGrid);
```

Dentro de `moveCaptain`:
- Evalúa los 9 candidatos (actual + 8 vecinos)
- Puntúa cada uno: `evaluateCaptainMove()`
- Elige el mejor (o aleatorio 12%)
- Coloca al capitán en `nextGrid[nueva_pos] = team`

### Fase 3: Intercambio de buffers

```javascript
const tmp = grid; grid = nextGrid; nextGrid = tmp;
```

Cheap O(1) swap de referencias.

### Fase 4: Reconteo (O(cols × rows))

```javascript
popA = 0; popB = 0;
for (let i = 0; i < grid.length; i++) {
  if (grid[i]===TEAM_A) popA++;
  else if (grid[i]===TEAM_B) popB++;
}
```

### Fase 5: Supervivencia obligatoria del capitán

```javascript
if (captainA) {
  if (popA - 1 <= 0) { /* capitán muere, equipo B gana */ }
}
if (captainB) {
  if (popB - 1 <= 0) { /* capitán muere, equipo A gana */ }
}
```

### Fase 6: Procesar comida (O(comida × ~8 búsqueda))

```javascript
for (r, c where food[r,c]) {
  // Buscar celda viva adyacente
  // BFS cluster si existe
  // doubleCluster() si no duplicado esta gen
  // Marcar comida para consumo
}
```

### Fase 7: Regeneración de comida

```javascript
if (generation % FOOD_REGEN_EVERY === 0) placeFood(FOOD_BLOCKS_REGEN);
```

### Fase 8: Chequeo de victoria

```javascript
if (popA === 0 || popB === 0) {
  // Mostrar overlay, pausar
}
```

## Funciones clave

### `getNeighborCounts(r, c, ownerTeam): {cntA, cntB}`

Cuenta vecinos de Moore (8) para posición (r,c).
El parámetro `ownerTeam` permite aplicar el poder x2 del capitán rival.

```javascript
if (v === TEAM_A) {
  const isCap = captainA && captainA.r===rr && captainA.c===cc;
  cntA += (isCap && ownerTeam===TEAM_B) ? 2 : 1;
}
// análogo para TEAM_B
```

### `evaluateCaptainMove(tr, tc, myTeam, rivalTeam): number`

Puntúa una posición candidata del capitán. Retorna score = kills×peso + births×peso.

Itera vecinos en O(8) y calcula impacto potencial.
Pesos adaptativos: ganando → ofensivo (kills×13), perdiendo → defensivo (births×13).

### `moveCaptain(cap, team, nGrid): {r,c}`

1. Recopila candidatos (actual + vecinas vacías en nGrid)
2. Evalúa cada uno con `evaluateCaptainMove()`
3. Elige mejor; 12% probabilidad → elige al azar
4. Coloca capitán en nGrid[newPos] = team
5. Retorna nueva posición

### `findCluster(startIdx, team): {cluster, frontier}`

BFS partiendo de startIdx. Devuelve todas las celdas del equipo conectadas + frontera vacía.
Usado para duplicación de comida.

### `doubleCluster(cluster, frontier, team)`

Añade `min(len(cluster), len(frontier))` celdas nuevas en posiciones aleatorias de la frontera.
Fisher-Yates shuffle para selección.

### `render()`

1. Fondo negro
2. Líneas de malla (grid)
3. Comida (amarillo, pasada 1)
4. Equipo A (cian, pasada 2)
5. Equipo B (naranja, pasada 3)
6. Capitanes con ★ (pasada 4, glow doble)

Todo renderizado en Canvas con `shadowBlur` para glow (no DOM).

### `animateAges()`

Interpola cada `ageX[i]` hacia su target (0 o 1 según grid actual).
Retorna `true` si alguna celda está aún animándose → fuerza redraw.

Interpolación: `nv = cur + (target - cur) * speed` con snap a 0.02 del target.

## Renderizado de capitanes

```javascript
function drawCaptain(cap, fillColor, glowColor, starColor) {
  ctx.fillStyle = fillColor;
  ctx.shadowColor = glowColor;
  ctx.shadowBlur = blur * 2;  // doble del glow normal
  roundRect(...);
  ctx.fill();
  
  ctx.font = "bold Npx system-ui";
  ctx.fillStyle = starColor;
  ctx.fillText("★", cap.c*cellSize + cellSize/2, ...);
}
```

Capitán A: `#a5f3eb` (cian claro) con ★ `#04201c` (oscuro).
Capitán B: `#fed7aa` (naranja pálido) con ★ `#2a1000` (oscuro).

## Complejidad

| Operación | Complejidad | Notas |
|-----------|-------------|-------|
| 1 generación | O(cols×rows + comida) | Reglas + movimientos capitanes + comida |
| Movimiento capitán | O(8 × evaluateMove) | Máx 9 candidatos, cada evaluación es O(8) vecinos |
| Animación (frame) | O(cols×rows) | Actualiza ageA/ageB solo si cambian |
| Render | O(cols×rows) | 4 pasadas Canvas (comida, A, B, capitanes) |
| Duplicación comida | O(cluster + frontier) | BFS O(# celdas vivas en cluster) |

**Para grid 60×40:** ~2400 celdas, ~200 iteraciones/seg @ 10 gps = muy fluid.

## Integración con los cerebros RL (Python)

Cada capitán delega decisiones a un servidor RL local (Flask). No se usa ningún LLM
en la Fase 1. Los servidores son **delgados**: la lógica de aprendizaje vive en
`agents.py` (cerebros intercambiables). Ver [ROADMAP.md](ROADMAP.md) para las fases.

### Cadencia: plan de 10 movimientos / feedback por horizonte

```javascript
// En computeNextGeneration(), por cada capitán (ejemplo verde):
if (greenRlLive) {
  if (generation % RL_DECIDE_EVERY === 0 && !greenRlInProgress) {  // cada 100 gen
    sendGreenRLFeedback();   // recompensa del plan anterior (aprendizaje)
    callGreenRLAPI();        // pide un PLAN de 10 movimientos (async)
  }
  if (generation % RL_MOVE_EVERY === 0) {                          // cada 10 gen
    captainA = stepCaptainPlan(captainA, greenMovePlan, TEAM_A, nextGrid, logGreenRL);
  } else {
    nextGrid[captainA.r*cols+captainA.c] = TEAM_A;                 // mantiene posición (inmune)
  }
} else {
  captainA = moveCaptain(captainA, TEAM_A, nextGrid);             // fallback local greedy
}
```

`stepCaptainPlan()` **garantiza el desplazamiento**: si el movimiento planificado está
bloqueado o es "quieto", fuerza un movimiento a una celda vacía adyacente (el capitán
nunca queda estático → el juego no es aburrido).

**Flujo:**
1. `serializeBoard()` — grid ASCII + JSON de estado (poblaciones, **puntos**, `orange_strategy`).
2. `/rl_move` — el servidor devuelve un **plan**:
   `{recommended_moves:[{direction,dr,dc}×10], strategy, algorithm, action_idx, old_state_tuple}`.
   - Verde: estrategia decidida por el servidor (`choose_strategy_auto`).
   - Naranja: estrategia tomada de `orange_strategy` (la elige el humano).
3. El frontend guarda el plan (`greenMovePlan`/`orangeMovePlan`) y ejecuta uno cada 10 gen.
4. `/rl_feedback` — envía `old_stats` + `new_board_state` + `strategy` + `algorithm`;
   Python calcula la recompensa (`compute_reward`) sobre el horizonte de 100 gen y el
   cerebro actualiza su Q-table (`brain.learn`, regla TD según el algoritmo).
5. `/set_algorithm` — cambia el algoritmo del cerebro en caliente (UI: menú 🧠).
6. `/health` — reporta `algorithm`, `available_algorithms` y `brain.stats()`.

### Capa de cerebros (`agents.py`)

```
BaseBrain (interfaz: encode_state, decide_plan, learn, stats)
 ├─ TabularBrain (Q-table + política ε-greedy + plan de N movimientos)
 │   ├─ QLearningBrain      target = r + γ·max Q(s',·)        (off-policy)
 │   ├─ SarsaBrain          target = r + γ·Q(s',a')           (on-policy)
 │   └─ ExpectedSarsaBrain  target = r + γ·Σ π(a'|s')·Q(s',a')(on-policy)
 └─ ApiBrain (Fase 2, stub — cerebro vía API LLM, no implementado)
```

**Python:** `agents.py` (cerebros), `rl_common.py` (estado/recompensa/plan compartidos),
`green_captain_rl_agent.py` (:5001), `orange_captain_rl_agent.py` (:5000).

**Configuración:** URLs, flags y **algoritmo elegido por capitán** persisten en
`localStorage` (`greenAlgo`/`orangeAlgo`). Fallback: si el servidor no responde, el
capitán usa su estrategia local (`moveCaptain`/`evaluateCaptainMove`).

## Debugging / Extensión

- **Añadir nuevas reglas:** editar `computeNextGeneration()` donde se calcula `next`.
- **Modificar estrategia local (fallback):** ajustar pesos en `evaluateCaptainMove()` / `moveCaptain()`.
- **Ajustar agentes RL:** editar `rl_common.py` (recompensa/estado/heurística) o los servidores.
- **Nuevo patrón:** agregar entrada a `PATTERNS` (array de coords relativas).
- **Cambiar colores:** CSS variables `--teamA`, `--teamB`, etc. en `<style>`.
- **Performance:** si es lento, reducir `gps` o hacer `cols`/`rows` más pequeños. Luego profile con DevTools.
