param([switch]$SmokeTest, [switch]$StartMinimized, [Threading.EventWaitHandle]$ShowSignal, [switch]$Demo)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing

function Find-Node {
    $command = Get-Command node.exe -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    $savedRuntime = Join-Path $PSScriptRoot 'node-path.local.txt'
    if (Test-Path -LiteralPath $savedRuntime) {
        $candidate = [IO.File]::ReadAllText($savedRuntime).Trim()
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) { return $candidate }
    }
    # Codex bundles a Node runtime; Explorer need not have it in PATH.
    $packages = @()
    try { $packages = @(Get-AppxPackage -Name '*CodexPrimaryRuntime*' -ErrorAction Stop | Sort-Object Version -Descending) } catch { }
    foreach ($package in $packages) {
        $candidate = Join-Path $package.InstallLocation 'dependencies\node\bin\node.exe'
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }
    throw 'Node.js est introuvable. Installez Node.js (version 18 ou plus), puis relancez Codex Status.'
}

function New-Text([string]$text, [int]$size = 13, [string]$color = '#A0A0A0') {
    $label = New-Object Windows.Controls.TextBlock
    $label.Text = $text
    $label.FontSize = $size
    $label.Foreground = [Windows.Media.BrushConverter]::new().ConvertFromString($color)
    $label.TextWrapping = 'Wrap'
    return $label
}

function Format-Window($minutes) {
    if ($null -eq $minutes) { return 'Fenêtre de consommation' }
    if ($minutes % 1440 -eq 0) { return "Fenêtre de $($minutes / 1440) jours" }
    if ($minutes % 60 -eq 0) { return "Fenêtre de $($minutes / 60) heures" }
    return "Fenêtre de $minutes minutes"
}

function Format-Delay([double]$seconds) {
    if ($seconds -lt 60) { return "moins d'une minute" }
    $span = [TimeSpan]::FromSeconds($seconds)
    if ($span.TotalDays -ge 1) { return "$([int][Math]::Floor($span.TotalDays)) j $($span.Hours) h" }
    if ($span.TotalHours -ge 1) { return "$([int][Math]::Floor($span.TotalHours)) h $($span.Minutes) min" }
    return "$([int][Math]::Floor($span.TotalMinutes)) min"
}

function Add-QuotaCard($limit, $quota) {
    if ($null -eq $quota) { return }
    $card = New-Object Windows.Controls.Border
    $card.Background = [Windows.Media.BrushConverter]::new().ConvertFromString('#202020')
    $card.BorderBrush = [Windows.Media.BrushConverter]::new().ConvertFromString('#383838')
    $card.BorderThickness = '1'
    $card.CornerRadius = '10'
    $card.Padding = '18,14,18,14'
    $card.Margin = '0,0,4,12'
    $stack = New-Object Windows.Controls.StackPanel
    $heading = Format-Window $quota.windowMinutes
    if ($limit.id -ne 'codex') { $heading = "$($limit.name) · $heading" }
    [void]$stack.Children.Add((New-Text $heading 13 '#C8C8C8'))

    $tone = '#F2F2F2'
    if ($quota.expired -or $quota.stale) { $tone = '#999999' }
    $value = '—'
    if (-not $quota.expired) { $value = "$($quota.usedPercent.ToString('0.#')) %" }
    $number = New-Text $value 38 $tone
    $number.FontWeight = 'SemiBold'
    $number.Margin = '0,2,0,0'
    [void]$stack.Children.Add($number)
    $detail = "utilisés · $($quota.lastRemainingPercent) % restants au dernier relevé"
    if ($quota.expired) { $detail = "En attente d’un relevé après remise à zéro (dernière conso : $($quota.usedPercent) %)." }
    elseif ($quota.stale) { $detail += ' · relevé ancien' }
    [void]$stack.Children.Add((New-Text $detail 11 '#A0A0A0'))

    $bar = New-Object Windows.Controls.ProgressBar
    $bar.Height = 5
    $bar.Margin = '0,12,0,12'
    $bar.BorderThickness = '0'
    $bar.Background = [Windows.Media.BrushConverter]::new().ConvertFromString('#424242')
    $bar.Foreground = [Windows.Media.BrushConverter]::new().ConvertFromString($tone)
    $bar.Value = 0
    if (-not $quota.expired) { $bar.Value = $quota.usedPercent }
    [void]$stack.Children.Add($bar)
    $resetText = 'Date de remise à zéro non fournie.'
    if ($null -ne $quota.resetsAt) {
        $reset = [DateTimeOffset]::FromUnixTimeSeconds([long]$quota.resetsAt).LocalDateTime
        $resetText = "Remise à zéro : $($reset.ToString('dd/MM à HH:mm'))"
        if (-not $quota.expired) { $resetText += " · dans $(Format-Delay ($reset - (Get-Date)).TotalSeconds)" }
        else { $resetText += ' · échéance passée' }
    }
    [void]$stack.Children.Add((New-Text $resetText 11 '#A0A0A0'))
    $observed = [DateTimeOffset]::Parse($limit.observedAt).LocalDateTime
    [void]$stack.Children.Add((New-Text "Relevé du $($observed.ToString('dd/MM à HH:mm:ss'))" 10 '#888888'))
    $card.Child = $stack
    [void]$script:cards.Children.Add($card)
}

