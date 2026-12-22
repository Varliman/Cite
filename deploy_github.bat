@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================
echo   Выгрузка сайта с источниками на GitHub (GitHub Pages)
echo ========================================================
echo.

where git >nul 2>&1
if errorlevel 1 goto :no_git

if not exist ".nojekyll" type nul > ".nojekyll"

if exist ".git" goto :has_git
echo [1/5] Инициализация нового Git-репозитория в папке сайта...
git init -b main >nul 2>&1
if errorlevel 1 (
    git init >nul
    git symbolic-ref HEAD refs/heads/main
)
goto :check_user

:has_git
echo [1/5] Найден существующий Git-репозиторий.

:check_user
set "GIT_NAME="
for /f "delims=" %%i in ('git config user.name 2^>nul') do set "GIT_NAME=%%i"
if defined GIT_NAME goto :check_email
set /p "GIT_NAME=Введите ваше имя для Git (например, Ivan Ivanov): "
if not defined GIT_NAME set "GIT_NAME=User"
git config user.name "!GIT_NAME!"

:check_email
set "GIT_EMAIL="
for /f "delims=" %%i in ('git config user.email 2^>nul') do set "GIT_EMAIL=%%i"
if defined GIT_EMAIL goto :check_remote
set /p "GIT_EMAIL=Введите ваш email GitHub: "
if not defined GIT_EMAIL set "GIT_EMAIL=user@example.com"
git config user.email "!GIT_EMAIL!"

:check_remote
set "REMOTE_URL=%~1"
set "EXISTING_URL="
for /f "delims=" %%i in ('git remote get-url origin 2^>nul') do set "EXISTING_URL=%%i"

if not defined REMOTE_URL goto :maybe_ask_remote
if defined EXISTING_URL (
    git remote set-url origin "!REMOTE_URL!"
) else (
    git remote add origin "!REMOTE_URL!"
)
set "EXISTING_URL=!REMOTE_URL!"

:maybe_ask_remote
if defined EXISTING_URL goto :remote_ready
echo.
echo [2/5] Репозиторий GitHub ещё не привязан.
echo Создайте НОВЫЙ ПУСТОЙ репозиторий на https://github.com/new ^(без README^).
echo.
set /p "NEW_URL=Вставьте HTTPS-ссылку (например, https://github.com/username/sources.git): "
if defined NEW_URL (
    set "NEW_URL=!NEW_URL: =!"
    set "NEW_URL=!NEW_URL:"=!"
)
if not defined NEW_URL goto :no_url
git remote add origin "!NEW_URL!"
set "EXISTING_URL=!NEW_URL!"
goto :stage_files

:remote_ready
echo [2/5] Репозиторий origin: !EXISTING_URL!

:stage_files
echo [3/5] Подготовка файлов...
git add -A

git diff --cached --quiet
if errorlevel 1 goto :do_commit
echo [4/5] Новых изменений в файлах нет, проверяем отправку...
goto :do_push

:do_commit
set "COMMIT_MSG="
set /p "COMMIT_MSG=Комментарий к выгрузке (Enter = стандартный): "
if not defined COMMIT_MSG set "COMMIT_MSG=Update sources site (%date% %time:~0,5%)"
echo [4/5] Создание коммита...
git commit -m "!COMMIT_MSG!"
if errorlevel 1 goto :commit_failed

:do_push
git branch -M main >nul 2>&1
echo [5/5] Отправка в GitHub (ветка main)...
git push -u origin main
if errorlevel 1 goto :push_failed

echo.
echo ========================================================
echo   Готово! Сайт выгружен в GitHub.
echo ========================================================
echo.
echo Чтобы сайт открывался по прямой веб-ссылке ^(GitHub Pages^):
echo   1. Откройте репозиторий на GitHub -^> Settings -^> Pages
echo   2. В пункте "Build and deployment" выберите "Deploy from a branch"
echo   3. Выберите ветку "main" и папку "/ (root)", нажмите Save.
echo   4. Через 1-2 минуты сайт откроется по адресу вида:
echo      https://ВАШ_ЛОГИН.github.io/ИМЯ_РЕПОЗИТОРИЯ/
echo.
pause
exit /b 0

:no_git
echo [ОШИБКА] Git не найден в системе!
echo Установите Git для Windows: https://git-scm.com/download/win
pause
exit /b 1

:no_url
echo [ОТМЕНА] Ссылка не введена.
pause
exit /b 1

:commit_failed
echo [ОШИБКА] Не удалось создать коммит.
pause
exit /b 1

:push_failed
echo.
echo [ОШИБКА] Не удалось отправить изменения в GitHub.
echo Возможные причины:
echo   1. Не пройдена авторизация в браузере или нет прав на репозиторий.
echo   2. Репозиторий не пустой (содержит README/LICENSE).
echo      Вручную выполните: git pull --rebase origin main --allow-unrelated-histories
echo   3. Неверная ссылка. Чтобы сменить её, запустите:
echo      %~nx0 https://github.com/ВАШ_ЛОГИН/РЕПОЗИТОРИЙ.git
echo.
pause
exit /b 1
