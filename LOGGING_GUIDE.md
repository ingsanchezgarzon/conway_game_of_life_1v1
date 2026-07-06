# Logging System Guide

## Overview

The Game of Life agents now include a comprehensive logging system that tracks:
1. **Communication logs** - Interactions between the game and RL agents
2. **Game statistics** - Population, scores, and game progression
3. **Session tracking** - Unique session IDs for each game session

## Changes Made

### 1. RL Communication Frequency
- **Changed from:** Every 10 generations
- **Changed to:** Every 100 generations
- **File:** `index.html` line 567
- **Reason:** Reduces server load and allows for more meaningful game progression before agent decisions

### 2. HTML Changes (`index.html`)

#### New Constants
```javascript
const RL_DECIDE_EVERY = 100;  // Changed from 10
const SESSION_ID = new Date().toISOString().replace(/[:.]/g, '-').slice(0, -5);
```

#### New Functions
- `logCommunication()` - Records agent-server communication
- `exportCommunicationLog()` - Saves communication log to CSV and downloads it
- `exportGameStats()` - Saves game statistics to CSV and downloads it

#### Modified Functions
- `callGreenRLAPI()` - Now logs each request/response
- `callRLAPI()` - Now logs each request/response
- `checkWin()` - Now exports logs when game ends

### 3. Python Agent Changes

Both `green_captain_rl_agent.py` and `orange_captain_rl_agent.py` now include:

#### Imports
```python
import csv
import os
from datetime import datetime
```

#### Logging Infrastructure
```python
LOGS_DIR = "rl_logs"
CURRENT_SESSION_ID = None
COMMUNICATION_LOG_FILE = None

def get_communication_log_file():
    # Creates session-specific log file on first call
    
def log_communication(generation, msg_type, message, status):
    # Appends communication to CSV log
```

#### CSV Log Format
```
timestamp,generation,msgType,message,status,sessionId
2024-01-15T10:30:45.123456,100,REQUEST,Received board state,RECEIVED,20240115_103045
2024-01-15T10:30:45.234567,100,RESPONSE,Strategy: aggressive...,SUCCESS,20240115_103045
```

## Log Files Generated

### Browser-Collected Communication Logs
- **Location:** `output/` directory (project root)
- **Naming:** `rl_communication_YYYY-MM-DDTHH-MM-SS.csv`
- **Format:** CSV with columns: timestamp, agent, generation, msgType, message, status, sessionId
- **Content Types:**
  - `REQUEST` - Board state sent to agent
  - `RESPONSE` - Agent's decision received back
  - `FEEDBACK` - Q-learning update feedback
  - `ERROR` - Request failed
- **Created:** Automatically when game ends
- **Accumulation:** One file per game session

### Game Statistics CSV
- **Location:** `output/` directory (project root)
- **Naming:** `game_stats_YYYY-MM-DDTHH-MM-SS.csv`
- **Format:** CSV with columns: generation, popA, popB, scoreA, scoreB, foodBlocks, status
- **Content:**
  - Each row represents a generation snapshot
  - Final row marks game end with winner status
- **Created:** Automatically when game ends
- **Accumulation:** One file per game session

### Agent-Side Communication Logs (Persistent)
- **Location:** `rl_logs/` directory
- **Naming:** `[green|orange]_communication_YYYYMMDD_HHMMSS.csv`
- **Format:** CSV with columns: timestamp, generation, msgType, message, status, sessionId
- **Content Types:**
  - `REQUEST` - Board state received
  - `RESPONSE` - Decision computed and sent
  - `FEEDBACK` - Q-learning update received
  - `ERROR` / `FEEDBACK_ERROR` - Errors logged
- **Created:** Automatically by agents (survives agent restart)
- **Accumulation:** Files persist; one per agent session

## Usage

### Starting the Agents
```bash
# Terminal 1 - Green Agent
python green_captain_rl_agent.py
# Creates logs in rl_logs/green_communication_*.csv

# Terminal 2 - Orange Agent  
python orange_captain_rl_agent.py
# Creates logs in rl_logs/orange_communication_*.csv
```

### Playing the Game
1. Open `index.html` in browser
2. Enable both RL agents (green auto-enabled, orange via UI)
3. Play game normally
4. When game ends:
   - Communication logs are appended to agent CSV files
   - Game statistics CSV is automatically downloaded
   - Two files download to your Downloads folder

### Accessing Logs

**Browser-Collected Logs (Quick Analysis):**
- Located in `output/` directory
- Format: `rl_communication_YYYY-MM-DDTHH-MM-SS.csv`
- Timestamp uses ISO format with hyphens
- One file per game session

**Game Statistics:**
- Located in `output/` directory
- Format: `game_stats_YYYY-MM-DDTHH-MM-SS.csv`
- One file per game session
- Ready for immediate analysis

**Agent-Side Logs (Historical/Debugging):**
- Located in `rl_logs/` subdirectory
- One file per agent per session
- Format: `[green|orange]_communication_YYYYMMDD_HHMMSS.csv`
- Timestamp uses compact format (no hyphens)
- Survives agent server restart

## CSV Schema

### Communication Log
| Column | Type | Example |
|--------|------|---------|
| timestamp | ISO-8601 | 2024-01-15T10:30:45.123456 |
| generation | Integer | 100 |
| msgType | String | REQUEST, RESPONSE, FEEDBACK, ERROR |
| message | String | Strategy: aggressive, Move: UP |
| status | String | SENT, RECEIVED, SUCCESS, FAILED |
| sessionId | String | 20240115_103045 |

### Game Statistics
| Column | Type | Example |
|--------|------|---------|
| generation | Integer | 0 |
| popA | Integer | 50 |
| popB | Integer | 48 |
| scoreA | Integer | 120 |
| scoreB | Integer | 105 |
| foodBlocks | Integer | 4 |
| status | String | ongoing, GREEN_WIN, ORANGE_WIN, TIE |

## Data Analysis

The CSV files are structured for easy analysis:

```python
import pandas as pd

# Load game statistics
stats = pd.read_csv('game_stats_YYYYMMDDTHHMMSS.csv')

# Get final winner
winner = stats.iloc[-1]['status']

# Plot population over time
import matplotlib.pyplot as plt
plt.plot(stats['generation'], stats['popA'], label='Green')
plt.plot(stats['generation'], stats['popB'], label='Orange')
plt.legend()
plt.show()
```

## Building Knowledge

Over multiple game sessions, you'll accumulate:

1. **Agent behavior patterns** - How agents respond to different board states
2. **Strategy effectiveness** - Which strategies work best against each other
3. **Learning curves** - How Q-learning improves over time
4. **Population dynamics** - How teams interact and evolve

All captured in structured CSV format for ML analysis.

## Troubleshooting

### Logs not appearing
- Check that `rl_logs/` directory exists (agents create it automatically)
- Verify Python agents are running (check terminal for output)
- Check browser console for errors

### Missing game stats
- Ensure game completes (someone wins/loses)
- Check browser Downloads folder
- Check browser security settings for file downloads

### Incomplete communication logs
- Agents only log when /rl_move or /rl_feedback is called
- With 100-generation intervals, fewer logs will be recorded
- Each log entry is added when the agent processes a request

## Performance Notes

- **Reduced frequency:** Every 100 generations reduces server communication by 90%
- **Log storage:** Each CSV file is small (~5KB per hour of gameplay)
- **Download:** CSVs download automatically when game ends
- **Memory:** Game keeps communication log in memory (cleared per session)
