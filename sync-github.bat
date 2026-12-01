@echo off
setlocal
cd /d "%~dp0"

rem --- Make sure Git is available (portable MinGit fallback) ---
where git >nul 2>nul
if errorlevel 1 if exist "%LOCALAPPDATA%\MinGit\cmd\git.exe" set "PATH=%LOCALAPPDATA%\MinGit\cmd;%PATH%"
where git >nul 2>nul
if errorlevel 1 if exist "%USERPROFILE%\MinGit\cmd\git.exe" set "PATH=%USERPROFILE%\MinGit\cmd;%PATH%"
where git >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Git was not found. Install Git or put MinGit\cmd on PATH.
    goto end
)

git rev-parse --git-dir >nul 2>nul
if errorlevel 1 (
    echo [ERROR] "%CD%" is not a Git repository.
    goto end
)

echo [INFO] Repository: %CD%
git remote get-url origin >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Remote "origin" is not configured.
    goto end
)

rem --- Stage only the four public legal pages ---
git add index.html privacy-policy.html account-deletion.html moderation-policy.html
if errorlevel 1 (
    echo [ERROR] git add failed.
    goto end
)

git diff --cached --quiet
if errorlevel 1 (
    git commit -m "Sync Sathi legal docs"
    if errorlevel 1 (
        echo [ERROR] git commit failed.
        goto end
    )
    echo [OK] Changes committed.
) else (
    echo [INFO] No new changes to commit - legal pages are already up to date.
)

echo [INFO] Pushing to origin main ...
echo        (If a GitHub sign-in window opens, sign in and allow access once.)
git push origin main
if errorlevel 1 (
    echo.
    echo [WARN] Push failed. If Git asked for credentials, use your GitHub
    echo        username and a Personal Access Token with repository
    echo        "Contents: Read and write" permission as the password.
    goto end
)
echo [OK] Pushed to origin main successfully.

:end
if /i not "%~1"=="/nopause" pause
endlocal
