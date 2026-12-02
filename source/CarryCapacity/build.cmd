@echo off
setlocal
if "%~1"=="" (
    echo Usage from an x64 Visual Studio developer prompt: build.cmd output-dll
    exit /b 2
)
set "output=%~f1"
set "outputDir=%~dp1"
if not exist "%outputDir%" mkdir "%outputDir%"
lib /nologo /def:"%~dp0..\MouseAim\src\ue4ss_lua.def" /out:"%outputDir%capacity_ue4ss.lib" /machine:x64
if errorlevel 1 exit /b 1
cl /nologo /std:c++20 /EHsc /MT /O2 /LD /W4 /WX /I"%~dp0..\MouseAim\include" /Fe:"%output%" /Fo:"%outputDir%capacity.obj" "%~dp0capacity.cpp" /link "%outputDir%capacity_ue4ss.lib"
exit /b %errorlevel%
