# Logging System Architecture

## Data Flow Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                       BROWSER (index.html)                          │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  Game Loop (every frame)                                           │
│    └─→ Every 100 generations: callGreenRLAPI() / callRLAPI()      │
│         ├─→ logCommunication('REQUEST', ...)                      │
│         ├─→ Send POST /rl_move                                     │
│         ├─→ logCommunication('RESPONSE', ...)  [on success]       │
│         └─→ logCommunication('ERROR', ...)     [on failure]       │
│                                                                    │
│  Feedback Loop (every generation, if move pending)                │
│    └─→ Send POST /rl_feedback                                     │
│                                                                    │
│  In-Memory Communication Log                                      │
│    └─→ communicationLog[] array                                   │
│         └─→ At game end: exportCommunicationLog()                │
│             ├─→ Convert to CSV                                   │
│             └─→ POST to /save_communication_log                  │
│                 └─→ Save to output/rl_communication_*.csv        │
│                                                                   │
│  Game Statistics                                                  │
│    └─→ history[] array (populated each gen)                      │
│         └─→ At game end: exportGameStats()                       │
│             ├─→ Convert to CSV                                  │
│             └─→ POST to /save_game_stats                        │
│                 └─→ Save to output/game_stats_*.csv             │
│                                                                   │
└─────────────────────────────────────────────────────────────────────┘
                              ↑              ↑
                              │              │
                HTTP POST     │              │  HTTP POST
                /rl_move      │              │  /rl_feedback
                /rl_feedback  │              │
                              │              │
┌─────────────────────────────┴──────────────┴──────────────────────┐
│                    GREEN AGENT SERVER (port 5001)                 │
├───────────────────────────────────────────────────────────────────┤
│                                                                   │
│  /rl_move endpoint                                              │
│    ├─→ Receive boardState                                       │
│    ├─→ log_communication('REQUEST', ...)                        │
│    ├─→ analyze_board() + choose_strategy_auto()               │
│    ├─→ choose_action() + Q-learning                            │
│    ├─→ log_communication('RESPONSE', ...)                      │
│    └─→ Return recommended move + strategy                      │
│                                                                 │
│  /rl_feedback endpoint                                         │
│    ├─→ Receive old_state, action_idx, new_state               │
│    ├─→ Compute reward based on score delta                    │
│    ├─→ Update Q_TABLE[old_state][action_idx]                 │
│    ├─→ log_communication('FEEDBACK', 'Reward: ...', ...)      │
│    └─→ Return reward (for logging)                            │
│                                                                 │
│  Communication Log File                                         │
│    └─→ rl_logs/green_communication_YYYYMMDD_HHMMSS.csv        │
│         └─→ Rows appended by log_communication()              │
│             (REQUEST, RESPONSE, FEEDBACK, ERROR entries)       │
│                                                                 │
│  Q-Table (In-Memory Learning)                                  │
│    └─→ Q_TABLE[state][action] = learned Q-values             │
│         (Lost on server restart)                               │
│                                                                 │
└───────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│                    ORANGE AGENT SERVER (port 5000)                 │
├───────────────────────────────────────────────────────────────────┤
│  [Same architecture as GREEN AGENT]                               │
│  - /rl_move with human-selected strategy                         │
│  - /rl_feedback for Q-learning updates                           │
│  - rl_logs/orange_communication_YYYYMMDD_HHMMSS.csv              │
│                                                                   │
└───────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│                      LOCAL FILE SYSTEM                             │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  output/ (Browser-collected logs - MAIN FOLDER)                  │
│  ├── rl_communication_2024-01-15T10-30-45.csv  ← Per game        │
│  ├── game_stats_2024-01-15T10-30-45.csv        ← Per game        │
│  ├── rl_communication_2024-01-15T10-31-00.csv  ← Next game       │
│  └── game_stats_2024-01-15T10-31-00.csv        ← Next game       │
│      └─ Automatically saved by agents                            │
│         Accumulates over time                                    │
│         Easy to analyze (in project folder)                      │
│                                                                   │
│  rl_logs/ (Agent-side logs - HISTORICAL)                         │
│  ├── green_communication_20240115_103045.csv                     │
│  ├── green_communication_20240115_104030.csv                     │
│  ├── orange_communication_20240115_103045.csv                    │
│  └── orange_communication_20240115_104030.csv                    │
│      └─ One file per agent per session                           │
│         Persists after server restart                            │
│         For debugging and cross-referencing                      │
│                                                                   │
└─────────────────────────────────────────────────────────────────────┘
```

## Timeline: Single Game Session

```
T+0s   User opens index.html
       ├─ SESSION_ID generated (e.g., "2024-01-15T10-30-45")
       ├─ communicationLog = [] (empty)
       └─ history = [] (empty)

