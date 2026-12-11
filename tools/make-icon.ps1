# Draws DraftPick/media/Icon.tga from docs/logo.png: the logo in a round portrait with a gold
# ring, 128x128 RGBA (power-of-two, uncompressed TGA, as the game loads). Run from the repo:
#   powershell -ExecutionPolicy Bypass -File tools/make-icon.ps1
param([string]$Src = "docs/logo.png", [string]$Out = "DraftPick/media/Icon.tga", [int]$Size = 128)
Add-Type -AssemblyName System.Drawing
$logo = [System.Drawing.Image]::FromFile((Resolve-Path $Src))
$bmp = New-Object System.Drawing.Bitmap $Size, $Size, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$g.Clear([System.Drawing.Color]::Transparent)
$ring = [int]($Size * 0.06)
$path = New-Object System.Drawing.Drawing2D.GraphicsPath
$path.AddEllipse($ring, $ring, $Size - 2 * $ring, $Size - 2 * $ring)
$g.SetClip($path)
$g.DrawImage($logo, $ring, $ring, $Size - 2 * $ring, $Size - 2 * $ring)
$g.ResetClip()
$dark = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 40, 26, 10)), ($ring + 2)
$gold = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 214, 170, 70)), ($ring - 2)
$r = $ring / 2 + 1
$g.DrawEllipse($dark, $r, $r, $Size - 2 * $r, $Size - 2 * $r)
$g.DrawEllipse($gold, $r, $r, $Size - 2 * $r, $Size - 2 * $r)
$g.Dispose()
# TGA: type 2 (uncompressed true color), 32 bpp, origin bottom-left (rows written bottom up)
$bytes = New-Object byte[] (18 + $Size * $Size * 4)
$bytes[2] = 2; $bytes[12] = $Size % 256; $bytes[13] = [math]::Floor($Size / 256)
$bytes[14] = $Size % 256; $bytes[15] = [math]::Floor($Size / 256); $bytes[16] = 32; $bytes[17] = 8
$i = 18
for ($y = $Size - 1; $y -ge 0; $y--) {
    for ($x = 0; $x -lt $Size; $x++) {
        $c = $bmp.GetPixel($x, $y)
        $bytes[$i] = $c.B; $bytes[$i + 1] = $c.G; $bytes[$i + 2] = $c.R; $bytes[$i + 3] = $c.A; $i += 4
    }
}
[System.IO.File]::WriteAllBytes((Join-Path (Get-Location) $Out), $bytes)
$preview = Join-Path $env:TEMP "DraftPick-Icon.preview.png"
$bmp.Save($preview, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose(); $logo.Dispose()
"wrote $Out ($Size x $Size) and a preview png"
