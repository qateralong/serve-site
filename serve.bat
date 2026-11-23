@echo off
rem serve-site — локальный веб-сервер для папки, в которой лежит этот файл.
rem Windows: двойной клик по serve.bat или запуск из cmd/PowerShell.
rem Сервер работает в этом же окне, остановка — Ctrl+C.

setlocal enabledelayedexpansion
chcp 65001 >nul 2>&1
cd /d "%~dp0"

set "DEFAULT_PORT=8000"
set "PORT="
set /p "PORT=Порт для сайта [%DEFAULT_PORT%]: "
if not defined PORT set "PORT=%DEFAULT_PORT%"

echo %PORT%| findstr /r "^[0-9][0-9]*$" >nul
if errorlevel 1 goto badport

set "PY="
py -3 -c "import sys" >nul 2>&1
if not errorlevel 1 set "PY=py -3"
if not defined PY (
  python -c "import sys" >nul 2>&1
  if not errorlevel 1 set "PY=python"
)
if not defined PY (
  python3 -c "import sys" >nul 2>&1
  if not errorlevel 1 set "PY=python3"
)
if not defined PY goto nopython

if not exist "index.html" echo Внимание: в папке нет index.html — корневой страницы не будет.

echo.
echo Сайт:      http://localhost:%PORT%/
echo Папка:     %CD%
echo Остановка: Ctrl+C
echo.

%PY% -m http.server %PORT% --bind 127.0.0.1
exit /b 0

:badport
echo Ошибка: порт должен быть числом от 1 до 65535.
pause
exit /b 1

:nopython
echo Ошибка: не найден Python 3.
echo Установи Python с https://python.org (при установке отметь "Add Python to PATH")
echo и запусти скрипт снова. Либо используй serve.sh в Git Bash.
pause
exit /b 1
