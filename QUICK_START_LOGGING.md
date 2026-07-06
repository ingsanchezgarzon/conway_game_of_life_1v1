# Quick Start: Logging System

## What Changed?

✅ **Agent Communication Frequency**
- Now communicates every **100 generations** (was 10)
- Reduces server load by 90%

✅ **Automatic CSV Logging**
- Browser logs all agent communication
- Both Python agents log to files
- Game statistics saved on exit

✅ **Session Tracking**
- Each game session gets a unique ID
- Easy to correlate logs across systems

## How to Use

### Step 1: Start the Agents
```bash
# Terminal 1
python green_captain_rl_agent.py

# Terminal 2  
python orange_captain_rl_agent.py
```

Both will output:
```
🟢 Green Captain RL Agent corriendo en http://127.0.0.1:5001
🟠 Orange Captain RL Agent corriendo en http://127.0.0.1:5000
```

### Step 2: Play the Game
1. Open `index.html` in browser
2. Green agent auto-enabled
3. Enable Orange agent via UI buttons
4. Play normally
5. **Agent makes decisions every 100 generations** (instead of every 10)

### Step 3: Game Ends
When someone wins/loses, two files are automatically saved to the project:
```
output/
├── rl_communication_2024-01-15T10-30-45.csv   ← Agent communication
└── game_stats_2024-01-15T10-30-45.csv         ← Game progression
```

Check the **output/** folder in your project directory!

### Step 4: Find All Logs
All logs and stats are organized in the project:
```
output/
├── rl_communication_2024-01-15T10-30-45.csv    ← Browser-collected logs
├── game_stats_2024-01-15T10-30-45.csv          ← Game progression
├── rl_communication_2024-01-15T10-31-00.csv    ← Next game
└── game_stats_2024-01-15T10-31-00.csv

rl_logs/
├── green_communication_20240115_103045.csv     ← Agent-side logs
└── orange_communication_20240115_103045.csv    ← Persist across restarts
```

Both accumulate over multiple game sessions.

## Example Output

### Communication Log (CSV)
```
timestamp,generation,msgType,message,status,sessionId
2024-01-15T10:30:45.123456,100,REQUEST,Sending board state,SENT,20240115_103045
2024-01-15T10:30:45.234567,100,RESPONSE,Strategy: aggressive Move: UP,SUCCESS,20240115_103045
2024-01-15T10:30:45.345678,101,FEEDBACK,Reward: 2.50 Q-update: 0.4200 -> 0.4357,SUCCESS,20240115_103045
2024-01-15T10:30:50.456789,200,REQUEST,Sending board state,SENT,20240115_103045
```

### Game Stats (CSV)
```
generation,popA,popB,scoreA,scoreB,foodBlocks,status
0,128,132,0,0,10,ongoing
100,125,135,250,240,8,ongoing
200,120,140,480,500,6,ongoing
300,115,142,710,800,4,ongoing
400,105,148,920,1050,2,ongoing
500,0,155,1200,1400,0,ORANGE_WIN
```

## Key Files Modified

| File | Change |
|------|--------|
| `index.html` | RL_DECIDE_EVERY: 10 → 100, added logging functions |
| `green_captain_rl_agent.py` | Added CSV logging to `rl_logs/` directory |
| `orange_captain_rl_agent.py` | Added CSV logging to `rl_logs/` directory |

## What Gets Logged?

### From Browser
- When board state is sent to agent (REQUEST)
- When agent responds with decision (RESPONSE)
- When error occurs (ERROR)
- All communication in one CSV file at end of game

### From Each Agent Server
- When board state arrives (REQUEST)
- When decision is sent back (RESPONSE)
- When Q-learning feedback is received (FEEDBACK)
- Separate CSV file per agent per session
- Accumulated in `rl_logs/` directory

## Frequency Now

| Event | Frequency |
|-------|-----------|
| Agent decision | Every 100 generations ↑ (was 10) |
| Communication log entry | Each decision + each feedback |
| Game stats recorded | Every generation |
| CSV download | When game ends |

## Troubleshooting

**Q: No CSV files downloaded**
- A: Ensure game actually ended (one team lost)
- Check Downloads folder
- Check browser console for errors

**Q: `rl_logs/` directory doesn't exist**
- A: It's created automatically by agents on first run
- Check project directory after agents start

**Q: Very few log entries**
- A: That's correct! Agents only log every 100 generations
- A game lasting 500 generations = 5 agent decisions
- Plus feedback logs (one per generation after decision)

**Q: Different timestamps in browser vs agent logs**
- A: Normal - browser time ≠ server time
- Use `generation` number to correlate instead

## Analyzing the Data

### Simple Excel Analysis
1. Open CSV in Excel/Google Sheets
2. Use column filters to see:
   - Only RESPONSE entries (actual decisions)
   - Only ERROR entries (failed requests)
   - Track Q-values in FEEDBACK messages

### Python Analysis
```python
import pandas as pd

# Communication patterns
comm = pd.read_csv('rl_communication_*.csv')
print(comm['msgType'].value_counts())

# Game trajectory  
stats = pd.read_csv('game_stats_*.csv')
print(f"Winner: {stats.iloc[-1]['status']}")
print(f"Duration: {stats.iloc[-1]['generation']} generations")
print(f"Final Score: A={stats.iloc[-1]['scoreA']}, B={stats.iloc[-1]['scoreB']}")
```

### Building Knowledge Base
After multiple games:
1. Compare strategies (defensive vs aggressive vs balanced)
2. Track learning (Q-values over time)
3. Identify winning patterns
4. Analyze population dynamics

## One More Thing...

The frequency change (10 → 100 generations) means:
- ✅ Fewer server requests (better performance)
- ✅ More room for organic game evolution
- ✅ Easier to see effects of agent decisions
- ✅ Less noisy data for analysis
- ⚠️  Agents get less frequent feedback (by design - this is intended for more meaningful decisions)

Happy analyzing! 🎮📊
