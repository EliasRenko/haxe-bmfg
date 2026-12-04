@echo off
setlocal

set "OUTPUT=bin\front\bin\Debug"

dotnet build "bin\front\csharp-bmfg.csproj" --configuration Debug --output "%OUTPUT%"
if errorlevel 1 exit /b 1

copy /Y "bin\dll\BMFG_Export-debug.dll" "%OUTPUT%\BMFG_Export-debug.dll" >nul
if errorlevel 1 exit /b 1
copy /Y "..\haxe-native\lib\SDL3.dll" "%OUTPUT%\SDL3.dll" >nul
if errorlevel 1 exit /b 1
copy /Y "..\haxe-native\lib\SDL3_mixer.dll" "%OUTPUT%\SDL3_mixer.dll" >nul
if errorlevel 1 exit /b 1
xcopy "res" "%OUTPUT%\res" /E /I /Y /Q
if errorlevel 1 exit /b 1
