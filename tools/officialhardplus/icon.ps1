# Draws tab-icon.png: a two-saber player in the style of the game's own icon (own drawing), with an H between the sabers. Usage: icon.ps1 [-See <png with previews>]
param([string]$See)
Add-Type -AssemblyName System.Drawing; $k=8; $b=New-Object Drawing.Bitmap (128*$k),(128*$k); $g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'; $g.ScaleTransform($k,$k); $w=[Drawing.Brushes]::White
function Bar($x1,$y1,$x2,$y2,$d){ $p=New-Object Drawing.Pen ([Drawing.Color]::White),$d; $p.StartCap='Round'; $p.EndCap='Round'; $g.DrawLine($p,[single]$x1,[single]$y1,[single]$x2,[single]$y2); $p.Dispose() }
Bar 36.7 9 14.7 41 7; Bar 12 48 50 65 12.5; $g.FillEllipse($w,57,42.5,25,25); Bar 70 74 111 93 12; Bar 114.3 37 114 92 7
$g.FillPolygon($w,[Drawing.PointF[]]@('40,60','66,66','78,73','75.5,86','67,90','56,97','33,99','31,88','36,75'|%{$q=$_ -split ',';New-Object Drawing.PointF ([single]$q[0]),([single]$q[1])}))
Bar 38 92 28 99 12; Bar 28 99 41 110 13; Bar 56 92 102 108 12
# H
$g.FillRectangle($w,60,2,9,35); $g.FillRectangle($w,83,2,9,35); $g.FillRectangle($w,66,15,20,9)
$o=New-Object Drawing.Bitmap 256,256; $h=[Drawing.Graphics]::FromImage($o); $h.InterpolationMode='HighQualityBicubic'; $h.PixelOffsetMode='HighQuality'; $h.DrawImage($b,0,0,256,256)
for($y=0;$y -lt 256;$y++){for($x=0;$x -lt 256;$x++){$o.SetPixel($x,$y,[Drawing.Color]::FromArgb($o.GetPixel($x,$y).A,255,255,255))}}; $o.Save("$PSScriptRoot\tab-icon.png")
if($See){ $s=New-Object Drawing.Bitmap 760,400; $v=[Drawing.Graphics]::FromImage($s); $v.InterpolationMode='HighQualityBicubic'; $v.Clear([Drawing.Color]::FromArgb(40,40,60)); $v.DrawImage($o,8,8,384,384); $v.DrawImage($o,420,20,64,64); $v.DrawImage($o,420,110,32,32); $r=Join-Path (Split-Path $See) 'standard.png'; if(Test-Path $r){$q=[Drawing.Image]::FromFile($r); $v.DrawImage($q,520,20,64,64); $v.DrawImage($q,520,110,32,32); $v.DrawImage($q,480,160,230,230)}; $s.Save($See) }
