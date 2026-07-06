@echo off
title Game of Life - Launcher

echo Starting Orange Captain RL Agent (port 5000)...
start "Orange Captain RL" cmd /k ".venv\Scripts\python.exe orange_captain_rl_agent.py"

echo Starting Green Captain RL Agent (port 5001)...
start "Green Captain RL" cmd /k ".venv\Scripts\python.exe green_captain_rl_agent.py"

echo Waiting for agents to start...
timeout /t 2 /nobreak >nul

echo Opening game...
start "" index.html
