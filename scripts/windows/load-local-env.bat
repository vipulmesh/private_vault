@echo off
set "PRIVATEVAULT_ROOT=%~dp0..\.."
pushd "%PRIVATEVAULT_ROOT%" >nul
if exist ".env" (
  for /f "usebackq eol=# tokens=1,* delims==" %%A in (".env") do (
    if not "%%A"=="" set "%%A=%%B"
  )
)
popd >nul
