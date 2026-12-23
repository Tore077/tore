@echo off
chcp 65001 >nul
cd /d "%~dp0"
where git >nul 2>nul
if errorlevel 1 goto nogit
git pull --ff-only && goto ok
goto fail
:ok
echo.
echo Дайын: папкада ең жаңа нұсқа тұр.
goto end
:nogit
echo Бұл компьютерде Git жоқ. Мына жерден орнат: https://git-scm.com/download/win
goto end
:fail
echo.
echo Жаңартылмады. Интернетті тексер. Папкада сақталмаған өзгеріс болса, ештеңе өшірме:
echo жоғарыдағы жазуды чатқа жіберіп, көмек сұра.
:end
pause
exit /b
