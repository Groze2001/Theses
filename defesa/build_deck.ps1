# Builds Defesa.pptx through PowerPoint automation (Windows PowerShell 5.1).
# Run:  powershell -ExecutionPolicy Bypass -File build_deck.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$img  = Join-Path $root 'images'
$out  = Join-Path $root 'Defesa.pptx'

# ---------- white logo for the dark title slide ----------
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Img {
  public static void WhiteLogo(string src, string dst) {
    using (var raw = new Bitmap(src))
    using (var b = raw.Clone(new Rectangle(0, 0, raw.Width, raw.Height), PixelFormat.Format32bppArgb)) {
      var d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
      byte[] px = new byte[d.Stride * b.Height]; Marshal.Copy(d.Scan0, px, 0, px.Length); int stride = d.Stride; b.UnlockBits(d);
      int minX = b.Width, minY = b.Height, maxX = 0, maxY = 0;
      for (int y = 0; y < b.Height; y++) for (int x = 0; x < b.Width; x++) {
        int i = y * stride + x * 4; int lum = (px[i] + px[i + 1] + px[i + 2]) / 3;
        if (lum < 200) { if (x < minX) minX = x; if (x > maxX) maxX = x; if (y < minY) minY = y; if (y > maxY) maxY = y; }
      }
      int w = maxX - minX + 1, h = maxY - minY + 1;
      using (var o = new Bitmap(w, h, PixelFormat.Format32bppArgb)) {
        var od = o.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
        byte[] op = new byte[od.Stride * h];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
          int i = (y + minY) * stride + (x + minX) * 4; int lum = (px[i] + px[i + 1] + px[i + 2]) / 3;
          int j = y * od.Stride + x * 4; op[j] = 255; op[j + 1] = 255; op[j + 2] = 255; op[j + 3] = (byte)(255 - lum);
        }
        Marshal.Copy(op, 0, od.Scan0, op.Length); o.UnlockBits(od); o.Save(dst, ImageFormat.Png);
      }
    }
  }
}
"@
$logoWhite = Join-Path $img 'iscte_white.png'
[Img]::WhiteLogo((Join-Path $img 'iscte.png'), $logoWhite)

# ---------- palette (PowerPoint wants BGR integers) ----------
function C([string]$hex) {
  [Convert]::ToInt32($hex.Substring(0,2),16) + 256*[Convert]::ToInt32($hex.Substring(2,2),16) + 65536*[Convert]::ToInt32($hex.Substring(4,2),16)
}
# "NAVY" names kept from the first version; the palette is now green
$NAVY = C '1F4D3A'; $NAVY2 = C '2C634C'; $AMBER = C 'F2A900'; $AMBERD = C '9A6A00'
$INK = C '1F2A24'; $MUTED = C '56655C'; $TINT = C 'EDF5F0'; $ATINT = C 'FFF4D6'
$BAR = C 'BCD9C8'; $WHITE = C 'FFFFFF'; $LIGHT = C 'C6DDD0'

$HEAD = 'Cambria'; $BODY = 'Calibri'