function Render-Snapshot($snapshot) {
    $script:cards.Children.Clear()
    $plans = @($snapshot.limits | ForEach-Object { $_.plan } | Where-Object { $_ } | Select-Object -Unique)
    $script:plan.Text = if ($plans.Count) { ($plans -join ' / ').ToUpperInvariant() } else { 'LOCAL' }
    if ($snapshot.status -ne 'ready') {
        $text = 'Aucun relevé de quota disponible. Utilisez Codex avec votre compte ChatGPT, puis laissez cette fenêtre ouverte.'
        if ($snapshot.status -eq 'error') { $text = 'Lecture impossible. Fermez puis relancez Codex Status.' }
        [void]$script:cards.Children.Add((New-Text $text 14))
    }
    foreach ($limit in $snapshot.limits) {
        Add-QuotaCard $limit $limit.primary
        Add-QuotaCard $limit $limit.secondary
    }
    $script:updated.Text = "Lu à $((Get-Date).ToString('HH:mm:ss')) · $($snapshot.filesScanned) journaux locaux"
    if ($Demo) { $script:updated.Text = 'Démonstration · données fictives · aucune session lue' }
    if ($snapshot.unreadableFiles -gt 0) { $script:updated.Text += " · $($snapshot.unreadableFiles) illisible(s)" }
    $main = @($snapshot.limits | Where-Object { $_.id -eq 'codex' } | Select-Object -First 1)
    $tooltip = 'Codex Status'
    if ($main.Count) {
        foreach ($q in @($main[0].primary, $main[0].secondary)) {
            if ($null -ne $q) {
                $used = if ($q.expired) { '?' } else { "$($q.usedPercent)%" }
                $tooltip += " | $($q.windowMinutes) min : $used utilises"
            }
        }
    }
    $script:tray.Text = $tooltip.Substring(0, [Math]::Min(63, $tooltip.Length))
}

function New-DemoSnapshot {
    $now = [DateTimeOffset]::Now
    return [pscustomobject]@{
        status = 'ready'; filesScanned = 0; unreadableFiles = 0
        limits = @([pscustomobject]@{
            id = 'codex'; name = 'codex'; plan = 'Démo'; observedAt = $now.ToString('o')
            primary = [pscustomobject]@{
                windowMinutes = 300; usedPercent = 37; lastRemainingPercent = 63
                remainingPercent = 63; resetsAt = $now.AddHours(3).AddMinutes(24).ToUnixTimeSeconds()
                expired = $false; stale = $false
            }
            secondary = [pscustomobject]@{
                windowMinutes = 10080; usedPercent = 64; lastRemainingPercent = 36
                remainingPercent = 36; resetsAt = $now.AddDays(4).AddHours(12).ToUnixTimeSeconds()
                expired = $false; stale = $false
            }
        })
    }
}

