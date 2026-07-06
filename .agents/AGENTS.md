# Antigravity Workspace Guide & Rules

This project implements a multiplayer **Conway's Game of Life Battle** featuring two competing teams (Green and Orange), a scoring system, food mechanics, and reinforcement learning-controlled captains (tabular Q-learning via Flask servers).

This document provides context, rules, and guidelines for the Antigravity AI coding assistant to develop, test, and maintain this codebase.

---

## 🦠 Project Overview

The project simulates a battle between **Team Green (Team A)** and **Team Orange (Team B)** on a Game of Life board. 

- **Point System**: Points are awarded for survival (+0.02 pts/cell/gen) and for surrounding/killing rival cells (+10 pts per rival cell killed by overpopulation, i.e., surrounded by 4+ rival cells).
- **Food Blocks**: Yellow 2x2 blocks. Touching food triggers a BFS on the connected cluster of that team, which duplicates up to its size onto its free border.
- **Captains**: Distinctive cells marked with a star (★). They are immune to normal death rules, count as two opposing cells to neighbor count for enemies, and move 1 cell in 8 directions (or stay still) guided by local heuristics or remote RL models.

---

## 📐 Technical Architecture

The application is structured into a lightweight, zero-dependency web frontend and local Python reinforcement learning agents:

- **Web Frontend**: A single-file application in [index.html](file:///c:/Users/fesan/OneDrive/Documentos/Game%20of%20life%20agents/index.html). It contains the grid simulation, canvas rendering, local greedy heuristics, API communication, and logs interface.
- **Python RL Backend**:
  - [rl_common.py](file:///c:/Users/fesan/OneDrive/Documentos/Game%20of%20life%20agents/rl_common.py): Shared module handling grid parsing, state discretization (bucketing), reward functions, and directional heuristics.
  - [green_captain_rl_agent.py](file:///c:/Users/fesan/OneDrive/Documentos/Game%20of%20life%20agents/green_captain_rl_agent.py): Flask server running on port `5001` for the Green Captain. Automatically decides strategy (defensive, balanced, aggressive) based on board state.
  - [orange_captain_rl_agent.py](file:///c:/Users/fesan/OneDrive/Documentos/Game%20of%20life%20agents/orange_captain_rl_agent.py): Flask server running on port `5000` for the Orange Captain. Strategy is input manually by the human in the UI.

---

## 🎮 Game Engine Simulation Rules

### Neighbor Calculations
The grid uses a finite Moore neighborhood (8 adjacent neighbors, no wrapping).
- **Captain multiplier**: If a neighbor is a captain, they count as **2** rival cells when computing overpopulation counts for opposing cells.

### Survival & Birth Rules
For a live cell of team `T` with `same` neighbors of team `T` and `diff` neighbors of the other team:
1. **Rival Overpopulation**: If `diff >= 4` $\rightarrow$ cell dies by overpopulation (adds $+10$ points to the opposing team).
2. **Survival**: If `same` is exactly `2` or `3` $\rightarrow$ cell survives.
3. **Underpopulation/Overpopulation**: Otherwise, cell dies.

For a dead cell:
- If exactly `3` neighbors are from Team A and not `3` from Team B $\rightarrow$ becomes Team A cell.
- If exactly `3` neighbors are from Team B and not `3` from Team A $\rightarrow$ becomes Team B cell.
- If exactly `3` neighbors are from both Team A and Team B $\rightarrow$ becomes Team A or B at random.

---

## 🤖 Reinforcement Learning Architecture

The captains act as RL agents updating their tabular Q-learning matrix in Python. Every 10 generations, they query the backend for a move recommendation, and every generation they send feedback containing the score updates to compute rewards.

### State Space (Discretized Tuple)
The board state is discretized into a hashable state tuple using the following buckets:
- `pop_bucket(pop)`: 5 categories representing population size.
- `ratio_bucket(my_pop, rival_pop)`: 5 levels of relative population advantage/disadvantage.
- `score_bucket(score_diff)`: 5 levels of score difference.
- `isolation_bucket(isolation_ratio)`: 3 levels of cluster fragmentation (compact, dispersed, highly fragmented).
- `STRATEGY_IDX`: Active strategy index (0: defensive, 1: balanced, 2: aggressive).
- `food_blocks > 0`: Boolean indicating if food exists on the board.

### Action Space
A 1D array of 9 actions representing displacement `(dr, dc)`:
- `0`: Stay still `(0, 0)`
- `1-8`: Move to one of the 8 adjacent directions.

### Reward Function
Rewards are dynamically computed based on the selected strategy:
- **Defensive**: $+2.0 \times \Delta\text{my\_pop} + 0.5 \times (\Delta\text{my\_score} - \Delta\text{rival\_score})$
- **Aggressive**: $-2.0 \times \Delta\text{rival\_pop} + 0.5 \times (\Delta\text{my\_score} - \Delta\text{rival\_score})$
- **Balanced**: $\Delta\text{my\_score} - \Delta\text{rival\_score}$
- **Terminal rewards**: $+100.0$ for victory (eliminating rival), $-100.0$ for defeat.

---

## 💻 Developer Guide & Commands

> [!IMPORTANT]
> The web application must remain single-file. Do not split logic or styles into external files, and do not introduce compilers or build steps for `index.html`.

### Installation & Environment
Python requirements are specified in [requirements.txt](file:///c:/Users/fesan/OneDrive/Documentos/Game%20of%20life%20agents/requirements.txt):
```bash
pip install -r requirements.txt
```

### Running the Python Agents
Start the Flask servers in separate terminal sessions:
```bash
# Orange Captain RL Agent (Port 5000)
python orange_captain_rl_agent.py

# Green Captain RL Agent (Port 5001)
python green_captain_rl_agent.py
```

### Verification & Testing Flow
1. **Open Frontend**: Simply open [index.html](file:///c:/Users/fesan/OneDrive/Documentos/Game%20of%20life%20agents/index.html) in a browser.
2. **Verify Connectivity**: Enable RL switches in the frontend UI and check the debug logs in the bottom-right panels. Verify HTTP request statuses and Q-value updates.
3. **Verify Simulation behavior**: Place patterns (gliders, pulsars), trigger food collisions to observe duplication popups, and verify scoring updates.