# ---------- helpers ----------
function T($s, $text, $x, $y, $w, $h, $size = 16, $color = $INK, $bold = $false, $font = $BODY, $align = 1, $anchor = 1) {
  $b = $s.Shapes.AddTextbox(1, $x, $y, $w, $h)
  $tf = $b.TextFrame; $tf.WordWrap = -1; $tf.AutoSize = 0
  $tf.MarginLeft = 0; $tf.MarginRight = 0; $tf.MarginTop = 0; $tf.MarginBottom = 0; $tf.VerticalAnchor = $anchor
  $r = $tf.TextRange; $r.Text = $text
  $r.Font.Name = $font; $r.Font.Size = $size; $r.Font.Color.RGB = $color; $r.Font.Bold = $(if ($bold) { -1 } else { 0 })
  $r.ParagraphFormat.Alignment = $align
  return $b
}
function Box($s, $type, $x, $y, $w, $h, $fill, $radius = 0.08) {
  $sh = $s.Shapes.AddShape($type, $x, $y, $w, $h)
  $sh.Fill.Solid(); $sh.Fill.ForeColor.RGB = $fill; $sh.Line.Visible = 0; $sh.Shadow.Visible = 0
  if ($type -eq 5) { $sh.Adjustments.Item(1) = $radius }
  $sh.TextFrame.TextRange.Text = ''
  return $sh
}
# Heading line + body paragraph(s) in one box
function HB($s, $head, $body, $x, $y, $w, $h, $hs = 16, $bs = 14, $hc = $NAVY, $bc = $INK) {
  $b = T $s ($head + "`r" + $body) $x $y $w $h $bs $bc
  $p = $b.TextFrame.TextRange.Paragraphs(1); $p.Font.Bold = -1; $p.Font.Size = $hs; $p.Font.Color.RGB = $hc
  $b.TextFrame.TextRange.Paragraphs(2).ParagraphFormat.SpaceBefore = 4
  return $b
}
function Circle($s, $label, $x, $y, $d = 40, $fill = $AMBER, $fc = $NAVY) {
  $c = Box $s 9 $x $y $d $d $fill
  $tr = $c.TextFrame.TextRange; $tr.Text = $label; $tr.Font.Name = $BODY; $tr.Font.Size = [int]($d * 0.45); $tr.Font.Bold = -1; $tr.Font.Color.RGB = $fc
  $c.TextFrame.MarginLeft = 0; $c.TextFrame.MarginRight = 0; $c.TextFrame.MarginTop = 0; $c.TextFrame.MarginBottom = 0
  return $c
}
function Arrow($s, $x, $y, $sz = 12) { $a = Box $s 7 $x $y $sz $sz $AMBER; $a.Rotation = 90; return $a }
function Title($s, $text, $color = $NAVY) { T $s $text 48 30 864 50 32 $color $true $HEAD | Out-Null }
$script:n = 0
function NewSlide($bg = $WHITE) {
  $script:n++
  $s = $pres.Slides.Add($script:n, 12)
  $s.FollowMasterBackground = 0; $s.Background.Fill.Solid(); $s.Background.Fill.ForeColor.RGB = $bg
  if ($script:n -gt 1) {
    $nc = $(if ($bg -eq $WHITE) { $MUTED } else { $LIGHT })
    T $s "$($script:n)" 872 508 40 16 11 $nc $false $BODY 3 | Out-Null
  }
  return $s
}
function Notes($s, $text) { $s.NotesPage.Shapes.Placeholders(2).TextFrame.TextRange.Text = $text }

# ---------- deck ----------
$ppt = New-Object -ComObject PowerPoint.Application
$pres = $ppt.Presentations.Add(0)
$pres.PageSetup.SlideWidth = 960; $pres.PageSetup.SlideHeight = 540

# 1. Title
$s = NewSlide $NAVY
$logo = $s.Shapes.AddPicture($logoWhite, 0, -1, 48, 48); $logo.LockAspectRatio = -1; $logo.Width = 150
T $s 'Pattern Detection in Energy Consumption' 48 190 864 56 40 $WHITE $true $HEAD | Out-Null
T $s 'Prediction-based anomaly detection on smart meter data' 48 252 864 30 20 $AMBER | Out-Null
T $s 'Gonçalo Casaleiro Pereira Tomás Rosa' 48 330 864 26 18 $WHITE $true | Out-Null
T $s 'Master in Data Science' 48 358 864 22 15 $LIGHT | Out-Null
T $s "Supervisor: PhD Ana Maria de Almeida`rCo-supervisor: PhD Diana Mendes" 48 420 864 40 13 $LIGHT | Out-Null
Notes $s "[0:15] Good morning. My dissertation is about detecting patterns and anomalies in smart meter energy consumption, using a prediction-based approach. It was supervised by Professor Ana Maria de Almeida and co-supervised by Professor Diana Mendes."

# 2. Motivation
$s = NewSlide
Title $s 'Faulty readings cost money and trust'
$rows = @(
  @('Billing errors', 'Faulty sensors, communication failures and misconfigured meters lead to over- or under-charging.'),
  @('Manual inspections', 'Many utilities still rely on fixed thresholds or customer complaints. That does not scale to millions of meters.'),
  @('No labels', 'Confirmed fault examples are rarely recorded, so supervised detection is not an option.')
)
for ($i = 0; $i -lt 3; $i++) {
  $y = 112 + $i * 110
  Circle $s "$($i+1)" 48 $y 44 | Out-Null
  HB $s $rows[$i][0] $rows[$i][1] 112 ($y - 2) 440 90 20 15 | Out-Null
}
$card = Box $s 5 600 112 312 320 $NAVY 0.06
T $s 'The idea' 628 140 256 22 16 $AMBER $true | Out-Null
T $s 'Learn what normal consumption looks like, then flag the days that deviate from it.' 628 172 256 170 26 $WHITE $false $HEAD | Out-Null
T $s 'No labelled faults needed.' 628 384 256 22 16 $AMBER $true | Out-Null
Notes $s "[0:50] Consumption readings decide what customers pay. When a meter is faulty or a reading is lost, the result is a billing error, a complaint, and an expensive manual inspection. Most utilities still rely on fixed thresholds or wait for complaints, which does not scale. And there are almost never labelled examples of real faults, so we cannot train a classifier. The idea of this work is to learn what normal consumption looks like and flag the days that deviate from it, without needing labels."

