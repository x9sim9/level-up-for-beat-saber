# Draws tab-original.png: an arrow turning back around a note, "as it was made". Own drawing, white, in the weight of the game's icons. Usage: original.ps1 [-See <preview png>]
param([string]$See)
Add-Type -AssemblyName System.Drawing; $k=8; $b=New-Object Drawing.Bitmap (128*$k),(128*$k); $g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'; $g.ScaleTransform($k,$k); $w=[Drawing.Brushes]::White
function P($s){ [Drawing.PointF[]]@($s -split ' '|ForEach-Object{$q=$_ -split ',';New-Object Drawing.PointF ([single]$q[0]),([single]$q[1])}) }
# The ring, open at the upper left, and its arrow head pointing back.
$p=New-Object Drawing.Pen ([Drawing.Color]::White),10; $p.EndCap='Round'; $g.DrawArc($p,16,16,96,96,205,300); $g.FillPolygon($w,(P '2,40 42,52 13,75'))
# The note.
$g.FillEllipse($w,43,71,20,16); $g.FillEllipse($w,71,65,20,16); $g.FillRectangle($w,56,40,7,40); $g.FillRectangle($w,84,34,7,40); $g.FillPolygon($w,(P '56,40 91,32 91,45 56,53'))
$o=New-Object Drawing.Bitmap 256,256; $h=[Drawing.Graphics]::FromImage($o); $h.InterpolationMode='HighQualityBicubic'; $h.PixelOffsetMode='HighQuality'; $h.DrawImage($b,0,0,256,256); $o.Save("$PSScriptRoot\tab-original.png")
if($See){ $s=New-Object Drawing.Bitmap 900,320; $v=[Drawing.Graphics]::FromImage($s); $v.InterpolationMode='HighQualityBicubic'; $v.Clear([Drawing.Color]::FromArgb(40,40,60)); $v.DrawImage($o,10,10,290,290); $x=330; foreach($f in "$PSScriptRoot\..\..\mod\tab-icon-N.png","$PSScriptRoot\..\..\mod\tab-icon-H.png","$PSScriptRoot\..\..\mod\tab-icon-E.png","$PSScriptRoot\tab-original.png"){ $q=[Drawing.Image]::FromFile((Resolve-Path $f)); $v.DrawImage($q,$x,30,96,96); $v.DrawImage($q,$x+20,170,40,40); $x+=130 }; $s.Save($See) }
