# Reglas del Juego: Conway's Game of Life — Dos Equipos + Capitanes

## Estado del juego

El tablero es una malla de `cols × rows` celdas. Cada celda puede estar:
- **Muerta** (vacía, fondo oscuro)
- **Viva (Equipo A)** — cian/verde con glow
- **Viva (Equipo B)** — naranja con glow
- **Comida** — amarillo claro, bloques 2×2, desaparece cuando se toca

Además, cada equipo tiene un **Capitán** — una celda especial con ★, que es IA jugable.

## Reglas de supervivencia y muerte (cada generación)

### Vecindario de Moore (8 vecinos)

Cada celda viva cuenta sus vecinos en las 8 direcciones (no diagonales, incluidas diagonales):
- Vecinos del **mismo equipo**: `same`
- Vecinos del **equipo rival**: `diff`

### Celda viva normal

| Condición | Resultado |
|-----------|-----------|
| `diff >= 4` | Muere (sobrepoblación rival) |
| `same == 2 ó same == 3` | Sobrevive |
| Otro caso | Muere |

### Celda muerta (reproducción)

Si exactamente 3 vecinos de un equipo (y NO exactamente 3 del otro):
- Nace una celda de ese equipo

Si exactamente 3 del Equipo A y 3 del Equipo B:
- Nace celda de A o B al azar (50/50)

## Reglas de Capitán

### Inmunidad

El capitán **nunca muere** por las reglas normales de supervivencia/sobrepoblación.
Solo es eliminado si **todas las demás celdas de su equipo mueren primero**.
En ese momento, el capitán perece también y el juego termina (el otro equipo gana).

### Poder x2 contra rivales

El capitán cuenta como **2 vecinos enemigos** para celdas rivales (en lugar de 1).

**Efecto:** hace más fácil que celdas rivales alcancen `diff >= 4` y mueran cerca del capitán.

### Reproducción normal

El capitán cuenta como **1 vecino propio** para reproducción/supervivencia de aliados.
No es especial en este sentido — simplemente vive.

### Movimiento estratégico

Cada generación, el capitán se desplaza a una celda vacía adyacente elegida por IA.

**Algoritmo:**
1. Evalúa su posición actual + todas las celdas vacías adyacentes
2. Puntúa cada opción según:
   - Cuántas celdas rivales mataría (por alcanzar `diff >= 4`)
   - Cuántas celdas aliadas nacerían (por tener exactamente 3 vecinos propios sin conflicto 3-3)
3. Elige la opción con mayor puntuación
4. 12% de probabilidad: ignora estrategia y se mueve al azar (evita loops)

Ver [CAPTAIN_STRATEGY.md](CAPTAIN_STRATEGY.md) para detalles.

## Regla de comida

### Bloques 2×2

La comida aparece en bloques de 4 celdas (2×2). Color amarillo (`#fef08a`).
- Al inicio: 10 bloques
- Regeneración: 4 nuevos bloques cada 20 generaciones

### Duplicación de cluster

Cuando **cualquier celda viva** de un equipo toca (adyacencia Moore) una celda de comida:

1. Se identifica el **cluster** — todas las celdas del mismo equipo conectadas (incluye diagonales)
2. Se calcula la **frontera** — celdas vacías adyacentes al cluster
3. Se **duplica el cluster**: se añaden `min(tamaño_cluster, frontera_disponible)` celdas nuevas en la frontera
4. El bloque de comida (las 4 celdas 2×2) se consume y desaparece
5. Aparece un popup flotante **"×2"** del color del equipo

**Limitación:** un cluster solo se duplica una vez por generación (aunque toque múltiples bloques).

## Sistema de puntos

Cada equipo acumula un puntaje visible en el header (🏅 Puntos).

| Fuente | Valor | Detalle |
|--------|-------|---------|
| **Eliminar rival** | +10 por celda | Cuando una celda rival muere por rodeo (`diff ≥ 4`), el atacante anota. Popup `+N pts`. |
| **Supervivencia** | +0.02 por celda viva / generación | Valor pequeño; más células vivas durante más generaciones = más puntos. |

Los capitanes son inmunes: su "muerte" no otorga puntos al rival.

**Uso de los puntos:** el objetivo del juego sigue siendo **eliminar al otro equipo**, pero
los puntos guían a los capitanes-IA:
- El **capitán azul (Gemini)** recibe `blue_score`/`orange_score` en cada consulta.
- El **capitán naranja (RL)** usa la variación de puntos como señal de recompensa
  (`Δscore propio − Δscore rival`) y la ventaja de puntos como parte de su estado.

## Condición de victoria

El juego **termina** cuando una de dos cosas ocurre:

| Condición | Ganador |
|-----------|---------|
| `popA == 0` (todas las células verdes muertas, incluido capitán A) | **Equipo B (Naranja)** |
| `popB == 0` (todas las células naranjas muertas, incluido capitán B) | **Equipo A (Verde)** |

Un popup de victoria muestra:
- Quién ganó (emoji + color + nombre)
- En qué generación
- Cuántas células supervivientes

Botón "↺ Jugar de nuevo" reinicia con un setup aleatorio nuevo (mismas naves, diferentes posiciones).

## Setup inicial

Cada partida arranca con:

**Por equipo:**
- 4 spaceships clásicos de Conway en posiciones aleatorias:
  - Glider (5 celdas)
  - LWSS — Lightweight spaceship (9 celdas)
  - MWSS — Middleweight spaceship (11 celdas)
  - HWSS — Heavyweight spaceship (13 celdas)
- 1 Gosper Glider Gun (dispara gliders continuamente)

**Total:** 8 spaceships (4 por equipo) + 2 guns.

Equipo B obtiene versiones espejo horizontalmente para que avancen en direcciones opuestas.

**Capitanes:** elegidos al azar entre las celdas iniciales de cada equipo.

**Comida:** 10 bloques 2×2 distribuidos al azar en celdas libres.

## Controles

| Acción | Tecla/Botón |
|--------|-------------|
| Play / Pause | `Espacio` o botón ▶/⏸ |
| Avanzar 1 generación | `S` o botón ⏭ |
| Limpiar tablero | `C` o botón 🗑 |
| Llenar aleatorio | `R` o botón 🎲 |
| Seleccionar Equipo A | `1` o botón ● Verde |
| Seleccionar Equipo B | `2` o botón ● Naranja |
| Borrar celdas | `0` / `E` o botón ✕ |
| Cambiar velocidad | Slider (1–60 gen/s) |
| Colocar patrón | Selector + click |

## Visualización

- **Celdas vivas A:** cian/verde con glow
- **Celdas vivas B:** naranja con glow
- **Capitán A:** cian brillante + ★ oscura, doble glow
- **Capitán B:** naranja pálido + ★ + doble glow
- **Comida:** amarillo claro con glow
- **Malla:** líneas sutiles de separación

Transiciones suaves de nacimiento/muerte por interpolación de alpha (sin parpadeos).

## Diferencias con Conway estándar

| Aspecto | Estándar | Este juego |
|---------|----------|-----------|
| **Teams** | 1 población | 2 equipos compitiendo |
| **Reglas** | 2-3 supervivencia, 3 nacimiento | 2-3 supervivencia + 4+ rivales = muerte |
| **Capitanes** | N/A | Immune leader con IA estratégica |
| **Comida** | No | Duplica clusters al tocar |
| **Victoria** | N/A | Un equipo elimina al otro |