T+5s   User clicks Play, agents enabled
       └─ Agents start receiving board states

T+5-10s Generations 0-99 proceed
       └─ NO agent communication (intervals of 100)

T+10-11s Generation 100 reached
       ├─ callGreenRLAPI() triggered
       ├─ logCommunication('GREEN', 100, 'REQUEST', ..., 'SENT')
       ├─ POST to http://127.0.0.1:5001/rl_move
       │  └─ green_captain_rl_agent.py receives
       │     ├─ log_communication(100, 'REQUEST', ..., 'RECEIVED')
       │     ├─ Compute move
       │     ├─ log_communication(100, 'RESPONSE', ..., 'SUCCESS')
       │     └─ Return response
       ├─ logCommunication('GREEN', 100, 'RESPONSE', ..., 'SUCCESS')
       └─ [Same for ORANGE agent on port 5000]

T+11-101s Generations 101-200 proceed
       ├─ Each generation: sendGreenRLFeedback() + sendRLFeedback()
       │  ├─ POST to /rl_feedback
       │  └─ Agents log FEEDBACK entries
       └─ NO NEW moves (only feedback updates)

T+101-102s Generation 200 reached
       └─ callGreenRLAPI() + callRLAPI() trigger AGAIN
          └─ New REQUEST/RESPONSE logs

T+200+ Repeat cycle every 100 generations...

