@echo off
echo ========================================
echo   MIPS CPU Test Suite - 2023212167
echo ========================================
echo.

cd /d "%~dp0"

if not exist node_modules (
    echo Installing dependencies...
    npm install
    echo.
)

echo Starting application...
npm start
