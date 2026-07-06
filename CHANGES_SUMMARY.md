# Summary of Changes: Logging & Frequency Updates

Date: 2024-01-15  
Changes: Agent communication frequency increased to 100 generations, comprehensive CSV logging added

## Key Changes

### 1. Agent Communication Frequency
- **File:** `index.html` (line 566)
- **Change:** `RL_DECIDE_EVERY` constant updated
  - **Before:** `10` generations
  - **After:** `100` generations
- **Impact:** RL agents now make decisions every 100 generations instead of 10
  - Reduces server communication by 90%
  - Allows longer game progression between decisions
  - Better for observing emergent behavior

### 2. Session Tracking
- **File:** `index.html` (line 567)
- **New:** `SESSION_ID` constant
  - Format: `YYYYMMDDTHH-MM-SS`
  - Unique identifier for each game session
  - Used to correlate logs across game and agents

## Browser-Side Logging (index.html)

### New Functions

#### `logCommunication(timestamp, agent, generation, msgType, message, status)`
- Records agent-server communication events
- Parameters:
  - `timestamp`: ISO-8601 format time
  - `agent`: 'GREEN' or 'ORANGE'
  - `generation`: Current game generation
  - `msgType`: Type of message (REQUEST, RESPONSE, FEEDBACK, ERROR)
  - `message`: Descriptive text
  - `status`: SENT, RECEIVED, SUCCESS, or FAILED
- Stores in-memory until game ends

#### `exportCommunicationLog()`
- Converts communication log to CSV
- Sends to backend (if endpoint exists) for persistent storage
- Automatically downloads as `rl_communication_{SESSION_ID}.csv`
- Called when game ends

#### `exportGameStats()`
- Exports game statistics from `history[]` array
- Includes: generation, populations, scores, food blocks, winner
- Automatically downloads as `game_stats_{SESSION_ID}.csv`
- Called when game ends

### Modified Functions

#### `callGreenRLAPI()`
- Added logging calls:
  - `logCommunication()` on request send
  - `logCommunication()` on response receive
  - `logCommunication()` on error

#### `callRLAPI()` (Orange Agent)
- Added logging calls:
  - `logCommunication()` on request send
  - `logCommunication()` on response receive
  - `logCommunication()` on error

#### `checkWin()`
- Added automatic export of logs when game ends
- Calls `exportCommunicationLog()` and `exportGameStats()` with 500ms delay

## Server-Side Logging (Python Agents)

### New Imports
```python
import csv
import os
from datetime import datetime
```

### New Infrastructure

#### `LOGS_DIR` (string constant)
- Directory name: `"rl_logs"`
- Created automatically if doesn't exist
- Stores all communication logs

#### `CURRENT_SESSION_ID` (global)
- Generated on first log call
- Format: `YYYYMMDDHHMMSS` (different from browser SESSION_ID for clarity)
- Matches across all logs for a single agent session

#### `COMMUNICATION_LOG_FILE` (global)
- Path to current session's CSV file
- Naming: `[green|orange]_communication_YYYYMMDD_HHMMSS.csv`
- Created on first call to `get_communication_log_file()`

#### `get_communication_log_file()` function
- Lazy initialization of log file
- Creates `rl_logs/` directory if needed
- Writes CSV header on first call
- Returns path for subsequent calls

#### `log_communication(generation, msg_type, message, status)` function
- Appends one row to CSV log
- Called after each request/response/feedback
- Thread-safe file operations

### Modified Routes

#### `/rl_move` endpoint (both agents)
- Wrapped in try/except for error logging
- Logs: REQUEST received, RESPONSE sent, or ERROR occurred
- Includes generation number and move information

#### `/rl_feedback` endpoint (both agents)
- Wrapped in try/except for error logging
- Logs: FEEDBACK on success, FEEDBACK_ERROR on failure
- Includes Q-learning update details
- Format: `Reward: X.XX, Q-update: old.xxxx -> new.xxxx`

## CSV Log Formats

### Communication Log Structure
```
timestamp,generation,msgType,message,status,sessionId
2024-01-15T10:30:45.123456,100,REQUEST,Sending board state,SENT,20240115_103045
2024-01-15T10:30:45.234567,100,RESPONSE,Strategy: aggressive Move: UP,SUCCESS,20240115_103045
2024-01-15T10:30:45.345678,101,FEEDBACK,Reward: 2.50 Q-update: 0.4200 -> 0.4357,SUCCESS,20240115_103045
```

