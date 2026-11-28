@echo off
echo Installing Everest 8000 for Robin's server...
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072; irm https://raw.githubusercontent.com/robinczr/everest-8000-friend-pack/main/install-windows.ps1 | iex"
pause
