# Estrategia de Capitanes (IA)

## Visión general

Cada capitán es una IA que busca la victoria mediante **decisiones posicionales óptimas** cada generación.
A diferencia de random walk, el capitán evalúa sus opciones de movimiento y elige la que maximiza
sus posibilidades de ganar (crear células aliadas o destruir rivales).

## Función de evaluación: `evaluateCaptainMove(tr, tc, myTeam, rivalTeam)`

Dado que el capitán esté en posición `(tr, tc)`, calcula una puntuación que refleja su impacto
en la próxima generación de acuerdo con las reglas de Conway + reglas custom.

### Análisis de vecindad

Para cada celda **enemiga** `(nr, nc)` adyacente al capitán en `(tr, tc)`:

```
1. Contar sus vecinos enemigos (cntA/cntB) con el capitán presente.
2. El capitán cuenta como **2** (poder especial), otros aliados como 1.
3. Si cntEnemy >= 4 → celda enemiga muere por sobrepoblación rival
   → +kills (8 o 13 según modo)
```

Para cada celda **vacía** `(nr, nc)` adyacente al capitán:

```
1. Contar vecinos propios (myCount) e enemigos (rivCount) con capitán presente.
2. Si myCount == 3 y rivCount != 3 → nace una celda del equipo del capitán
   → +births (13 o 7 según modo)
```

### Pesos adaptativos

Los coeficientes cambian según la relación de fuerzas:

| Modo | Condición | Kills | Births | Lógica |
|------|-----------|-------|--------|--------|
| **Ofensivo** | `myPop >= 80% * rivalPop` (ganando) | ×13 | ×7 | Ya dominamos; maximizar control |
| **Defensivo** | `myPop < 80% * rivalPop` (perdiendo) | ×8 | ×13 | Bajo amenaza; crecer es prioridad |

**Transición dinámica:** se recalcula cada generación basado en `popA` vs `popB`.

### Scoring final

```
score = kills * peso_kills + births * peso_births
```

El capitán elige la posición con **mayor score**.

## Espacio de búsqueda

El capitán evalúa hasta **9 candidatos**:
1. Su posición actual (si no se mueve)
2. Las 8 celdas adyacentes que estén vacías en `nextGrid`

**Razón:** movimiento limitado a vecindad Moore = impacto local, evaluable en O(1) por vecino.

## Aleatoriedad: 12% random walk

```javascript
if (Math.random() < 0.12 && candidates.length > 1) {
  bestCand = candidates[Math.floor(Math.random() * candidates.length)];
}
```

**Propósito:**
- Evitar loops deterministas (volver constantemente a la misma celda).
- Permitir tácticas que sacrifican puntuación inmediata por beneficio futuro.
- Añadir impredecibilidad que enriquece el juego.

## Ejemplo de escenario

### Configuración

```
. . . . .
. X C . .    C = Capitán verde, X = aliado, O = rival, . = vacío
. . O . .
```

El capitán está en `(1,2)`. Opciones:

1. **No moverse (1,2):** los 3 aliados vecinos hacen que O muera (diff=3+1 capitán=4). Score = 1×13=13
2. **Moverse a (0,1):** activa nacimiento en (0,0) si hay 3 aliados. Score depende de configuración.
3. **Moverse a (1,3):** debilita el ataque a O. Score bajo.

**Decisión:** El capitán elige opción 1 o 2 según puntajes recalculados.

## Limitaciones y futuras mejoras

- **Un paso adelante:** solo evalúa el impacto inmediato (una generación). No hay lookahead de múltiples turnos.
- **Sin memoria:** olvida dónde fueron los rivales. Oportunidad para clustering histórico.
- **Greedy:** maximiza el score local, no global. Puede quedar atrapado en óptimos locales.
- **Mejora posible:** MiniMax con profundidad 2-3, o monte carlo tree search para escenarios críticos.

## Integración en `computeNextGeneration()`

```javascript
// 1. Aplica reglas a todas las celdas
for (let r = 0; r < rows; r++) { ... nextGrid[idx] = next; }

// 2. Mueve capitanes (estratégico)
if (captainA) captainA = moveCaptain(captainA, TEAM_A, nextGrid);
if (captainB) captainB = moveCaptain(captainB, TEAM_B, nextGrid);

// 3. Reconteo + supervivencia obligatoria del capitán
const tmp = grid; grid = nextGrid; nextGrid = tmp;
```

El capitán se mueve **después** de que las reglas se aplican a `nextGrid`, garantizando
que sus movimientos no sean sobrescritos por la lógica estándar de nacimiento/muerte.
