# Output Folder System Guide

## Overview

CSV logs are now saved to a project `output/` folder instead of being browser-downloaded. This provides:
- ✅ Centralized data location
- ✅ Easy project organization
- ✅ Automatic accumulation of game sessions
- ✅ No browser download dialogs
- ✅ Server-side file management

## File Structure

```
Game of Life Project/
├── index.html
├── green_captain_rl_agent.py
├── orange_captain_rl_agent.py
├── rl_common.py
├── requirements.txt
│
├── output/                          ← NEW - All game logs here
│   ├── rl_communication_2024-01-15T10-30-45.csv    (Game 1)
│   ├── game_stats_2024-01-15T10-30-45.csv
│   ├── rl_communication_2024-01-15T10-31-00.csv    (Game 2)
│   ├── game_stats_2024-01-15T10-31-00.csv
│   ├── rl_communication_2024-01-15T10-31-30.csv    (Game 3)
│   └── game_stats_2024-01-15T10-31-30.csv
│
├── rl_logs/                         ← Agent-side logs (persistent)
│   ├── green_communication_20240115_103045.csv
│   └── orange_communication_20240115_103045.csv
│
└── [other project files...]
```

## How It Works

### Data Flow

```
Game Ends
   ↓
checkWin() called
   ↓
exportCommunicationLog() + exportGameStats()
   ↓
Convert arrays to CSV strings
   ↓
POST to http://127.0.0.1:5001/save_communication_log
POST to http://127.0.0.1:5001/save_game_stats
   ↓
Agent servers receive CSVs
   ↓
Save to output/ folder on disk
   ↓
Return success response
   ↓
Browser console logs confirmation:
"✓ Logs guardados en output/rl_communication_*.csv"
"✓ Estadísticas guardadas en output/game_stats_*.csv"
```

### New Endpoints

Both agents now have file-saving endpoints:

**Green Agent (port 5001):**
- `POST /save_communication_log` - Saves communication log to output/
- `POST /save_game_stats` - Saves game statistics to output/

**Orange Agent (port 5000):**
- `POST /save_communication_log` - Saves communication log to output/
- `POST /save_game_stats` - Saves game statistics to output/

### File Naming

**Communication Logs:**
- Format: `rl_communication_YYYY-MM-DDTHH-MM-SS.csv`
- Example: `rl_communication_2024-01-15T10-30-45.csv`
- ISO 8601 timestamp with hyphens
- One per game session

**Game Statistics:**
- Format: `game_stats_YYYY-MM-DDTHH-MM-SS.csv`
- Example: `game_stats_2024-01-15T10-30-45.csv`
- ISO 8601 timestamp with hyphens
- One per game session

## Usage

### Playing the Game

```bash
# 1. Start agents (as usual)
python green_captain_rl_agent.py      # Terminal 1
python orange_captain_rl_agent.py     # Terminal 2

# 2. Play game
# Open index.html in browser
# Enable agents, play normally

# 3. Game ends automatically
# → Files saved to output/ folder
# → Console shows confirmation messages
# → No browser download dialogs!
```

### Accessing the Logs

Simply open the `output/` folder in your project:

```bash
# On Windows - Explorer
# Right-click project folder > Open in Explorer
# Look for output/ folder

# On Mac/Linux - Terminal
ls output/

# View latest game
cat output/game_stats_*.csv | tail

# Python analysis
import pandas as pd
stats = pd.read_csv('output/game_stats_2024-01-15T10-30-45.csv')
print(stats)
```

### Analyzing Multiple Games

```python
import pandas as pd
import glob

# Load all game stats
all_games = []
for file in sorted(glob.glob('output/game_stats_*.csv')):
    df = pd.read_csv(file)
    df['game_file'] = file
    all_games.append(df)

combined = pd.concat(all_games, ignore_index=True)

# Analyze
print(f"Total games: {len(all_games)}")
print(f"Total generations: {combined['generation'].sum()}")
print(f"Green wins: {(combined['status'] == 'GREEN_WIN').sum()}")
print(f"Orange wins: {(combined['status'] == 'ORANGE_WIN').sum()}")
```

## Advantages

### 1. Centralized Data
- All game data in one folder
- Easy to find and analyze
- Project is self-contained

### 2. No Browser Downloads
- No download dialogs
- No Downloads folder clutter
- Automatic saving
- More professional

### 3. Automatic Accumulation
- Each game creates two new CSVs
- Files persist on disk
- Build dataset over many games
- Track agent learning over time

