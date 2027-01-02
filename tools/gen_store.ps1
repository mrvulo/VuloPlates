# The headings of the store page, drawn as the addon draws a health bar: one
# flat colour from its settings, a black edge, its own font. Runs on Windows:
#
#     pwsh tools/gen_store.ps1
#
# Writes docs/curseforge/head-*.png, twice the size they are shown at.
param([string]$Root = (Split-Path $PSScriptRoot))
Add-Type -AssemblyName PresentationCore, WindowsBase
$out = Join-Path $Root 'docs/curseforge'
New-Item -ItemType Directory -Force $out | Out-Null
$fontDir = (Resolve-Path (Join-Path $Root 'Media/Fonts')).Path
$family = [Windows.Media.Fonts]::GetFontFamilies([Uri]("file:///" + $fontDir.Replace('\', '/') + "/")) | Select-Object -First 1
$face = [Windows.Media.Typeface]::new($family, 'Normal', 'Normal', 'Normal')

function Brush([string]$hex) { [Windows.Media.SolidColorBrush]::new([Windows.Media.ColorConverter]::ConvertFromString($hex)) }
function Box($x, $y, $w, $h) { [Windows.Rect]::new($x, $y, $w, $h) }

# Text with a dark rim, as on the plates. $align: -1 left, 0 middle, 1 right. Returns its width.
function Text($dc, [string]$s, $x, $mid, $size, $hex = '#FFFFFF', $align = -1, $rim = 7) {
    $ft = [Windows.Media.FormattedText]::new($s, [Globalization.CultureInfo]::InvariantCulture, 'LeftToRight', $face, $size, [Windows.Media.Brushes]::White, 1.0)
    $w = $ft.WidthIncludingTrailingWhitespace
    $left = if ($align -lt 0) { $x } elseif ($align -eq 0) { $x - $w / 2 } else { $x - $w }
    $g = $ft.BuildGeometry([Windows.Point]::new($left, $mid - $ft.Height / 2))
    if ($rim -gt 0) {
        $pen = [Windows.Media.Pen]::new((Brush '#000000'), $rim); $pen.LineJoin = 'Round'
        $dc.DrawGeometry($null, $pen, $g)
    }
    $dc.DrawGeometry((Brush $hex), $null, $g)
    $w
}

function Save([string]$name, [int]$w, [int]$h, [scriptblock]$draw) {
    $v = [Windows.Media.DrawingVisual]::new(); $dc = $v.RenderOpen()
    & $draw $dc $w $h
    $dc.Close()
    $b = [Windows.Media.Imaging.RenderTargetBitmap]::new($w, $h, 96, 96, [Windows.Media.PixelFormats]::Pbgra32); $b.Render($v)
    $e = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $e.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($b))
    $f = [IO.File]::Create((Join-Path $out $name)); $e.Save($f); $f.Close()
}

function Heading([string]$name, [string]$title, [string]$hex, [double]$part) {
    Save "head-$name.png" 1600 68 {
        param($dc, $w, $h)
        $dc.DrawRectangle((Brush '#000000'), $null, (Box 0 0 $w $h))
        $dc.DrawRectangle((Brush '#111114'), $null, (Box 2 2 ($w - 4) ($h - 4)))
        $dc.DrawRectangle((Brush $hex), $null, (Box 2 2 (($w - 4) * $part) ($h - 4)))
        $null = Text $dc $title 18 ($h / 2) 36
    }
}

# the addon's own defaults: enemy, cast, threat, crowd control, focus, quest enemy
Heading 'plate'    'On the plate'          '#A23838' 0.86
Heading 'cast'     'Casts and interrupts'  '#6F8BC4' 0.72
Heading 'threat'   'Threat'                '#CC862A' 0.80
Heading 'auras'    'Debuffs and buffs'     '#7481C3' 0.64
Heading 'strike'   'When to press it'      '#0D9E78' 0.76
Heading 'settings' 'Settings'              '#8A8460' 0.90
Get-ChildItem $out -Filter *.png | ForEach-Object { "$($_.Name) $($_.Length)" }