### Game Statistics Structure
```
generation,popA,popB,scoreA,scoreB,foodBlocks,status
0,128,132,0,0,10,ongoing
100,125,135,250,240,8,ongoing
200,120,140,480,500,6,ongoing
300,0,145,710,950,4,ORANGE_WIN
```

## File Locations

### On Disk (Server/Local)
```
project_root/
├── rl_logs/
│   ├── green_communication_20240115_103045.csv
│   ├── green_communication_20240115_104030.csv
│   ├── orange_communication_20240115_103045.csv
│   └── orange_communication_20240115_104030.csv
├── index.html
├── green_captain_rl_agent.py
├── orange_captain_rl_agent.py
└── ...
```

### Browser Downloads
```
Downloads/
├── rl_communication_2024-01-15T10-30-45.csv
└── game_stats_2024-01-15T10-30-45.csv
```

## Usage Workflow

1. **Start Agents**
   ```bash
   python green_captain_rl_agent.py  # Logs to rl_logs/green_communication_*.csv
   python orange_captain_rl_agent.py # Logs to rl_logs/orange_communication_*.csv
   ```

2. **Play Game**
   - Open `index.html` in browser
   - Enable both RL agents
   - Play normally
   - Every 100 generations, agents make decisions
   - All communication is logged in-memory

3. **Game Ends**
   - Game detects winner (popA or popB becomes 0)
   - Automatically exports two CSV files to Downloads:
     - `rl_communication_[SESSION_ID].csv` - Agent communication summary
     - `game_stats_[SESSION_ID].csv` - Full game statistics

4. **Analyze Logs**
   - Import CSVs into pandas/Excel for analysis
   - Agent logs on disk in `rl_logs/` for reference
   - Cross-reference browser downloads with server logs

## Backward Compatibility

- All changes are **non-breaking**
- Existing game functionality unchanged
- RL_DECIDE_EVERY is just a constant (easy to adjust if needed)
- Logging is optional - game works fine without agents

## Performance Impact

- **Network:** 90% reduction in requests (10 → 100 generation interval)
- **Memory:** ~5KB per hour of gameplay (communication log in browser)
- **Disk:** ~5KB per agent per session (CSV files in `rl_logs/`)
- **CPU:** Negligible overhead for logging

## Testing Checklist

- [x] RL_DECIDE_EVERY changed to 100
- [x] SESSION_ID generates correctly
- [x] Communication log records REQUEST events
- [x] Communication log records RESPONSE events
- [x] Communication log records ERROR events
- [x] Game stats export includes all generations
- [x] CSV files download on game end
- [x] Python agents create `rl_logs/` directory
- [x] Python agents log to CSV files
- [x] Both agent communication logs work
- [x] Feedback logging captures Q-updates

## Example Analysis

```python
import pandas as pd

# Load communication logs
comm_log = pd.read_csv('green_communication_20240115_103045.csv')

# Count message types
print(comm_log['msgType'].value_counts())
# REQUEST: 5
# RESPONSE: 5
# FEEDBACK: 50

# Get successful responses
successful = comm_log[comm_log['status'] == 'SUCCESS']
print(f"Success rate: {len(successful) / len(comm_log) * 100:.1f}%")

# Load game stats
game_stats = pd.read_csv('game_stats_2024-01-15T10-30-45.csv')

# Plot populations
import matplotlib.pyplot as plt
plt.figure(figsize=(12, 6))
plt.plot(game_stats['generation'], game_stats['popA'], label='Green', color='#2dd4bf')
plt.plot(game_stats['generation'], game_stats['popB'], label='Orange', color='#fb923c')
plt.xlabel('Generation')
plt.ylabel('Population')
plt.legend()
plt.grid(True, alpha=0.3)
plt.show()

# Identify when agent made decisions (every 100 gen)
decision_gens = game_stats[game_stats['generation'] % 100 == 0]
print(f"\nAgent decisions at generations: {decision_gens['generation'].tolist()}")
```

## Next Steps

1. Run multiple game sessions to accumulate data
2. Analyze patterns in agent decision-making
3. Compare effectiveness of different strategies
4. Track learning progression over time
5. Optimize RL_DECIDE_EVERY interval based on results
