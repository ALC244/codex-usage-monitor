param([string]$OutputPath)
$ErrorActionPreference = 'Stop'
$compiler = Join-Path ([Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()) 'csc.exe'
$engine = [System.Management.Automation.PowerShell].Assembly.Location
$source = Join-Path $PSScriptRoot 'CodexStatus.cs'
$target = Join-Path $PSScriptRoot 'CodexStatus.exe'
if ($OutputPath) { $target = [IO.Path]::GetFullPath($OutputPath) }
$icon = Join-Path $PSScriptRoot 'assets\codex-status.ico'
& (Join-Path $PSScriptRoot 'Build-Icon.ps1') | Out-Null
& $compiler /nologo /target:winexe /platform:x64 /optimize+ "/win32icon:$icon" "/out:$target" "/reference:$engine" /reference:System.Windows.Forms.dll $source
if ($LASTEXITCODE -ne 0) { throw 'Compilation du lanceur impossible.' }
$runtime = Get-Command node.exe -ErrorAction SilentlyContinue
if ($runtime) {
    [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'node-path.local.txt'), $runtime.Source)
}
Write-Output $target
