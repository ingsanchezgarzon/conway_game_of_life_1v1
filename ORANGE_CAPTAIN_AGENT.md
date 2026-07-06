# Agente RL — Capitán Naranja 🟠

Agente de **Reinforcement Learning local** igual que el verde, salvo que la
**estrategia la elige el jugador humano** desde la interfaz (no es automática).

- Código: [orange_captain_rl_agent.py](orange_captain_rl_agent.py) (+ [rl_common.py](rl_common.py))
- Puerto por defecto: **5000**
- Instrucción/prompt conceptual: ver [AGENT_PROMPTS.md](AGENT_PROMPTS.md)

## Estrategia elegida por el humano

En el modal **🟠 RL Naranja** hay tres botones:

| Botón | Estrategia | Efecto en el agente |
|-------|-----------|---------------------|
| 🛡 Defensiva | `defensive` | Premia crecer y conservar células (reagrupar) |
| ⚖ Equilibrada | `balanced` | Premia la ventaja de puntos |
| ⚔ Agresiva | `aggressive` | Premia reducir/destruir al rival |

La estrategia elegida viaja en `board_state.status.orange_strategy` (lo añade
`serializeBoard()` en [index.html](index.html)). El agente:

- Aprende una **política Q distinta por estrategia** (la estrategia es parte del estado).
- Da forma a su **recompensa** según la estrategia (`compute_reward`).
- Cambia de comportamiento al instante si el humano cambia la estrategia.

## Cómo ejecutarlo

```bash
pip install -r requirements.txt
python orange_captain_rl_agent.py       # http://127.0.0.1:5000
```

Luego en el juego: botón **🟠 RL Naranja** → URL → elige estrategia → *Activar RL Naranja* → Guardar.

## Comunicación (idéntica al verde)

| Método | Ruta | Descripción |
|--------|------|-------------|
| POST | `/rl_move` | Recibe `board_state` (con `orange_strategy`), devuelve la jugada |
| POST | `/rl_feedback` | Actualiza la Q-table con la recompensa por puntos |
| GET | `/health` | `{agent:"orange", states_learned:N}` |

- **Cada 10 generaciones** decide la jugada; **cada generación** recibe feedback de puntos.
- Si el servidor no responde, usa la estrategia local greedy (`moveCaptain`).

## Diferencia clave con el verde

| | Verde 🟢 | Naranja 🟠 |
|--|---------|-----------|
| Estrategia | Automática (`choose_strategy_auto`) | La elige el humano (botones UI) |
| Puerto | 5001 | 5000 |
| Resto (estado, acciones, recompensa, Q-learning) | Igual | Igual |