# 3. Summary
$s = NewSlide
Title $s 'This work in one slide'
$chips = @(@('19,709', 'smart meters'), @('3 cities', 'daily aggregates'), @('N-BEATS v2', 'forecast'), @('Residual', 'actual − forecast'), @('5 detectors', 'majority vote'), @('0.7–1.4%', 'days flagged'))
for ($i = 0; $i -lt 6; $i++) {
  $x = 48 + $i * 147.2
  $last = ($i -eq 5)
  Box $s 5 $x 100 128 72 $(if ($last) { $NAVY } else { $TINT }) 0.12 | Out-Null
  T $s $chips[$i][0] ($x + 8) 112 112 26 18 $(if ($last) { $AMBER } else { $NAVY }) $true $BODY 2 | Out-Null
  T $s $chips[$i][1] ($x + 8) 140 112 20 12 $(if ($last) { $WHITE } else { $MUTED }) $false $BODY 2 | Out-Null
  if (-not $last) { Arrow $s ($x + 132) 130 11 | Out-Null }
}
$rq = @(
  @('RQ1', 'How are smart meter readings structured?', 'Hourly kWh per user; 19,709 of 25,559 users kept.'),
  @('RQ2', 'How do seasonality, trend and residuals behave?', 'Strong daily cycle, near-zero trend, heavy-tailed residuals.'),
  @('RQ3', 'What consumption patterns exist?', 'Three stable archetypes of users.'),
  @('RQ4', 'Which detectors give interpretable results?', 'A 3-of-5 vote of five unsupervised detectors.')
)
for ($i = 0; $i -lt 4; $i++) {
  $x = 48 + ($i % 2) * 442; $y = 200 + [math]::Floor($i / 2) * 140
  Box $s 5 $x $y 422 120 $TINT 0.08 | Out-Null
  T $s $rq[$i][0] ($x + 20) ($y + 16) 60 20 15 $AMBERD $true | Out-Null
  HB $s $rq[$i][1] $rq[$i][2] ($x + 20) ($y + 40) 382 70 16 14 $INK $MUTED | Out-Null
}
Notes $s "[0:45] In one slide: I start from about twenty thousand smart meters, aggregate them into daily series for three cities, forecast each series with N-BEATS, and use the forecast error as the anomaly signal. Five unsupervised detectors vote on each day, and a day is flagged when three agree. That flags between 0.7 and 1.4 percent of days. The four research questions go from how the data is structured, through its temporal behaviour and consumption patterns, to which detectors give results an analyst can act on."

