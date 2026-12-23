@echo off
cd /d "%~dp0"
where git >nul 2>nul
if errorlevel 1 goto nogit
git pull --ff-only
if errorlevel 1 goto fail
echo.
echo DAIYN: papkada en zhana nusqa tur.
goto end
:nogit
echo Git ornatylmagan. Osy zherden ornat: https://git-scm.com/download/win
goto end
:fail
echo.
echo ZHANARTYLMADY. Internetti tekser. Eshtene oshirme:
echo zhogarydagy zhazudy chatqa zhiberip, komek sura.
:end
pause
exit /b
