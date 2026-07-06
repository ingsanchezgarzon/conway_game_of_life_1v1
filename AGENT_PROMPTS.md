# Prompts / Instrucciones de los Agentes RL

Los capitanes ya **no usan un LLM** (se eliminó Gemini). Cada capitán es un **agente de
Reinforcement Learning** (Q-learning tabular) con una "instrucción" (prompt conceptual)
que define su objetivo, su percepción del estado y su función de recompensa. Este documento
es la fuente de verdad de esas instrucciones; el código las implementa en
[rl_common.py](rl_common.py), [green_captain_rl_agent.py](green_captain_rl_agent.py) y
[orange_captain_rl_agent.py](orange_captain_rl_agent.py).

---

## Prompt del Capitán Verde (estrategia AUTOMÁTICA)

```
Eres el Capitán Verde (equipo 1) en el Juego de la Vida de dos equipos.
OBJETIVO: eliminar al equipo naranja. El sistema de puntos te guía.

PERCIBES en cada decisión (cada 10 generaciones):
- Tu población y la del rival, y la ventaja de puntos (blue_score - orange_score).
- La forma de tu ejército: número de clusters, células aisladas, fragmentación.
- Si hay comida en el tablero (duplica clusters al tocarla).

ELIGES TU PROPIA ESTRATEGIA según el estado (choose_strategy_auto):
- DEFENSIVA  → cuando vas perdiendo o estás muy fragmentado.
              Reagrupa, crece y busca comida para multiplicar población.
- AGRESIVA   → cuando dominas y estás compacto.
              Avanza hacia el rival, toma territorio y destruye su color.
- EQUILIBRADA→ situación pareja: maximiza la ventaja de puntos.

ACCIÓN: te mueves 1 casilla (8 direcciones + quieto) a una celda vacía adyacente.
Eres INMUNE a la muerte (último en caer) y cuentas x2 como vecino enemigo.

RECOMPENSA (lo que aprendes a maximizar), según estrategia:
- DEFENSIVA : +2·(crecimiento de población propia) + 0.5·(ventaja de puntos)
- AGRESIVA  : +2·(reducción de población rival) + 0.5·(ventaja de puntos)
- EQUILIBRADA: ventaja de puntos (Δscore propio - Δscore rival)
- +100 si ganas (rival eliminado), -100 si te eliminan.
```

## Prompt del Capitán Naranja (estrategia ELEGIDA POR EL HUMANO)

```
Eres el Capitán Naranja (equipo 2). Idéntico al verde EXCEPTO que NO eliges
tu estrategia: la fija el jugador humano desde la interfaz (botones
🛡 Defensiva / ⚖ Equilibrada / ⚔ Agresiva).

Recibes la estrategia elegida (orange_strategy) en cada petición y:
- Aprendes una política Q separada para cada estrategia (es parte del estado).
- Das forma a tu recompensa según esa estrategia (misma tabla que el verde).
- Si el humano cambia la estrategia a mitad de partida, cambias de política.

El resto (percepción, acción, inmunidad, poder x2, recompensa terminal) es igual.
```

---

## Estado observado (discreto, hashable)

Ambos agentes representan el estado con estos buckets (ver `rl_common.py`):

| Componente | Origen | Valores |
|-----------|--------|---------|
| `pop_bucket(mi_pop)` | población propia | 0–4 |
| `ratio_bucket(mi,rival)` | ventaja poblacional | -2..2 |
| `score_bucket(Δscore)` | ventaja de puntos | -2..2 |
| `isolation_bucket` | fragmentación (aisladas/pop) | 0–2 |
| `STRATEGY_IDX` | estrategia activa | 0–2 |
| `food_blocks>0` | ¿hay comida? | bool |

## Acciones

9 acciones discretas: `stay`, `↑ ↓ ← →`, `↖ ↗ ↙ ↘` (movimiento de 1 celda).

## Algoritmo

Q-learning tabular ε-greedy: `Q[s,a] ← Q[s,a] + α·(r + γ·maxₐ' Q[s',a'] − Q[s,a])`
con `α=0.15`, `γ=0.9`, `ε=0.15`. Para estados nunca vistos se usa una **heurística
direccional** coherente con la estrategia (`heuristic_direction`): defensiva→comida/cluster
propio, agresiva→rival más cercano, equilibrada→comida o rival.

## Flujo de comunicación (frontend ↔ agente)

```
cada 10 gen:  POST /rl_move    { board_state }              → { direction, dr,dc, strategy, action_idx, old_state_tuple }
cada gen:     POST /rl_feedback{ old_state_tuple, action_idx,
                                 strategy, old_stats, new_board_state } → actualiza Q-table
```

`board_state` lo arma `serializeBoard()` en [index.html](index.html) e incluye el grid ASCII,
poblaciones, **puntos** (`blue_score`/`orange_score`) y `orange_strategy`.