# 4. State of the art
$s = NewSlide
Title $s 'State of the art: classical detectors hold their own'
$fun = @(@('345 records identified', 380), @('≈60 after screening', 320), @('≈30 full texts assessed', 260), @('14 studies included', 200))
for ($i = 0; $i -lt 4; $i++) {
  $w = $fun[$i][1]; $x = 48 + (380 - $w) / 2; $y = 108 + $i * 60; $last = ($i -eq 3)
  $b = Box $s 5 $x $y $w 48 $(if ($last) { $AMBER } else { $NAVY }) 0.15
  $tr = $b.TextFrame.TextRange; $tr.Text = $fun[$i][0]; $tr.Font.Name = $BODY; $tr.Font.Size = 16; $tr.Font.Bold = -1
  $tr.Font.Color.RGB = $(if ($last) { $NAVY } else { $WHITE })
}
T $s 'PRISMA · Scopus, Semantic Scholar, Web of Science' 48 352 380 18 12 $MUTED $false $BODY 2 | Out-Null
$fam = @(
  @('Prediction-based', 'Forecast normal behaviour, flag large residuals. Transformer + K-Means, Autoformer + RF; N-BEATS strong on smart meters.'),
  @('Unsupervised and clustering', 'Isolation Forest, LOF and One-Class SVM beat deep autoencoders (Zangrando et al.).'),
  @('Statistical and hybrid', 'ARIMA intervals, RNNs on household routines; kept where interpretability matters.')
)
for ($i = 0; $i -lt 3; $i++) {
  $y = 108 + $i * 88
  Box $s 5 460 $y 452 78 $TINT 0.1 | Out-Null
  HB $s $fam[$i][0] $fam[$i][1] 478 ($y + 10) 416 62 16 14 | Out-Null
}
Box $s 5 48 390 864 92 $ATINT 0.1 | Out-Null
HB $s 'Gap' 'Most studies work on single meters or appliances. Prediction-based detection on aggregate series, and any study of the GoiEner dataset, are missing.' 68 404 824 70 16 15 $AMBERD $INK | Out-Null
Notes $s "[1:00] I ran a systematic review following PRISMA across Scopus, Semantic Scholar and Web of Science. 345 records went down to 14 studies. They fall into three families. Prediction-based methods forecast normal behaviour and flag large errors. Unsupervised methods find outliers directly; the most thorough comparison, by Zangrando and colleagues, found that Isolation Forest, LOF and One-Class SVM beat deep autoencoders. Statistical methods remain where interpretability matters. Two things shaped my design: simple detectors are competitive, and agreement between methods is more reliable than any single one. The gap: nearly all studies work at single-meter level, and none use the GoiEner data."

# 5. Data
$s = NewSlide
Title $s 'Data: the GoiEner smart meter dataset'
$st = @(@('19,709', 'users kept of 25,559 (at most 5% missing)'), @('Hourly', 'kWh readings, 2014–2022'), @('80.7%', 'household sector (CNAE)'), @('90.8%', 'same tariff (p1–p2)'))
for ($i = 0; $i -lt 4; $i++) {
  $x = 48 + $i * 221
  Box $s 5 $x 110 201 170 $TINT 0.08 | Out-Null
  T $s $st[$i][0] ($x + 18) 134 165 56 40 $NAVY $true $HEAD | Out-Null
  T $s $st[$i][1] ($x + 18) 200 165 60 15 $MUTED | Out-Null
}
Circle $s 'i' 48 318 36 | Out-Null
T $s 'GoiEner energy cooperative, Basque Country and Navarra (Spain), publicly available on Zenodo.' 100 318 812 36 16 $INK $false $BODY 1 3 | Out-Null
Circle $s '!' 48 372 36 | Out-Null
T $s 'About 5,500 users excluded on data quality before any modelling.' 100 372 812 36 16 $INK $false $BODY 1 3 | Out-Null
Circle $s 'C' 48 426 36 | Out-Null
T $s 'COVID-19 splits the period into pre, in and post segments, analysed separately.' 100 426 812 36 16 $INK $false $BODY 1 3 | Out-Null
Notes $s "[0:45] The data comes from GoiEner, an energy cooperative in the Basque Country and Navarra, and is public on Zenodo. It has hourly readings from 2014 to 2022. After quality filtering, keeping users with at most five percent missing data, 19,709 of 25,559 users remain. The population is very homogeneous: 80.7 percent are households and 90.8 percent share the same tariff. Because the period includes COVID-19, I analysed pre, in and post segments separately."

# 6. Methods
$s = NewSlide
Title $s 'Methods: from meters to flagged days'
$steps = @(
  @('Understand', 'STL decomposition per user: seasonality, trend, residual. K-means archetypes.'),
  @('Aggregate', 'Daily series for Vitoria-Gasteiz, Donostia and Pamplona (100+ active users per day).'),
  @('Forecast', '10 models in 5 families. 19 features: 9 calendar, 10 history.'),
  @('Residual', 'Actual minus forecast: how far each day is from what was expected.'),
  @('Vote', 'Z-score, Isolation Forest, LOF, One-Class SVM, K-Means. Flag when 3 of 5 agree.')
)
for ($i = 0; $i -lt 5; $i++) {
  $x = 48 + $i * 177
  Box $s 5 $x 108 156 250 $(if ($i -eq 4) { $ATINT } else { $TINT }) 0.08 | Out-Null
  Circle $s "$($i+1)" ($x + 16) 124 36 | Out-Null
  HB $s $steps[$i][0] $steps[$i][1] ($x + 16) 176 124 170 18 15 | Out-Null
  if ($i -lt 4) { Arrow $s ($x + 160) 227 12 | Out-Null }
}
T $s 'CRISP-DM process · time-based split per city: validation inside COVID, test Aug 2021 – Jun 2022' 48 384 864 40 15 $MUTED | Out-Null
Notes $s "[1:15] The method has five steps. First, I decomposed every user's series with STL into seasonality, trend and residual, and clustered users into archetypes. Second, because single meters are too short and noisy to forecast day by day, I aggregated to the municipality level, keeping cities with at least 100 active users per day: Vitoria-Gasteiz, Donostia and Pamplona. Third, I benchmarked ten forecasting models, from naive baselines to SARIMA, LSTM and N-BEATS, with nineteen engineered features. The split is in time: validation falls inside COVID and the test set is August 2021 to June 2022. Fourth, the residual, actual minus forecast, is the anomaly signal. Fifth, five detectors vote, and a day is flagged only when three agree."

