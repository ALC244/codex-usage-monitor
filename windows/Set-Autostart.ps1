param(
    [ValidateSet('Enable', 'Disable', 'Status')][string]$Action = 'Status',
    [string]$StartupFolder = [Environment]::GetFolderPath('Startup')
)
$ErrorActionPreference = 'Stop'
$target = Join-Path $PSScriptRoot 'CodexStatus.exe'
$shortcutPath = Join-Path $StartupFolder 'Codex Status.lnk'
if (-not (Test-Path -LiteralPath $StartupFolder -PathType Container)) { throw 'Startup folder not found.' }
$shell = New-Object -ComObject WScript.Shell
try {
    if (Test-Path -LiteralPath $shortcutPath) {
        $existing = $shell.CreateShortcut($shortcutPath)
        if ($existing.TargetPath -ne $target) { throw 'An unrelated shortcut already uses this name. No change made.' }
    }
    switch ($Action) {
        'Enable' {
            if (-not (Test-Path -LiteralPath $target -PathType Leaf)) { throw 'Build CodexStatus.exe first.' }
            $link = $shell.CreateShortcut($shortcutPath)
            $link.TargetPath = $target
            $link.Arguments = '--start-minimized'
            $link.WorkingDirectory = $PSScriptRoot
            $link.IconLocation = "$target,0"
            $link.Description = 'Codex Status - suivi local de consommation'
            $link.Save()
        }
        'Disable' { if (Test-Path -LiteralPath $shortcutPath) { Remove-Item -LiteralPath $shortcutPath } }
    }
    [pscustomobject]@{ Enabled = (Test-Path -LiteralPath $shortcutPath); Shortcut = $shortcutPath; Target = $target }
} finally { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell) }