### 4. Server-Side Management
- Files saved where Python is running
- Agent servers coordinate
- Reliable file operations
- Better error handling

### 5. Easy Backup
- Entire output/ folder is your dataset
- Copy to external drive for safety
- Version control friendly
- Simple to share with others

## Important Notes

### The `output/` Folder is Auto-Created
- Agents create it on first run
- No manual setup needed
- Safe to delete (will be recreated)

### Both Agents Save to Same Folder
- Both use `output/` directory
- Files are named with timestamps (no conflicts)
- Coordination happens via browser SESSION_ID

### Log Accumulation Strategy

**Browser-Collected (`output/`):**
- One communication log per game
- One statistics log per game
- Two files per game session
- Total: 2N files for N games

**Agent-Side (`rl_logs/`):**
- One file per agent per session
- Survives across games
- Total: 2 files (green + orange) per agent session

## Troubleshooting

### Files Not Appearing in output/

**Check 1: Agents Running?**
```bash
# Look for these messages in terminal
🟢 Green Captain RL Agent corriendo en http://127.0.0.1:5001
🟠 Orange Captain RL Agent corriendo en http://127.0.0.1:5000
```

**Check 2: Game Actually Ended?**
- Make sure one team's population reached 0
- Check browser for win overlay

**Check 3: Browser Console**
- Open browser DevTools (F12)
- Check Console tab for error messages
- Look for "✓ Logs guardados" messages

**Check 4: output/ Folder Exists?**
```bash
# Check if folder exists
ls output/        # Mac/Linux
dir output        # Windows
```

**Check 5: File Permissions**
- Ensure Python agents can write to project directory
- Check disk space
- Verify no file locks

### Wrong File Location

Files should be in **project root**, not:
- ❌ Don't look in Downloads/
- ❌ Don't look in Documents/
- ❌ Don't look in /tmp/

Files should be in:
- ✅ `project_folder/output/`

## Migration from Downloads

If you previously had CSV files in Downloads:

```bash
# Move old files to output/ folder
mv ~/Downloads/rl_communication_*.csv output/
mv ~/Downloads/game_stats_*.csv output/

# Verify
ls output/
```

## Best Practices

### 1. Regular Backups
```bash
# Copy output folder regularly
cp -r output/ output_backup_20240115/

# Or compress
tar -czf game_data_backup_20240115.tar.gz output/
```

### 2. Organize by Session
```bash
# Create subdirectories for different experiments
output/
├── baseline_tests/
├── aggressive_strategy/
├── learning_progression/
└── [current games]/
```

### 3. Version Control
```bash
# Add to .gitignore (optional)
echo "output/*.csv" >> .gitignore

# Or commit important games
git add output/game_stats_2024-01-15T10-30-45.csv
git commit -m "Important game: aggressive strategy test"
```

### 4. Data Analysis Workflow
```
Play games → output/ fills with CSVs → Export CSVs → Analyze
                                           ↓
                          pandas/R/Excel analysis
                                           ↓
                            Generate reports/plots
```

## Example Workflow

```bash
# Terminal 1: Start agents
python green_captain_rl_agent.py

# Terminal 2: Start agents
python orange_captain_rl_agent.py

# Browser: Play 5 games
# [Each game ends, CSVs auto-save to output/]

# Terminal 3: Analyze
python analysis.py

# analysis.py contents:
import pandas as pd
import glob

files = sorted(glob.glob('output/game_stats_*.csv'))
print(f"Found {len(files)} games")

for f in files:
    stats = pd.read_csv(f)
    winner = stats.iloc[-1]['status']
    duration = stats.iloc[-1]['generation']
    print(f"{f.split('/')[-1]}: {winner} in {duration} gen")
```

## Performance Impact

### Storage
- ~10 KB per game (2 CSVs)
- 100 games = ~1 MB
- 1000 games = ~10 MB
- Easily manageable

### Network
- Export requests: 2 POST requests per game
- ~20 KB data transfer
- Same as before (no change)

### Disk I/O
- Minimal impact
- Files written once at game end
- No blocking operations

## Summary

✅ **Output folder system:**
- Files save automatically to `output/` folder
- No browser downloads
- Centralized project data
- Easy accumulation
- Ready for analysis

**Next steps:**
1. Play games normally
2. Check `output/` folder for CSVs
3. Analyze with pandas/Excel
4. Repeat!

No configuration needed - it just works! 🎮📊