$process = $null
$tray = $null
$timer = $null
$application = $null
$appIcon = $null
$script:isQuitting = $false
try {
    if (-not $Demo) { $node = Find-Node }
    $project = Split-Path -Parent $PSScriptRoot
    $readerPath = Join-Path $project 'bin\codex-quota.js'
    $xaml = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Status.xaml'))
    $xml = [Xml.XmlReader]::Create([IO.StringReader]::new($xaml))
    $window = [Windows.Markup.XamlReader]::Load($xml)
    $xml.Dispose()
    if ($Demo) { $window.Title = 'Codex Status — Démonstration' }
    $iconPath = Join-Path $PSScriptRoot 'assets\codex-status.ico'
    $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]::new($iconPath))
    $application = [Windows.Application]::new()
    $application.ShutdownMode = 'OnExplicitShutdown'
    $cards = $window.FindName('Cards')
    $plan = $window.FindName('Plan')
    $updated = $window.FindName('Updated')

    $tray = New-Object System.Windows.Forms.NotifyIcon
    $appIcon = [Drawing.Icon]::new($iconPath, [Drawing.Size]::new(32, 32))
    $tray.Icon = $appIcon
    $tray.Text = 'Codex Status'
    $tray.Visible = -not $SmokeTest
    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    $openItem = $menu.Items.Add('Ouvrir Codex Status')
    $quitItem = $menu.Items.Add('Quitter')
    $tray.ContextMenuStrip = $menu
    $show = { $window.Show(); $window.WindowState = 'Normal'; [void]$window.Activate() }
    $tray.add_MouseClick({ param($sender, $eventArgs) if ($eventArgs.Button -eq 'Left') { & $show } })
    $openItem.add_Click($show)
    $quitItem.add_Click({ $script:isQuitting = $true; $window.Close() })
    $window.add_Closing({
        param($sender, $eventArgs)
        if (-not $script:isQuitting -and -not $SmokeTest -and -not $Demo) { $eventArgs.Cancel = $true; $window.Hide() }
    })
    $window.add_Closed({ $application.Shutdown() })
    if ($StartMinimized -and -not $SmokeTest) { $window.add_Loaded({ $window.Hide() }) }
    $window.add_StateChanged({ if ($window.WindowState -eq 'Minimized') { $window.Hide() } })
    $pin = $window.FindName('Pin')
    $pin.add_Checked({ $window.Topmost = $true })
    $pin.add_Unchecked({ $window.Topmost = $false })

    if (-not $Demo) {
    $process = New-Object Diagnostics.Process
    $process.StartInfo.FileName = $node
    $process.StartInfo.Arguments = '"' + $readerPath + '" --watch'
    $process.StartInfo.UseShellExecute = $false
    $process.StartInfo.CreateNoWindow = $true
    $process.StartInfo.RedirectStandardOutput = $true
    $process.StartInfo.StandardOutputEncoding = [Text.Encoding]::UTF8
    $process.StartInfo.RedirectStandardInput = $true
    [void]$process.Start()
    $script:nextLine = $process.StandardOutput.ReadLineAsync()
    }
    $window.FindName('Refresh').add_Click({
        if ($Demo) { Render-Snapshot (New-DemoSnapshot) }
        elseif (-not $process.HasExited) { $process.StandardInput.WriteLine('refresh'); $process.StandardInput.Flush() }
    })
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(250)
    $script:received = $false
    $timer.add_Tick({
        try {
            if ($Demo) {
                if (-not $script:received) { Render-Snapshot (New-DemoSnapshot); $script:received = $true }
                if ($SmokeTest) { $window.Close() }
                return
            }
            if ($ShowSignal -and $ShowSignal.WaitOne(0)) { & $show }
            if ($script:nextLine.IsCompleted) {
                $line = $script:nextLine.GetAwaiter().GetResult()
                if ($null -eq $line) {
                    $timer.Stop()
                    $updated.Text = 'Lecteur arrêté. Fermez puis relancez la fenêtre.'
                    if ($SmokeTest) { $window.Close() }
                    return
                }
                Render-Snapshot ($line | ConvertFrom-Json)
                $script:received = $true
                $script:nextLine = $process.StandardOutput.ReadLineAsync()
                if ($SmokeTest) { $window.Close() }
            }
        } catch {
            $updated.Text = "Erreur de lecture : $($_.Exception.Message)"
            if ($SmokeTest) { $window.Close() }
        }
    })
    $timer.Start()
    [void]$application.Run($window)
    if ($SmokeTest -and -not $script:received) { throw 'Aucun relevé reçu pendant le test de la fenêtre.' }
} catch {
    if ($SmokeTest) { throw }
    [void][Windows.MessageBox]::Show($_.Exception.Message, 'Codex Status', 'OK', 'Error')
} finally {
    if ($timer) { $timer.Stop() }
    if ($tray) { $tray.Visible = $false; $tray.Dispose() }
    if ($appIcon) { $appIcon.Dispose() }
    if ($process) {
        if (-not $process.HasExited) {
            $process.StandardInput.Close()
            if (-not $process.WaitForExit(1500)) { $process.Kill() }
        }
        $process.Dispose()
    }
}
