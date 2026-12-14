# Builds the Android launcher icon files from assets/icon/app_icon.png.
# Run from the app folder: powershell -NoProfile -ExecutionPolicy Bypass -File tool/make_icons.ps1
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'assets\icon\app_icon.png'
$res = Join-Path $root 'android\app\src\main\res'

if (-not (Test-Path $source)) {
    Write-Error "Missing source icon: $source"
    exit 1
}

# density => legacy launcher size (48dp), adaptive foreground size (108dp)
$densities = [ordered]@{
    'mdpi'    = @(48, 108)
    'hdpi'    = @(72, 162)
    'xhdpi'   = @(96, 216)
    'xxhdpi'  = @(144, 324)
    'xxxhdpi' = @(192, 432)
}

$image = [System.Drawing.Image]::FromFile($source)

foreach ($density in $densities.Keys) {
    $dir = Join-Path $res "mipmap-$density"
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir | Out-Null
    }
    $sizes = $densities[$density]

    foreach ($pair in @(@('ic_launcher.png', $sizes[0]), @('ic_launcher_foreground.png', $sizes[1]))) {
        $name = $pair[0]
        $size = [int]$pair[1]
        $bitmap = New-Object System.Drawing.Bitmap($size, $size)
        $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.DrawImage($image, 0, 0, $size, $size)
        $graphics.Dispose()
        $bitmap.Save((Join-Path $dir $name), [System.Drawing.Imaging.ImageFormat]::Png)
        $bitmap.Dispose()
    }
    Write-Output "wrote mipmap-$density"
}

$image.Dispose()

# Adaptive icon (Android 8+): green background, artwork on the 108dp foreground layer.
$anydpi = Join-Path $res 'mipmap-anydpi-v26'
if (-not (Test-Path $anydpi)) {
    New-Item -ItemType Directory -Path $anydpi | Out-Null
}
$adaptive = @'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
'@
Set-Content -Path (Join-Path $anydpi 'ic_launcher.xml') -Value $adaptive -Encoding UTF8

$values = Join-Path $res 'values'
$colors = @'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#0F6B4F</color>
</resources>
'@
Set-Content -Path (Join-Path $values 'ic_launcher_background.xml') -Value $colors -Encoding UTF8

Write-Output 'done'