# 7. Results: structure
$s = NewSlide
Title $s 'Results: strong daily rhythm, heavy-tailed residuals'
$st = @(@('0.99', 'median daily seasonal strength, public administration (households 0.46–0.49)'), @('15–16', 'median residual kurtosis: heavy tails in every period'), @('2.2%', 'of readings beyond 3σ, used as the anomaly prior'))
for ($i = 0; $i -lt 3; $i++) {
  $x = 48 + $i * 295
  T $s $st[$i][0] $x 96 274 50 40 $NAVY $true $HEAD | Out-Null
  T $s $st[$i][1] $x 148 274 44 14 $MUTED | Out-Null
}
T $s 'Three consumption archetypes (k-means, 10,015 users)' 48 214 864 22 16 $INK $true | Out-Null
$ar = @(
  @('Type A', '10.7%', 'High regularity and rising trend. Likely institutional or commercial premises.'),
  @('Type B', '79.7%', 'Moderate seasonality, mixed trend. Mainstream residential users.'),
  @('Type C', '9.6%', 'Lowest seasonality, extreme tails (kurtosis 123). Intermittently occupied.')
)
for ($i = 0; $i -lt 3; $i++) {
  $x = 48 + $i * 295
  Box $s 5 $x 246 274 220 $(if ($i -eq 1) { $NAVY } else { $TINT }) 0.08 | Out-Null
  $fc = $(if ($i -eq 1) { $WHITE } else { $INK })
  T $s $ar[$i][0] ($x + 20) 264 234 22 16 $(if ($i -eq 1) { $AMBER } else { $AMBERD }) $true | Out-Null
  T $s $ar[$i][1] ($x + 20) 290 234 56 44 $(if ($i -eq 1) { $WHITE } else { $NAVY }) $true $HEAD | Out-Null
  T $s $ar[$i][2] ($x + 20) 356 234 90 15 $fc | Out-Null
}
Notes $s "[1:00] For the population structure: daily seasonality is moderate for households, around 0.46 to 0.49, and almost perfect for public administration buildings, at 0.99. Trends are close to zero on aggregate. Residuals are heavy-tailed in every period, with kurtosis around 15, and about 2.2 percent of readings fall beyond three standard deviations; I later use that as the prior for the detectors. Clustering gives three stable archetypes: a regular, institutional-like group, the large mainstream residential group at almost 80 percent, and an irregular group that fits intermittently occupied premises such as holiday homes."

