@echo off
rem Deploy both web builds to GitHub Pages: rebuild v1.2 at the site root,
rem the legacy Night Station build under /legacy/.
cd /d "%~dp0"
python tools\deploy_pages.py %*
if errorlevel 1 exit /b %ERRORLEVEL%
echo.
echo ========================================================
echo Deployed: https://yorkwahaha.github.io/kana-run2/
echo Legacy:   https://yorkwahaha.github.io/kana-run2/legacy/
echo ========================================================
