param([string]$Out)
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $Out | Out-Null
$S = 360
$black = [Drawing.Color]::Black
$white = [Drawing.Color]::White
$gray  = [Drawing.Color]::FromArgb(255,170,170,170)

function New-Pen([float]$w, $c = $black) {
  $p = New-Object Drawing.Pen($c, $w)
  $p.StartCap = 'Round'; $p.EndCap = 'Round'; $p.LineJoin = 'Round'
  return $p
}
function New-Canvas {
  $bmp = New-Object Drawing.Bitmap($S, $S)
  $g = [Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.Clear($white)
  return @($bmp, $g)
}
function Save-Canvas($bmp, $g, $name) {
  $g.Dispose()
  $bmp.Save((Join-Path $Out "$name.png"), [Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}

# nuvem: x,y = canto sup. esq., w = largura
function Draw-Cloud($g, [float]$x, [float]$y, [float]$w, $fill = $white) {
  $h = $w * 0.55
  $path = New-Object Drawing.Drawing2D.GraphicsPath
  $path.FillMode = 'Winding'
  $path.AddEllipse($x, $y + $h*0.35, $w*0.42, $h*0.62)
  $path.AddEllipse($x + $w*0.20, $y, $w*0.50, $h*0.85)
  $path.AddEllipse($x + $w*0.52, $y + $h*0.22, $w*0.48, $h*0.75)
  $path.AddRectangle((New-Object Drawing.RectangleF(($x + $w*0.18), ($y + $h*0.55), ($w*0.64), ($h*0.42))))
  $g.DrawPath((New-Pen 22), $path)
  $g.FillPath((New-Object Drawing.SolidBrush($fill)), $path)
}

function Draw-Sun($g, [float]$cx, [float]$cy, [float]$r, [float]$rot) {
  $pen = New-Pen ([Math]::Max(8, $r * 0.22))
  for ($i = 0; $i -lt 12; $i++) {
    $a = ($i * 30 + $rot) * [Math]::PI / 180
    $r1 = $r * 1.35; $r2 = $r * 1.85
    $g.DrawLine($pen, [float]($cx + $r1*[Math]::Cos($a)), [float]($cy + $r1*[Math]::Sin($a)), [float]($cx + $r2*[Math]::Cos($a)), [float]($cy + $r2*[Math]::Sin($a)))
  }
  $g.FillEllipse((New-Object Drawing.SolidBrush($black)), $cx - $r, $cy - $r, 2*$r, 2*$r)
}

function Draw-Moon($g, [float]$cx, [float]$cy, [float]$r) {
  $g.FillEllipse((New-Object Drawing.SolidBrush($black)), $cx - $r, $cy - $r, 2*$r, 2*$r)
  $g.FillEllipse((New-Object Drawing.SolidBrush($white)), $cx - $r*0.45, $cy - $r*1.25, 2*$r, 2*$r)
}

function Draw-Star($g, [float]$cx, [float]$cy, [float]$s) {
  $pen = New-Pen ($s * 0.35)
  $g.DrawLine($pen, $cx - $s, $cy, $cx + $s, $cy)
  $g.DrawLine($pen, $cx, $cy - $s, $cx, $cy + $s)
}

$frames = 1..4

# --- sol: raios girando (periodo 30 graus em 4 quadros)
foreach ($f in $frames) { $c = New-Canvas; Draw-Sun $c[1] 180 180 80 (($f-1)*7.5); Save-Canvas $c[0] $c[1] "sol_$f" }

# --- lua: estrelas piscando
$stars = @(@(70,80,18), @(300,70,14), @(290,280,20), @(80,290,12), @(250,170,10))
foreach ($f in $frames) {
  $c = New-Canvas; Draw-Moon $c[1] 170 185 105
  for ($i = 0; $i -lt $stars.Count; $i++) {
    $sz = $stars[$i][2]; if ((($i + $f) % 2) -eq 0) { $sz = $sz * 0.45 }
    Draw-Star $c[1] $stars[$i][0] $stars[$i][1] $sz
  }
  Save-Canvas $c[0] $c[1] "lua_$f"
}

# --- parcial (dia): sol girando atras de nuvem
foreach ($f in $frames) { $c = New-Canvas; Draw-Sun $c[1] 225 125 62 (($f-1)*7.5); Draw-Cloud $c[1] 30 165 270; Save-Canvas $c[0] $c[1] "parcial_$f" }

# --- parcial (noite): lua + nuvem, estrela piscando
foreach ($f in $frames) {
  $c = New-Canvas; Draw-Moon $c[1] 230 120 72
  if ($f % 2) { Draw-Star $c[1] 80 70 18 } else { Draw-Star $c[1] 80 70 8 }
  Draw-Cloud $c[1] 30 165 270; Save-Canvas $c[0] $c[1] "parcial_noite_$f"
}

# --- nublado: nuvens indo e voltando
$off = @(0, 8, 16, 8)
foreach ($f in $frames) {
  $c = New-Canvas; $o = $off[$f-1]
  Draw-Cloud $c[1] (105 + $o) 60 210 $gray
  Draw-Cloud $c[1] (40 - $o/2) 140 260
  Save-Canvas $c[0] $c[1] "nublado_$f"
}

# --- chuva: gotas caindo (loop continuo)
foreach ($f in $frames) {
  $c = New-Canvas; $pen = New-Pen 13; $o = ($f-1) * 14
  foreach ($x in 85,150,215,280) {
    for ($y = 175 + $o - 56; $y -lt 350; $y += 56) {
      if ($y -ge 175) { $c[1].DrawLine($pen, [float]$x, [float]$y, [float]($x - 12), [float]($y + 28)) }
    }
  }
  $c[1].FillRectangle((New-Object Drawing.SolidBrush($white)), 0, 0, $S, 175)
  Draw-Cloud $c[1] 40 20 280
  Save-Canvas $c[0] $c[1] "chuva_$f"
}

# --- garoa: pontinhos caindo
foreach ($f in $frames) {
  $c = New-Canvas; $b = New-Object Drawing.SolidBrush($black); $o = ($f-1) * 12
  foreach ($x in 95,155,215,275) {
    $sh = if (($x / 60) % 2) { 24 } else { 0 }
    for ($y = 180 + $o + $sh - 48; $y -lt 345; $y += 48) {
      if ($y -ge 180) { $c[1].FillEllipse($b, [float]($x - 8), [float]$y, 16, 16) }
    }
  }
  Draw-Cloud $c[1] 40 20 280
  Save-Canvas $c[0] $c[1] "garoa_$f"
}

# --- tempestade: chuva + raio piscando
foreach ($f in $frames) {
  $c = New-Canvas; $pen = New-Pen 12; $o = ($f-1) * 14
  foreach ($x in 85,280) {
    for ($y = 175 + $o - 56; $y -lt 350; $y += 56) {
      if ($y -ge 175) { $c[1].DrawLine($pen, [float]$x, [float]$y, [float]($x - 12), [float]($y + 28)) }
    }
  }
  Draw-Cloud $c[1] 40 20 280
  if ($f % 2) {
    $pts = [Drawing.PointF[]]@(
      (New-Object Drawing.PointF(200,150)), (New-Object Drawing.PointF(140,262)), (New-Object Drawing.PointF(185,262)),
      (New-Object Drawing.PointF(160,350)), (New-Object Drawing.PointF(250,225)), (New-Object Drawing.PointF(202,225)),
      (New-Object Drawing.PointF(235,150)))
    $c[1].FillPolygon((New-Object Drawing.SolidBrush($black)), $pts)
  }
  Save-Canvas $c[0] $c[1] "tempestade_$f"
}

# --- neblina: linhas onduladas deslizando
foreach ($f in $frames) {
  $c = New-Canvas; $pen = New-Pen 16
  $ph = ($f-1) * [Math]::PI / 2
  $row = 0
  foreach ($y in 90,150,210,270) {
    $pts = New-Object 'System.Collections.Generic.List[Drawing.PointF]'
    for ($x = 40; $x -le 320; $x += 8) {
      $dir = if ($row % 2) { -1 } else { 1 }
      $pts.Add((New-Object Drawing.PointF([float]$x, [float]($y + 12 * [Math]::Sin($x / 28.0 + $dir * $ph)))))
    }
    $c[1].DrawCurve($pen, $pts.ToArray()); $row++
  }
  Save-Canvas $c[0] $c[1] "neblina_$f"
}

# --- vento: rajadas com voltinha, indo e voltando
$off = @(0, 10, 20, 10)
foreach ($f in $frames) {
  $c = New-Canvas; $pen = New-Pen 16; $o = $off[$f-1]
  foreach ($w in @(@(95, 190, 38), @(175, 225, 46), @(255, 160, 32))) {
    $y = $w[0]; $len = $w[1]; $r = $w[2]; $x0 = 30 + $o; $x1 = $x0 + $len
    $c[1].DrawLine($pen, [float]$x0, [float]$y, [float]$x1, [float]$y)
    $c[1].DrawArc($pen, [float]($x1 - $r), [float]($y - 2*$r), [float](2*$r), [float](2*$r), 90, -270)
  }
  Save-Canvas $c[0] $c[1] "vento_$f"
}

# --- folha de previa (todos os quadros)
$names = 'sol','lua','parcial','parcial_noite','nublado','chuva','garoa','tempestade','neblina','vento'
$t = 120
$sheet = New-Object Drawing.Bitmap((4 * $t + 230), ($names.Count * $t))
$g = [Drawing.Graphics]::FromImage($sheet); $g.Clear($white); $g.InterpolationMode = 'HighQualityBicubic'
$font = New-Object Drawing.Font('Segoe UI', 14)
for ($i = 0; $i -lt $names.Count; $i++) {
  $g.DrawString($names[$i], $font, (New-Object Drawing.SolidBrush($black)), 8, ($i * $t + 45))
  foreach ($f in $frames) {
    $im = [Drawing.Image]::FromFile((Join-Path $Out "$($names[$i])_$f.png"))
    $g.DrawImage($im, (230 + ($f-1) * $t), ($i * $t), $t, $t); $im.Dispose()
  }
}
$g.Dispose(); $sheet.Save((Join-Path (Split-Path $Out) 'previa_icones.png'), [Drawing.Imaging.ImageFormat]::Png); $sheet.Dispose()
"ok: $((Get-ChildItem $Out -Filter *.png).Count) icones"
