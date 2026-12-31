@echo off
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -match '-File .*song-time\.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId }"
echo Stopped.
pause
