# 🦠 Conway's Game of Life — Dos Equipos + Capitanes con RL

Una batalla entre dos equipos en el Juego de la Vida de Conway, con capitanes líderes
controlados por **agentes de Reinforcement Learning** y un **sistema de puntos**.

## Inicio rápido

### 1. Abrir el juego

Haz doble clic en **`index.html`** (o ábrelo en tu navegador). Funciona sin dependencias:
el juego corre solo, con la IA local de los capitanes.

### 2. (Opcional) Activar los agentes RL en Python

Los capitanes pueden delegar sus decisiones a agentes de RL locales:

```bash
pip install -r requirements.txt
python green_captain_rl_agent.py     # 🟢 capitán verde  → puerto 5001
python orange_captain_rl_agent.py    # 🟠 capitán naranja → puerto 5000
```

Luego, en el juego:

- **🟢 RL Verde**: confirma la URL (`http://127.0.0.1:5001`) y marca *Activar*. El verde
  **elige su estrategia automáticamente** (defensiva/agresiva) según el tablero.
- **🟠 RL Naranja**: confirma la URL (`http://127.0.0.1:5000`), **elige la estrategia**
  (🛡 Defensiva / ⚖ Equilibrada / ⚔ Agresiva) y marca *Activar*.

Si un servidor no está corriendo, ese capitán usa su IA local greedy automáticamente.

## Los dos agentes RL

| | 🟢 Capitán Verde | 🟠 Capitán Naranja |
|--|------------------|--------------------|
| Estrategia | **Automática** (la decide el agente) | **La elige el humano** en la UI |
| Servidor | `green_captain_rl_agent.py` (5001) | `orange_captain_rl_agent.py` (5000) |
| Algoritmo | Q-learning tabular ε-greedy | Q-learning tabular ε-greedy |

**Estrategias** (ambos): 🛡 defensiva (reagrupar/crecer/buscar comida), ⚔ agresiva
(tomar territorio/destruir rival), ⚖ equilibrada (maximizar ventaja de puntos).

**Aprendizaje:** cada 10 generaciones el agente decide la jugada; cada generación recibe
una recompensa basada en el **sistema de puntos** y actualiza su Q-table.

## Controles

| Acción | Tecla/Botón |
|--------|-------------|
| Play / Pause | `Espacio` o ▶/⏸ |
| Avanzar 1 gen | `S` o ⏭ |
| Limpiar | `C` o 🗑 |
| Aleatorio | `R` o 🎲 |
| Equipo Verde / Naranja / Borrar | `1` / `2` / `0` |
| Pintar celdas | Click / Drag |
| Velocidad | Slider (1–60 gen/s) |

## Sistema de puntos

- **+10** por cada celda rival eliminada por rodeo (`diff ≥ 4`).
- **+0.02** por cada celda viva por generación (supervivencia).
- Visible en el header (🏅 Puntos) y usado como recompensa por los agentes RL.

El **objetivo del juego sigue siendo eliminar al rival**; los puntos guían a los capitanes.

## Paneles de logs

Esquina inferior derecha: **🟢** (RL Verde) y **🟠** (RL Naranja). Muestran el envío del
tablero, la estrategia elegida, la jugada recomendada y el movimiento ejecutado.

## Documentación

- **[GAME_RULES.md](GAME_RULES.md)** — Reglas completas + sistema de puntos
- **[AGENT_PROMPTS.md](AGENT_PROMPTS.md)** — Instrucciones/prompts y recompensa de los agentes
- **[GREEN_CAPTAIN_AGENT.md](GREEN_CAPTAIN_AGENT.md)** — Agente RL verde (estrategia automática)
- **[ORANGE_CAPTAIN_AGENT.md](ORANGE_CAPTAIN_AGENT.md)** — Agente RL naranja (estrategia humana)
- **[CAPTAIN_STRATEGY.md](CAPTAIN_STRATEGY.md)** — Estrategia local (fallback sin servidor)
- **[ARCHITECTURE.md](ARCHITECTURE.md)** — Arquitectura técnica
- **[CLAUDE.md](CLAUDE.md)** — Guía del proyecto

## Archivos Python

```
rl_common.py                 ← acciones, análisis del tablero, buckets, recompensa, heurística
green_captain_rl_agent.py    ← servidor Flask del capitán verde  (puerto 5001)
orange_captain_rl_agent.py   ← servidor Flask del capitán naranja (puerto 5000)
requirements.txt             ← flask, flask-cors, numpy
```

## Notas

- Las Q-tables viven en memoria; se reinician al apagar los servidores.
- Cambiar el tamaño de la ventana, Clear o Random reinician la partida (puntos a 0).
- ⚠️ Ya **no se usa Google Gemini** (los archivos `*_GEMINI_*` / `BLUE_CAPTAIN_AGENT.md`
  quedan como notas de obsolescencia).

---

**¡Que gane el mejor capitán! 🏆**
