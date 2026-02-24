@echo off
echo Starting Car Contract Analyzer...
echo.

echo 1. Starting FastAPI Backend...
start cmd /k "cd /d "C:\Users\Hima Bindu\OneDrive\Desktop\infosysy\backend" && python -m uvicorn main:app --reload"

echo 2. Waiting 5 seconds for backend to start...
timeout /t 5 /nobreak > nul

echo 3. Starting Flutter Frontend...
set PATH=%PATH%;C:\Users\Hima Bindu\Downloads\flutter_windows_3.19.6-stable\flutter\bin
start cmd /k "cd /d "C:\Users\Hima Bindu\OneDrive\Desktop\infosysy\frontend" && flutter run -d chrome"

echo.
echo ✓ Both apps started!
echo - Backend: http://127.0.0.1:8000
echo - Frontend: Running in Chrome
echo.
echo Press any key to exit...
pause > nul