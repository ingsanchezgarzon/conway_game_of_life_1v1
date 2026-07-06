# Roadmap — Dos IAs compitiendo bajo distintas estrategias de RL

## Objetivo del proyecto

Dos "capitanes" (IAs) compiten en el Juego de la Vida de dos equipos. El objetivo
es **doble**:

1. 🎮 **Diversión:** ver la competición entre dos cerebros distintos.
2. 🧠 **Educativo:** entender los algoritmos de **Reinforcement Learning en acción**,
   comparando lado a lado cómo aprenden y se comportan diferentes algoritmos sobre
   exactamente el mismo problema (misma representación de estado, misma recompensa).

El sistema está dividido en **dos fases**.

---

## 🟢 Fase 1 — Offline (ACTUAL)

Cerebros **locales pre-creados**: algoritmos clásicos de RL tabular que corren en
servidores Python locales. No requieren red externa ni claves API.

| Algoritmo | Tipo | Idea clave |
|-----------|------|-----------|
| **Q-Learning** | TD control, *off-policy* | Aprende la política óptima greedy: `target = r + γ·max Q(s',·)` |
| **SARSA** | TD control, *on-policy* | Aprende la política que realmente sigue (incluida su exploración): `target = r + γ·Q(s',a')` |
| **Expected SARSA** | TD control, *on-policy* | Como SARSA pero con el valor esperado de la política → menor varianza |

**Comparar algoritmos es el corazón de la Fase 1.** Por defecto:
- 🟢 Capitán **Verde** → Q-Learning (y elige su estrategia automáticamente).
- 🟠 Capitán **Naranja** → SARSA (su estrategia la elige el humano).

Cada uno se puede cambiar en caliente desde la UI (menús 🧠 *Algoritmo de RL*), lo
que llama a `POST /set_algorithm` en el servidor correspondiente. Cada algoritmo
mantiene su propia Q-table, así que conmutar no borra lo aprendido.

### Cómo se integran las piezas (Fase 1)

```
index.html (frontend, single-file)
   │  serializeBoard()  → estado ASCII + JSON
   │  cada 100 gen: POST /rl_move      → recibe un PLAN de 10 movimientos
   │  cada 10  gen: ejecuta 1 movimiento del plan (el capitán SIEMPRE se mueve)
   │  cada 100 gen: POST /rl_feedback  → recompensa sobre el horizonte (aprende)
   ▼
green_captain_rl_agent.py (:5001)   orange_captain_rl_agent.py (:5000)
   │  servidores Flask "delgados" (solo rutas + mapeo de claves)
   ▼
agents.py  ← cerebros intercambiables (QLearningBrain / SarsaBrain / ExpectedSarsaBrain)
   ▼
rl_common.py ← estado discreto (buckets), recompensa, plan de movimientos, heurística
```

---

## 🔵 Fase 2 — Online (IMPLEMENTADA, coexiste con la Fase 1)

Los cerebros pueden ser **modelos de IA vía API** (**Anthropic** o **Google Gemini**).
**No reemplaza** a la Fase 1: cada capitán elige su cerebro de forma independiente, así
que son posibles todas las combinaciones:

| Verde | Naranja | Resultado |
|-------|---------|-----------|
| RL | RL | Fase 1 pura (comparar algoritmos) |
| RL | API | RL vs LLM |
| API | API | LLM vs LLM (p. ej. Claude vs Gemini) |

`ApiBrain` (en [agents.py](agents.py)) implementa la misma interfaz `BaseBrain`, por lo
que los servidores no cambian sus rutas. Las llamadas se hacen **server-side** (Python,
vía `urllib` stdlib — sin SDKs): la clave API se queda en el servidor local, nunca viaja
al navegador.

### Eficiencia de tokens (diseño clave)

El LLM se consulta **una vez cada 100 generaciones** por capitán y se le envía lo MÍNIMO:

- **System prompt estático (cacheado):** reglas, vocabulario de acciones (N/S/E/W/NE…),
  contrato de salida y condiciones de victoria. Con *prompt caching* de Anthropic
  (`cache_control: ephemeral`) su coste se amortiza casi a cero tras la primera llamada.
- **Mensaje dinámico mínimo (~150 tokens):** agregados (gen/límite, puntajes/meta,
  poblaciones, clusters), posición del capitán, **direcciones+distancia** a lo más cercano
  (comida/rival/aliado), una **ventana ASCII local** alrededor del capitán (radio 4, los
  capitanes actúan localmente) y la **última recompensa** (para que el modelo se adapte).
- **Salida ~60 tokens:** JSON estricto `{"strategy","moves":[N tokens brújula]}`.

Helpers en [rl_common.py](rl_common.py): `local_window()`, `nearest_targets()`,
`COMPASS_TO_DELTA`. Construcción del prompt: `ApiBrain._build_user_message()`.

**Robustez:** si no hay clave API, el modelo falla, o la respuesta no parsea, el cerebro
cae a un **plan heurístico local** (nunca rompe la partida). El origen de cada plan se
reporta como `source: "llm" | "fallback"`.

### Pendiente / mejoras futuras
- [ ] Caché/espaciado adicional ante límites de tasa.
- [ ] Few-shot con historial de jugadas exitosas.
- [ ] Métricas de coste/tokens por partida en el dashboard.

---

## Extender con un nuevo algoritmo (Fase 1)

1. Crear una subclase de `TabularBrain` en [agents.py](agents.py) e implementar
   `_td_target(self, reward, new_state)`.
2. Añadirla a `BRAIN_REGISTRY` y a `PHASE1_ALGORITHMS`.
3. Añadir su `<option>` en los `<select id="greenAlgo">` / `<select id="orangeAlgo">`
   de [index.html](index.html).

No hay que tocar los servidores: son agnósticos al algoritmo.
