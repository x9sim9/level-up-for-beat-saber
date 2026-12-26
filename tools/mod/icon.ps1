# Draws the mod's own pictures: the three tab icons (a two-saber player in the style of the game's own icon) and the small buttons. Usage: icon.ps1 [-See <png with previews>]
param([string]$See)
Add-Type -AssemblyName System.Drawing; $white=[Drawing.Brushes]::White; $k=8; $made=@()
function P($x,$y){ New-Object Drawing.PointF ([single]$x),([single]$y) }
function Bar($x1,$y1,$x2,$y2,$d,$c=[Drawing.Color]::White){ $p=New-Object Drawing.Pen $c,$d; $p.StartCap='Round'; $p.EndCap='Round'; $g.DrawLine($p,[single]$x1,[single]$y1,[single]$x2,[single]$y2); $p.Dispose() }
function Heart($cx,$cy,$s){ $q=New-Object Drawing.Drawing2D.GraphicsPath; $q.AddBezier((P $cx ($cy+.46*$s)),(P ($cx-.75*$s) ($cy-.02*$s)),(P ($cx-.48*$s) ($cy-.62*$s)),(P $cx ($cy-.22*$s))); $q.AddBezier((P $cx ($cy-.22*$s)),(P ($cx+.48*$s) ($cy-.62*$s)),(P ($cx+.75*$s) ($cy-.02*$s)),(P $cx ($cy+.46*$s))); $q.CloseFigure(); $g.FillPath($white,$q); $q.Dispose() }
function Draw-Player{ Bar 36.7 9 14.7 41 7; Bar 12 48 50 65 12.5; $g.FillEllipse($white,57,42.5,25,25); Bar 70 74 111 93 12; Bar 114.3 37 114 92 7
  $g.FillPolygon($white,[Drawing.PointF[]]@((P 40 60),(P 66 66),(P 78 73),(P 75.5 86),(P 67 90),(P 56 97),(P 33 99),(P 31 88),(P 36 75))); Bar 38 92 28 99 12; Bar 28 99 41 110 13; Bar 56 92 102 108 12 }
function Cut($script){ $g.CompositingMode='SourceCopy'; & $script; $g.CompositingMode='SourceOver' }; $none=[Drawing.Color]::FromArgb(0,0,0,0)
function Draw($name,$script){ $b=New-Object Drawing.Bitmap (128*$k),(128*$k); $script:g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'; $g.ScaleTransform($k,$k); & $script
  $o=New-Object Drawing.Bitmap 128,128; $h=[Drawing.Graphics]::FromImage($o); $h.InterpolationMode='HighQualityBicubic'; $h.PixelOffsetMode='HighQuality'; $h.DrawImage($b,0,0,128,128); $f=New-Object Drawing.Bitmap 128,128
  for($y=0;$y -lt 128;$y++){for($x=0;$x -lt 128;$x++){$f.SetPixel($x,$y,[Drawing.Color]::FromArgb($o.GetPixel($x,$y).A,255,255,255))}}; $f.Save("$PSScriptRoot\$name.png"); $script:made+=,@($name,$f) }
Draw 'tab-icon-LU' { Draw-Player; $g.FillRectangle($white,52,2,7.5,35); $g.FillRectangle($white,52,29.5,20,7.5); $g.FillRectangle($white,77,2,7.5,30); $g.FillRectangle($white,93.5,2,7.5,30); $g.FillPolygon($white,[Drawing.PointF[]]@((P 77 29),(P 101 29),(P 101 31),(P 95 37),(P 83 37),(P 77 31))) }
Draw 'tab-icon-FAV' { Draw-Player; Heart 77 20 40 }
# Two arrows that chase each other: the same song, round again.
Draw 'tab-icon-RX' { Draw-Player; $p=New-Object Drawing.Pen ([Drawing.Color]::White),6.5; $g.DrawArc($p,62,5,30,30,200,125); $g.DrawArc($p,62,5,30,30,20,125); $p.Dispose(); $g.FillPolygon($white,[Drawing.PointF[]]@((P 83 17),(P 99 17),(P 92 5))); $g.FillPolygon($white,[Drawing.PointF[]]@((P 55 23),(P 71 23),(P 62 35))) }
Draw 'heart-add' { Heart 64 66 118; Cut { Bar 64 42 64 78 12 $none; Bar 46 60 82 60 12 $none } }
Draw 'heart-saved' { Heart 64 66 118; Cut { Bar 45 60 59 74 12 $none; Bar 59 74 84 46 12 $none } }
Draw 'bin' { Bar 26 30 102 30 11; Bar 50 17 78 17 10; $g.FillPolygon($white,[Drawing.PointF[]]@((P 32 42),(P 96 42),(P 90 116),(P 38 116))); Cut { Bar 52 56 54 102 7 $none; Bar 64 56 64 102 7 $none; Bar 76 56 74 102 7 $none } }
Draw 'box' { $p=New-Object Drawing.Pen ([Drawing.Color]::White),9; $p.LineJoin='Round'; $g.DrawRectangle($p,20,20,88,88); $p.Dispose() }
Draw 'box-ticked' { $p=New-Object Drawing.Pen ([Drawing.Color]::White),9; $p.LineJoin='Round'; $g.DrawRectangle($p,20,20,88,88); $p.Dispose(); Bar 42 64 58 82 13; Bar 58 82 88 46 13 }
Draw 'button' { $q=New-Object Drawing.Drawing2D.GraphicsPath; $q.AddArc(0,0,48,48,180,90); $q.AddArc(80,0,48,48,270,90); $q.AddArc(80,80,48,48,0,90); $q.AddArc(0,80,48,48,90,90); $q.CloseFigure(); $g.FillPath($white,$q) }
if($See){ $s=New-Object Drawing.Bitmap 1170,170; $v=[Drawing.Graphics]::FromImage($s); $v.InterpolationMode='HighQualityBicubic'; $v.Clear([Drawing.Color]::FromArgb(40,40,60)); $i=0; foreach($m in $made){ $v.DrawImage($m[1],(10+$i*130),8,110,110); $v.DrawImage($m[1],(10+$i*130),130,32,32); $i++ }; $s.Save($See) }
