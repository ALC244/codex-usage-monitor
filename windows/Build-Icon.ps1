$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$target = Join-Path $PSScriptRoot 'assets\codex-status.ico'
$sizes = @(16, 20, 24, 32, 48, 64, 128, 256)
$frames = @()
foreach ($size in $sizes) {
    $bitmap = [Drawing.Bitmap]::new($size * 4, $size * 4)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = 'AntiAlias'
    $graphics.ScaleTransform($size / 8.0, $size / 8.0)
    $outline = [Drawing.Drawing2D.GraphicsPath]::new()
    $outline.AddArc(0, 0, 12, 12, 180, 90)
    $outline.AddArc(20, 0, 12, 12, 270, 90)
    $outline.AddArc(20, 20, 12, 12, 0, 90)
    $outline.AddArc(0, 20, 12, 12, 90, 90)
    $outline.CloseFigure()
    $background = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(20, 20, 20))
    $foreground = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(245, 245, 245))
    $graphics.FillPath($background, $outline)
    $graphics.FillRectangle($foreground, 8, 23, 16, 2)
    $graphics.FillRectangle($foreground, 8, 13, 4, 7)
    $graphics.FillRectangle($foreground, 14, 9, 4, 11)
    $graphics.FillRectangle($foreground, 20, 5, 4, 15)
    $small = [Drawing.Bitmap]::new($size, $size)
    $scaled = [Drawing.Graphics]::FromImage($small)
    $scaled.InterpolationMode = 'HighQualityBicubic'
    $scaled.DrawImage($bitmap, 0, 0, $size, $size)
    $bytes = [IO.MemoryStream]::new()
    $small.Save($bytes, [Drawing.Imaging.ImageFormat]::Png)
    $frames += ,$bytes.ToArray()
    $bytes.Dispose(); $scaled.Dispose(); $small.Dispose()
    $foreground.Dispose(); $background.Dispose(); $outline.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
}
$iconBuffer = [IO.MemoryStream]::new()
$writer = [IO.BinaryWriter]::new($iconBuffer)
try {
    $writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    for ($i = 0; $i -lt $sizes.Count; $i++) {
        $dimension = if ($sizes[$i] -eq 256) { 0 } else { $sizes[$i] }
        $writer.Write([byte]$dimension); $writer.Write([byte]$dimension)
        $writer.Write([byte]0); $writer.Write([byte]0)
        $writer.Write([uint16]1); $writer.Write([uint16]32)
        $writer.Write([uint32]$frames[$i].Length); $writer.Write([uint32]$offset)
        $offset += $frames[$i].Length
    }
    foreach ($frame in $frames) { $writer.Write([byte[]]$frame) }
} finally { $writer.Dispose() }
$iconBytes = $iconBuffer.ToArray()
$unchanged = (Test-Path -LiteralPath $target) -and
    ([Convert]::ToBase64String([IO.File]::ReadAllBytes($target)) -eq [Convert]::ToBase64String($iconBytes))
if (-not $unchanged) { [IO.File]::WriteAllBytes($target, $iconBytes) }
Write-Output $target
