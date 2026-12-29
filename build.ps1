param(
    [switch]$Debug,
    [switch]$TestLibrary
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path -LiteralPath $vswhere -PathType Leaf)) {
    throw "Visual Studio discovery tool not found: $vswhere"
}

$installation = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if ($LASTEXITCODE -ne 0) {
    throw "vswhere failed with exit code $LASTEXITCODE."
}
if ([string]::IsNullOrWhiteSpace($installation)) {
    throw 'Install Visual Studio Build Tools with the x64 C++ tools and Windows SDK.'
}
$vcvars = Join-Path $installation 'VC\Auxiliary\Build\vcvars64.bat'
if (-not (Test-Path -LiteralPath $vcvars -PathType Leaf)) {
    throw "x64 environment initializer not found: $vcvars"
}

$build = Join-Path $PSScriptRoot 'build'
$null = New-Item -ItemType Directory -Path $build -Force
$source = Join-Path $PSScriptRoot 'CobraDesktop.asm'
$object = Join-Path $build 'CobraDesktop.obj'
$executable = Join-Path $build 'CobraDesktop.exe'
$assemblerFlags = ''
$linkerFlags = ''
if ($Debug) {
    $assemblerFlags = '/Zi'
    $linkerFlags = '/debug /incremental:no /pdb:"{0}"' -f (Join-Path $build 'CobraDesktop.pdb')
}

# The environment initializer and both build tools share one cmd.exe process.
$command = 'call "{0}" >nul && ml64 /nologo /c {4} /Fo"{1}" "{2}" && link /nologo /machine:x64 /subsystem:windows /entry:main /nodefaultlib {5} /out:"{3}" "{1}" kernel32.lib user32.lib gdi32.lib gdiplus.lib shell32.lib' -f $vcvars, $object, $source, $executable, $assemblerFlags, $linkerFlags
if ($TestLibrary) {
    $library = Join-Path $build 'CobraDesktop.RenderingTests.dll'
    $command += ' && link /nologo /machine:x64 /dll /noentry /nodefaultlib /export:composePixels /export:renderModel /export:composeScreenshot /export:savePng /export:beginBattle /export:renderBattle /export:setSceneSize /export:battleState,DATA /export:battleHealth,DATA /export:battleActorX,DATA /export:battleActorY,DATA /out:"{0}" "{1}" kernel32.lib user32.lib gdi32.lib gdiplus.lib shell32.lib' -f $library, $object
}
& $env:ComSpec /d /c $command
if ($LASTEXITCODE -ne 0) {
    throw "Native build failed with exit code $LASTEXITCODE."
}
Write-Host "Built $executable"
