$ErrorActionPreference = 'Stop'
$target = Join-Path $PSScriptRoot 'CodexStatus.exe'
$desktop = [Environment]::GetFolderPath('Desktop')
$shortcut = Join-Path $desktop 'Codex Status.lnk'
if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { throw 'Build CodexStatus.exe first.' }
$shell = New-Object -ComObject WScript.Shell
try {
    $link = $shell.CreateShortcut($shortcut)
    if ((Test-Path -LiteralPath $shortcut) -and $link.TargetPath -ne $target) {
        throw 'An unrelated desktop shortcut already uses this name. No change made.'
    }
    $link.TargetPath = $target
    $link.Arguments = ''
    $link.WorkingDirectory = $PSScriptRoot
    $link.IconLocation = "$target,0"
    $link.Description = 'Codex Status - Codex usage monitor'
    $link.Save()
    $verified = $shell.CreateShortcut($shortcut)
    if ($verified.TargetPath -ne $target) { throw 'Desktop shortcut verification failed.' }
    Write-Output "Desktop: $shortcut"
} finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell) }
& (Join-Path $PSScriptRoot 'Set-Autostart.ps1') -Action Enable