T+500s Game ends (someone's population reaches 0)
       ├─ checkWin() called
       ├─ displayWinOverlay()
       ├─ drawDashboard() (show final chart)
       ├─ setTimeout(..., 500ms):
       │  ├─ exportCommunicationLog()
       │  │  ├─ Convert communicationLog[] → CSV string
       │  │  ├─ POST to http://127.0.0.1:5001/save_communication_log
       │  │  └─ Agent saves to output/rl_communication_*.csv
       │  └─ exportGameStats()
       │     ├─ Convert history[] + final state → CSV string
       │     ├─ POST to http://127.0.0.1:5001/save_game_stats
       │     └─ Agent saves to output/game_stats_*.csv
       │
       ├─ Agent servers (still running):
       │  ├─ rl_logs/green_communication_*.csv (has entries from this session)
       │  └─ rl_logs/orange_communication_*.csv (has entries from this session)
       │     └─ Ready for analysis/download
       │
       └─ User gets 2 CSV files in Downloads for immediate analysis
```

## Message Types & Status Codes

### Message Types (msgType)
| Type | Origin | Trigger | Contains |
|------|--------|---------|----------|
| REQUEST | Browser → Agent | Every 100 gen | Board state info |
| RESPONSE | Agent → Browser | After move calculation | Strategy + move direction |
| FEEDBACK | Browser → Agent | Every gen (if pending) | Q-learning data |
| FEEDBACK | Agent | After update | Reward value + Q-update |
| ERROR | Browser | Failed request | Error message |
| FEEDBACK_ERROR | Agent | Exception | Exception details |

### Status Codes (status)
| Status | Meaning | Location |
|--------|---------|----------|
| SENT | Request left browser | Browser logs |
| RECEIVED | Request arrived at agent | Agent logs |
| SUCCESS | Operation completed | Both |
| FAILED | Request failed or error occurred | Both |

## Data Structure Details

### Communication Log Entry (In-Memory)
```javascript
{
  timestamp: "2024-01-15T10:30:45.123456",
  agent: "GREEN" | "ORANGE",
  generation: 100,
  msgType: "REQUEST" | "RESPONSE" | "FEEDBACK" | "ERROR",
  message: "Strategy: aggressive Move: UP",
  status: "SENT" | "RECEIVED" | "SUCCESS" | "FAILED",
  sessionId: "2024-01-15T10-30-45"
}
```

### Game Statistics Entry (In-Memory)
```javascript
{
  gen: 100,
  popA: 125,
  popB: 135,
  scoreA: 250,
  scoreB: 240,
  foodBlocks: 8,
  status: "ongoing" | "GREEN_WIN" | "ORANGE_WIN" | "TIE"
}
```

### CSV Format (Disk)
```
timestamp,generation,msgType,message,status,sessionId
2024-01-15T10:30:45.123456,100,RESPONSE,Strategy: aggressive Move: UP,SUCCESS,20240115_103045
```

## Key Design Decisions

1. **In-Memory → File Export**
   - Reasons: Minimal performance impact, user controls download timing
   - Trade-off: Logs lost if page crashes

2. **Session IDs**
   - Browser: ISO format (for humans) → `2024-01-15T10-30-45`
   - Agent: Timestamp format (for sorting) → `20240115_103045`
   - Reason: Different formats for different contexts

3. **100 Generation Interval**
   - Reasons: 90% traffic reduction, more meaningful game evolution
   - Trade-off: 10x fewer decisions (acceptable for learning)

4. **Automatic Download**
   - Reasons: Easy for users, no backend required
   - Trade-off: Requires manual handling of multiple files

5. **Persistent Agent Logs**
   - Reasons: Historical tracking, cross-session analysis
   - Trade-off: Disk space accumulation (mitigated by small file size)

## Performance Characteristics

```
Communication per game (~500 generations):
  - Agent decisions: 5 (every 100 gen)
  - Feedbacks: 500 (every gen after decision)
  - Export requests: 2 (game stats + communication log)
  - Total: ~507 HTTP requests (5 moves + 500 feedback + 2 exports)

Memory usage:
  - communicationLog array: ~20-30 entries per game → ~5 KB
  - history array: 500 generations → ~5 KB
  - Total in-memory: ~10 KB per game (cleared between games)

Disk usage:
  - Per game (output/): ~10 KB (2 CSVs)
  - Per agent session (rl_logs/): ~5-10 KB
  - Accumulation rate: ~15-20 KB per game session
  - Storage: Unlimited (CSVs are tiny)
  - Growth: ~1 MB per 50 games

Network bandwidth:
  - Move requests: ~5 KB × 5 = 25 KB
  - Feedback requests: ~3 KB × 500 = 1.5 MB
  - Export requests: ~10 KB × 2 = 20 KB
  - Total: ~1.5 MB per game (dominated by feedback)
```

## Future Enhancements

1. **Real-time Dashboard**
   - Stream logs to web interface
   - Live view of agent learning

2. **Database Backend**
   - Persist to PostgreSQL/MongoDB
   - Query historical data
   - Track Q-table evolution

3. **Visualization Tools**
   - Auto-generate plots from CSVs
   - Heatmaps of Q-values
   - Strategy effectiveness graphs

4. **ML Integration**
   - Automatic CSV ingestion into Jupyter
   - Clustering similar game sessions
   - Predictive analysis of outcomes

## Debugging

**To trace a single request:**
1. Note generation number
2. Search agent log for that generation
3. Search browser downloaded CSV for that generation
4. Cross-reference timestamps

**To compare strategies:**
1. Export multiple game CSVs
2. Group by strategy column
3. Compare mean scores/populations

**To check agent learning:**
1. Monitor Q-values in FEEDBACK logs
2. Plot Q-update values over time
3. Look for convergence patterns