# 8. Results: forecasting
$s = NewSlide
Title $s 'Forecasting: N-BEATS v2 is accurate and robust'
T $s 'Bootstrap MAPE, cross-city average (100 seeds, lower is better)' 48 100 480 20 14 $MUTED | Out-Null
$bars = @(@('Random Forest', 4.45), @('N-BEATS v2', 4.62), @('Ridge', 4.96), @('LSTM v2', 6.52))
for ($i = 0; $i -lt 4; $i++) {
  $y = 136 + $i * 58; $hl = ($bars[$i][0] -eq 'N-BEATS v2')
  T $s $bars[$i][0] 48 $y 118 40 16 $(if ($hl) { $NAVY } else { $INK }) $hl $BODY 1 3 | Out-Null
  $w = $bars[$i][1] / 7 * 290
  Box $s 1 172 ($y + 4) $w 32 $(if ($hl) { $AMBER } else { $BAR }) | Out-Null
  T $s ($bars[$i][1].ToString('0.00', [Globalization.CultureInfo]::InvariantCulture) + '%') (180 + $w) $y 70 40 16 $NAVY $true $BODY 1 3 | Out-Null
}
T $s "N-BEATS v2 per city: 3.71–5.20%.`rFor reference: Seasonal Naive 9–12%, SARIMA up to 74.9%." 48 378 480 50 14 $MUTED | Out-Null
Box $s 5 570 100 342 366 $NAVY 0.06 | Out-Null
T $s 'Remove the 10 history features:' 596 124 290 22 16 $WHITE $true | Out-Null
T $s '≤ 0.5 pp' 596 160 290 50 40 $AMBER $true $HEAD | Out-Null
T $s 'change in MAPE for N-BEATS v2' 596 212 290 20 14 $LIGHT | Out-Null
T $s '7–14 pp' 596 248 290 50 40 $WHITE $true $HEAD | Out-Null
T $s 'for Random Forest and Ridge' 596 300 290 20 14 $LIGHT | Out-Null
T $s 'Its accuracy comes from the raw 30-day window, not hand-made lags, so the residual signal stays stable. Chosen as the base forecaster.' 596 344 290 100 14 $WHITE | Out-Null
Notes $s "[1:15] After validating the four best leakage-free models over one hundred random seeds, Random Forest has the lowest average error at 4.45 percent, with N-BEATS very close at 4.62. Seasonal Naive sits at 9 to 12 percent, and SARIMA breaks down on the COVID years. So why N-BEATS? Robustness. When I remove the ten history features, N-BEATS changes by at most half a percentage point, while Random Forest and Ridge lose 7 to 14 points. Feature importance confirms it: those two depend on yesterday's value for about two thirds of their importance, while N-BEATS spreads it over calendar features and its own 30-day window. For anomaly detection I need a stable residual signal, so I traded 0.17 points of accuracy for that."

# 9. Results: anomaly detectors
$s = NewSlide
Title $s 'Anomalies: no detector works alone, the vote does'
T $s 'Share of test days flagged, range across the three cities' 48 100 520 20 14 $MUTED | Out-Null
$det = @(@('K-Means', 26.5, '24–27%'), @('One-Class SVM', 10.5, '8–11%'), @('Isolation Forest', 2.4, '1.1–2.4%'), @('LOF', 2.4, '1.1–2.4%'), @('Rolling z-score', 0.4, '0–0.4%'), @('Ensemble ≥3/5', 1.4, '0.7–1.4%'))
for ($i = 0; $i -lt 6; $i++) {
  $y = 132 + $i * 52; $hl = ($i -eq 5)
  T $s $det[$i][0] 48 $y 130 36 15 $(if ($hl) { $NAVY } else { $INK }) $hl $BODY 1 3 | Out-Null
  $w = [math]::Max(4, $det[$i][1] / 30 * 300)
  Box $s 1 184 ($y + 5) $w 26 $(if ($hl) { $AMBER } else { $BAR }) | Out-Null
  T $s $det[$i][2] (192 + $w) $y 80 36 15 $NAVY $true $BODY 1 3 | Out-Null
}
Box $s 5 600 100 312 366 $TINT 0.06 | Out-Null
T $s 'Vote threshold' 622 118 268 22 16 $NAVY $true | Out-Null
$th = @(@('≥2/5', '5.4–7.5%', 'too many alerts'), @('≥3/5', '0.7–1.4%', 'selected'), @('≥4/5', '0–0.7%', 'too strict: 0 days in Donostia'))
for ($i = 0; $i -lt 3; $i++) {
  $y = 152 + $i * 70
  if ($i -eq 1) { Box $s 5 612 ($y - 6) 288 64 $ATINT 0.12 | Out-Null }
  T $s $th[$i][0] 622 $y 56 24 18 $NAVY $true | Out-Null
  T $s $th[$i][1] 684 $y 120 24 18 $NAVY $true | Out-Null
  T $s $th[$i][2] 622 ($y + 26) 268 20 13 $MUTED | Out-Null
}
T $s 'No labels exist, so evaluation is descriptive: flag rates, agreement between detectors, and match with real events.' 622 372 268 80 14 $INK | Out-Null
Notes $s "[1:00] The five detectors disagree a lot. K-Means flags a quarter of the days and One-Class SVM around ten percent, far too many for an operator. Isolation Forest and LOF flag up to 2.4 percent, close to the 2.2 percent prior. The rolling z-score flags almost nothing. Requiring three of five votes gives 0.7 to 1.4 percent of days, a number an analyst can actually review. Two votes would flag 5 to 8 percent; four votes leaves Donostia with zero. Because there are no labels, I cannot compute precision or recall, so the evaluation is descriptive: rates, agreement, and whether flags line up with real events."

