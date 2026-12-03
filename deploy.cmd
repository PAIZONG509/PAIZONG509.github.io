@echo off
REM ============================================================================
REM  CSI205TC question 2 - deploy the portfolio to GitHub Pages
REM
REM  Double-click this file after the empty repository
REM      https://github.com/PAIZONG509/PAIZONG509.github.io
REM  has been created on GitHub. It pushes the local commit and then opens the
REM  Pages settings page so the last step is one switch.
REM
REM  Authentication is handled by Git Credential Manager: a browser window opens
REM  and you sign in to GitHub. No password and no token are stored anywhere.
REM ============================================================================
setlocal
cd /d "%~dp0"

echo.
echo === CSI205TC portfolio deployment ===
echo.
git --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: git was not found on PATH.
    pause
    exit /b 1
)

echo Remote: 
git remote get-url origin
echo.
echo Branch: 
git branch --show-current
echo.
echo Pushing to GitHub (a browser window will open for sign-in)...
echo.

git push -u origin main

if errorlevel 1 (
    echo.
    echo ---------------------------------------------------------------------
    echo Push FAILED.
    echo.
    echo Most common cause: the repository does not exist yet, or its name is
    echo not exactly  PAIZONG509.github.io
    echo.
    echo Opening the "new repository" page with the name pre-filled...
    start "" "https://github.com/new?name=PAIZONG509.github.io&description=CSI205TC%20portfolio"
    echo Create it with: Public, and NO README / .gitignore / license.
    echo Then double-click this file again.
    echo ---------------------------------------------------------------------
    pause
    exit /b 1
)

echo.
echo ---------------------------------------------------------------------
echo Push OK.
echo Opening Settings -^> Pages ...
start "" "https://github.com/PAIZONG509/PAIZONG509.github.io/settings/pages"
echo.
echo In that page:
echo   1. Source              : Deploy from a branch
echo   2. Branch              : main      Folder: / (root)
echo   3. Click Save, wait 1-2 minutes
echo   4. Open  https://paizong509.github.io
echo   5. Come back and tick "Enforce HTTPS"
echo ---------------------------------------------------------------------
pause
endlocal
