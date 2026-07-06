# Agente RL — Capitán Verde 🟢

Reemplaza al antiguo "Gemini Brain". El capitán verde es ahora un **agente de
Reinforcement Learning local** que **elige su estrategia automáticamente** según el
estado del tablero.

- Código: [green_captain_rl_agent.py](green_captain_rl_agent.py) (+ [rl_common.py](rl_common.py))
- Puerto por defecto: **5001**
- Instrucción/prompt conceptual: ver [AGENT_PROMPTS.md](AGENT_PROMPTS.md)

## Qué lo hace "dinámico"

Cada 10 generaciones analiza el tablero (`analyze_board`) y decide su estrategia
(`choose_strategy_auto`) en función de:

- **Dónde están sus celdas** y cuántas hay (población propia vs rival).
- **Clusters**: cuántos grupos conectados tiene y el tamaño del mayor.
- **Células aisladas**: proporción de celdas sin vecinos propios (fragmentación).
- **Comida**: si hay bloques amarillos para multiplicar población.

| Estrategia | Cuándo la elige | Qué hace |
|-----------|-----------------|----------|
| 🛡 Defensiva | Va perdiendo o muy fragmentado | Reagrupar, crecer, buscar comida |
| ⚔ Agresiva | Domina y está compacto | Avanzar al rival, tomar territorio, destruir |
| ⚖ Equilibrada | Situación pareja | Maximizar la ventaja de puntos |

La estrategia activa se muestra en el panel de logs 🟢 en tiempo real.

## Cómo ejecutarlo

```bash
pip install -r requirements.txt
python green_captain_rl_agent.py        # http://127.0.0.1:5001
```

Luego en el juego: botón **🟢 RL Verde** → confirma la URL → marca *Activar RL Verde* → Guardar.

## Aprendizaje por puntos (en tiempo real)

- **Cada generación** el frontend envía feedback (`/rl_feedback`) con las estadísticas
  previas y el nuevo estado; el agente calcula la recompensa (`compute_reward`) según la
  estrategia y actualiza su Q-table.
- **Cada 10 generaciones** pide la jugada (`/rl_move`).

La recompensa se basa en el **sistema de puntos** (kills + supervivencia) descrito en
[GAME_RULES.md](GAME_RULES.md).

## Endpoints

| Método | Ruta | Descripción |
|--------|------|-------------|
| POST | `/rl_move` | Recibe `board_state`, devuelve `{direction, dr, dc, strategy, action_idx, old_state_tuple}` |
| POST | `/rl_feedback` | Recibe `old_state_tuple, action_idx, strategy, old_stats, new_board_state`; actualiza Q-table |
| GET | `/health` | `{agent:"green", states_learned:N}` |

## Notas

- Q-table en memoria (se reinicia al apagar el servidor). Para persistir, serializa `Q_TABLE`.
- Si el servidor no está disponible, el capitán usa su estrategia **local greedy**
  (`moveCaptain` en index.html) automáticamente.