# 10. Results: December 2021 cluster
$s = NewSlide
Title $s 'Flags cluster in December 2021 in all three cities'
$p = $s.Shapes.AddPicture((Join-Path $img 'forecast_residuals.png'), 0, -1, 48, 92); $p.LockAspectRatio = -1; $p.Height = 400
$pts = @(
  @('Same days, different cities', '9 Dec 2021 in Vitoria and Donostia, 20 Dec in Pamplona.'),
  @('Consumption above forecast', 'Consistent with Omicron and new restrictions in the Basque Country and Navarra.'),
  @('Holds at ≥3/5 and ≥4/5', 'Not an artefact of the threshold.'),
  @('Caveat', 'A cold December looks the same; without temperature data the two cannot be separated.')
)
for ($i = 0; $i -lt 4; $i++) {
  HB $s $pts[$i][0] $pts[$i][1] 652 (96 + $i * 100) 260 90 15 14 $(if ($i -eq 3) { $AMBERD } else { $NAVY }) | Out-Null
}
Notes $s "[0:45] This is the most interesting result. The flagged days are not spread at random: they cluster in December 2021 and early January 2022, in all three cities at the same time, mostly with consumption above the forecast. That coincides with the Omicron wave and renewed restrictions in the region, and it holds under a stricter threshold. To be honest about it: a colder than usual December would produce the same pattern, and without temperature data I cannot separate the two explanations."

# 11. Conclusions
$s = NewSlide $NAVY
Title $s 'Conclusions' $WHITE
$cols = @(
  @('Takeaways', @('City-level aggregation makes daily forecasting tractable', 'N-BEATS v2: 3.71–5.20% MAPE, robust to losing features', '3-of-5 vote flags 0.7–1.4% of days, tied to real events')),
  @('Limitations', @('Single-meter faults are invisible at city level', 'No labels, so recall cannot be measured', 'One cooperative, national holidays only, no temperature')),
  @('Future work', @('Drill down from a flagged day to per-meter residuals', 'Temperature as a forecasting input', 'Labelled faults to measure recall', 'Test on the 2022–2024 energy crisis'))
)
for ($i = 0; $i -lt 3; $i++) {
  $x = 48 + $i * 295
  Box $s 5 $x 100 274 276 $NAVY2 0.06 | Out-Null
  T $s $cols[$i][0] ($x + 20) 118 234 24 18 $AMBER $true | Out-Null
  $b = T $s ($cols[$i][1] -join "`r") ($x + 20) 154 234 210 16 $WHITE
  $pf = $b.TextFrame.TextRange.ParagraphFormat; $pf.Bullet.Visible = -1; $pf.Bullet.Character = 8226; $pf.SpaceAfter = 8
  $b.TextFrame.Ruler.Levels(1).FirstMargin = 0; $b.TextFrame.Ruler.Levels(1).LeftMargin = 14
}
T $s 'Thank you · Questions?' 48 420 864 40 26 $AMBER $true $HEAD 2 | Out-Null
Notes $s "[0:40] To conclude: aggregating to city level made daily forecasting reliable, N-BEATS gave a stable residual signal, and the three-of-five vote produced a small, reviewable set of flags tied to real events. The main limitation is that faults on a single meter are invisible at city level, and without labels I cannot measure recall. As next steps, a flagged day can trigger a drill-down to per-meter residuals, temperature can be added as an input, and labelled faults would let us measure what the system misses. Thank you, I am happy to take questions."

# ---------- save + render ----------
if (Test-Path $out) { Remove-Item $out -Force }
$pres.SaveAs($out)
$render = Join-Path $root 'render'
if (Test-Path $render) { Remove-Item $render -Recurse -Force }
New-Item -ItemType Directory $render | Out-Null
for ($k = 1; $k -le $pres.Slides.Count; $k++) { $pres.Slides.Item($k).Export((Join-Path $render ("slide{0:D2}.png" -f $k)), 'PNG', 1280, 720) }
$pres.Close(); $ppt.Quit()
"Saved $out ($script:n slides)"
