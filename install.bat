@echo off
setlocal EnableExtensions

title Copilot Instructions Junction Manager

if not defined USERPROFILE (
    echo ERROR: USERPROFILE is not set. Cannot determine the Windows user profile.
    exit /b 1
)

set "LINK=%USERPROFILE%\.copilot\instructions"
set "TARGET=%~dp0"
if "%TARGET:~-1%"=="\" set "TARGET=%TARGET:~0,-1%"

:MENU
cls
echo ==========================================
echo   Copilot Instructions Junction Manager
echo ==========================================
echo Profile: "%USERPROFILE%"
echo Link:     %LINK%
echo Target:   %TARGET%
echo.
echo [1] Add junction
echo [2] Remove junction
echo [3] Cancel
echo.
choice /C 123 /N /M "Choose an option [1-3]: "

if errorlevel 3 goto CANCEL
if errorlevel 2 goto REMOVE
if errorlevel 1 goto ADD

:ADD
echo.
if not exist "%USERPROFILE%\" (
    echo ERROR: User profile folder does not exist:
    echo "%USERPROFILE%"
    goto END
)

if not exist "%TARGET%\" (
    echo ERROR: Target folder does not exist:
    echo "%TARGET%"
    goto END
)

if not exist "%LINK%\" goto ADD_CREATE

echo The link path already exists:
echo "%LINK%"
echo.
set "LINK_IS_REPARSE="
fsutil reparsepoint query "%LINK%" >nul 2>&1
if errorlevel 1 goto ADD_EXISTING_FOLDER

set "LINK_IS_REPARSE=1"
echo It is a junction or symbolic link. Only the link itself will be removed.
echo The files in the folder it points to will NOT be deleted.
goto ADD_CONFIRM

:ADD_EXISTING_FOLDER
echo WARNING: This is a real folder, not a junction.
echo Removing it will PERMANENTLY delete the folder and everything inside it.
echo Deleted files are NOT sent to the Recycle Bin and cannot be recovered.

:ADD_CONFIRM
echo.
choice /C YN /N /M "Remove it and replace it with the junction? [Y/N]: "
if errorlevel 2 goto CANCEL

set "REMOVE_FAILED="
if defined LINK_IS_REPARSE goto ADD_REMOVE_LINK
rmdir /s /q "%LINK%" || set "REMOVE_FAILED=1"
goto ADD_VERIFY_REMOVED

:ADD_REMOVE_LINK
rmdir "%LINK%" || set "REMOVE_FAILED=1"

:ADD_VERIFY_REMOVED
if defined REMOVE_FAILED goto ADD_REMOVE_FAILED
if exist "%LINK%" goto ADD_REMOVE_FAILED
echo Existing path removed.
echo.
goto ADD_CREATE

:ADD_REMOVE_FAILED
echo.
echo ERROR: The existing path could not be fully removed:
echo "%LINK%"
echo The junction was not created.
goto END

:ADD_CREATE
mklink /J "%LINK%" "%TARGET%"
if errorlevel 1 (
    echo.
    echo ERROR: The junction could not be created.
) else (
    echo.
    echo Junction created successfully.
)
goto END

:REMOVE
echo.
if not exist "%LINK%\" (
    echo Nothing to remove. The path does not exist:
    echo "%LINK%"
    goto END
)

fsutil reparsepoint query "%LINK%" >nul 2>&1
if errorlevel 1 (
    echo ERROR: This path exists but is not a junction or symbolic link:
    echo "%LINK%"
    echo It was not removed, to protect real files.
    goto END
)

echo This will remove only the link at:
echo "%LINK%"
echo.
echo The target files will remain at:
echo "%TARGET%"
echo.
choice /C YN /N /M "Continue? [Y/N]: "
if errorlevel 2 goto CANCEL

rmdir "%LINK%"
if errorlevel 1 (
    echo.
    echo ERROR: The junction could not be removed.
) else (
    echo.
    echo Junction removed successfully. Target files were not deleted.
)
goto END

:CANCEL
echo.
echo No changes were made.

:END
echo.
pause
endlocal
