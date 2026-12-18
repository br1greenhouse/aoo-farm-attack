# aoo-farm-attack.ps1 v1.0 - PREDATOR (UPD) - BR1GH - repeated attacks on one city (e.g. your own farm) in Age of Z Origins, from a PC using adb.
# Needs only Windows (PowerShell 5.1) and an Android phone with USB debugging. See README.md.
# Usage: double-click Start-AOO-Farm-Attack.bat   (or: powershell -ExecutionPolicy Bypass -File aoo-farm-attack.ps1)
# PREREQUISITE: in the game open the world map, use "Go" with the target X,Y, tap the city > Attack (read the march time), press Back to return to the map. Then start.
# Optional parameters (skip the questions): -Armies 4 -March 20 -Attacks 1 -Minutes 0 -Yes -AcceptRisks
#   -Calibrate      redo the button calibration for this phone
#   -Yes            skip the confirmation prompts (map / screenshot / summary)
#   -AcceptRisks    skip the disclaimer prompt (only if you have already read it)
param(
  [switch]$Calibrate, [switch]$Yes, [switch]$AcceptRisks, [string]$Serial = "",
  [string]$Armies = "", [string]$March = "", [string]$Attacks = "", [string]$Minutes = ""
)
$ErrorActionPreference = 'Stop'
if ($Serial -and $Serial -notmatch '^[\w.:-]{1,64}$') { Write-Host "ERROR: invalid -Serial value: '$Serial'." -ForegroundColor Red; exit 1 }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.Drawing
$Base = $PSScriptRoot
$Pkg = 'com.camelgames.aoz'
$script:LogFile = Join-Path $Base 'aoo-farm-attack.log'
$StopFile = Join-Path $Base 'STOP.txt'

function Say([string]$m, [string]$c = 'White') {
  Write-Host $m -ForegroundColor $c
  try { Add-Content -Path $script:LogFile -Value ("{0:yyyy-MM-dd HH:mm:ss} {1}" -f (Get-Date), $m) } catch {}
}
function Ask([string]$q, $def) {
  $r = Read-Host "$q [$def]"
  if ([string]::IsNullOrWhiteSpace($r)) { return $def }
  return $r.Trim()
}
function Fail([string]$m) {
  # invalid input or unsafe situation: clear message and immediate stop
  Say "" White
  Say "ERROR: $m" Red
  Say "The script is stopping." Red
  exit 1
}
function ToInt([string]$name, [string]$v, [int]$min, [int]$max) {
  $v = "$v".Trim()
  if ($v -notmatch '^\d{1,6}$') { Fail "Invalid ${name}: '$v'. Enter a whole number from $min to $max." }
  $n = [int]$v
  if ($n -lt $min -or $n -gt $max) { Fail "$name out of range: $n. Allowed values: $min to $max." }
  return $n
}
function AskInt([string]$name, [string]$q, [int]$def, [int]$min, [int]$max) {
  return (ToInt $name (Ask $q $def) $min $max)
}

# validate command-line parameters right away (before touching adb or the phone)
if ($Armies -ne "") { $Armies = ToInt "number of armies" $Armies 1 5 }
if ($March -ne "") { $March = ToInt "march time" $March 3 600 }
if ($Attacks -ne "") { $Attacks = ToInt "number of attacks" $Attacks 0 100000 }
if ($Minutes -ne "") { $Minutes = ToInt "maximum duration" $Minutes 0 1440 }

# ---------------------------------------------------------------- banner
$ScriptVersion = '1.2'
function Show-Banner {
  # 5-row block font, ASCII only
  $f = @{
    'P' = '####.', '#...#', '####.', '#....', '#....'
    'R' = '####.', '#...#', '####.', '#..#.', '#...#'
    'E' = '#####', '#....', '####.', '#....', '#####'
    'D' = '####.', '#...#', '#...#', '#...#', '####.'
    'A' = '.###.', '#...#', '#####', '#...#', '#...#'
    'T' = '#####', '..#..', '..#..', '..#..', '..#..'
    'O' = '.###.', '#...#', '#...#', '#...#', '.###.'
    'U' = '#...#', '#...#', '#...#', '#...#', '.###.'
    '(' = '.#', '#.', '#.', '#.', '.#'
    ')' = '#.', '.#', '.#', '.#', '#.'
  }
  function Row([string]$word, [int]$r) { ((($word.ToCharArray() | ForEach-Object { $f["$_"][$r] }) -join ' ') -replace '\.', ' ') }
  $w1 = 'PREDATOR'; $w2 = '(UPD)'
  $width = (Row $w1 0).Length
  Write-Host ""
  foreach ($r in 0..4) { Write-Host ("  " + (Row $w1 $r)) -ForegroundColor Red }
  Write-Host ""
  foreach ($r in 0..4) { $l = Row $w2 $r; Write-Host ("  " + (' ' * [int](($width - $l.Length) / 2)) + $l) -ForegroundColor Yellow }
  $tag = "BR1GH v.$ScriptVersion"
  Write-Host ""
  Write-Host ("  " + (' ' * [math]::Max(0, $width - $tag.Length)) + $tag) -ForegroundColor DarkGray
  Write-Host ""
}

# ---------------------------------------------------------------- disclaimer
function Ask-Yes([string]$msg) {
  # one key: Y = yes, any other key = no
  Write-Host "$msg " -NoNewline -ForegroundColor Cyan
  try { $k = [Console]::ReadKey($true).KeyChar; Write-Host $k } catch { $k = ("" + (Read-Host "(type Y and press Enter)")).Trim() }
  return ("$k" -eq 'y' -or "$k" -eq 'Y')
}
function Pause-Key([string]$msg = "Press any key to continue...") {
  Write-Host ""
  Write-Host $msg -ForegroundColor Cyan -NoNewline
  try { [void][Console]::ReadKey($true) } catch { [void](Read-Host " (press Enter)") }
  Write-Host ""
}
function Show-Disclaimer {
  $lines = @(
    @('Yellow', '================================================================================'),
    @('Yellow', ' IMPORTANT - READ THIS BEFORE USING THE SCRIPT'),
    @('Yellow', '================================================================================'),
    @('White',  ' This is an UNOFFICIAL community tool. It is not made, endorsed or supported by'),
    @('White',  ' the developers or the publisher of the game.'),
    @('White',  ''),
    @('Green',  ' WHAT YOU NEED'),
    @('Green',  '  * A Windows 10/11 PC (this script uses PowerShell, already included in Windows).'),
    @('Green',  '  * An Android phone with the game (Age of Z Origins) installed and logged in.'),
    @('Green',  '  * Developer options > USB debugging turned ON on the phone (Settings > About phone'),
    @('Green',  '    > Software information > tap "Build number" 7 times; then Settings > Developer'),
    @('Green',  '    options > USB debugging). Names vary a little between phone brands.'),
    @('Green',  '  * A USB cable that carries data (not a charge-only one), plugged into the PC. The'),
    @('Green',  '    first time, the phone asks "Allow USB debugging?": check "Always allow" and OK.'),
    @('Green',  '  * The phone unlocked, with the game open on the world map, in portrait. A PIN or'),
    @('Green',  '    pattern lock screen cannot be handled by the script.'),
    @('Green',  '  * Internet only if adb is missing: the script offers to download it from Google.'),
    @('Green',  '  * You must prepare the map yourself: Go to the city X, Y, tap the city > Attack,'),
    @('Green',  '    read the march time, press Back. The script explains this again later.'),
    @('White',  ''),
    @('White',  ' RISKS'),
    @('White',  '  * It automates taps on your phone through adb. Automating a game may violate its'),
    @('White',  '    Terms of Service and can lead to warnings, penalties or a ban of your account.'),
    @('White',  '    That risk is entirely yours.'),
    @('White',  '  * A wrong tap can do real things in the game that may not be reversible: send'),
    @('White',  '    troops to the wrong place, attack the wrong player, spend or lose resources,'),
    @('White',  '    open other pages, or even post a message in a chat. This can happen if the map'),
    @('White',  '    is not centered on the right target, if the screen changes, or if your phone'),
    @('White',  '    layout differs from the one the script was tuned for.'),
    @('White',  '  * Use it only on your own account(s) and only against targets you are allowed'),
    @('White',  '    to attack (for example your own farm). Never use it to harass other players.'),
    @('White',  '  * The software is provided "AS IS", without warranty of any kind. The author is'),
    @('White',  '    not liable for any loss or damage of any kind.'),
    @('White',  ''),
    @('Cyan',   ' SAFETY RULES'),
    @('Cyan',   '  1. FIRST RUN: attack only ONCE (number of attacks = 1). Watch the phone and check'),
    @('Cyan',   '     that the army really leaves toward the right city. Only after you have verified'),
    @('Cyan',   '     that everything works, run long cycles with many attacks.'),
    @('Cyan',   '  2. Do NOT move, drag or zoom the map while the script is running, and do not use'),
    @('Cyan',   '     the phone. The script always taps the same screen spots: if the map moves,'),
    @('Cyan',   '     it will tap the wrong place.'),
    @('Cyan',   '  3. Phone events can break the run: pop-ups, notifications, incoming calls, alarms,'),
    @('Cyan',   '     low-battery warnings, app update prompts. Before starting turn on Do Not Disturb'),
    @('Cyan',   '     and silence alarms. The script checks that the game is in the foreground and'),
    @('Cyan',   '     stops if something covers it, but a pop-up that appears between two checks can'),
    @('Cyan',   '     still receive a stray tap.'),
    @('Cyan',   '  4. Stay close during the first minutes, then check the phone from time to time.'),
    @('Cyan',   ''),
    @('Green',  ' HOW TO STOP THE SCRIPT'),
    @('Green',  '  * NORMAL STOP: click this console window and press the Q key. The script stops'),
    @('Green',  '    within a few seconds, after the action in progress.'),
    @('Green',  '  * Or create an empty file named STOP.txt in the same folder as the script.'),
    @('Green',  '  * EMERGENCY: press Ctrl+C or close this window, or unplug the USB cable. After a'),
    @('Green',  '    hard stop the game may be left on a menu or another page: check the phone.'),
    @('Green',  '  * If a call, pop-up or notification interrupted the run: stop the script, dismiss'),
    @('Green',  '    the interruption, go back to the world map, redo Go and city > Attack > Back, then restart.'),
    @('Yellow', '================================================================================')
  )
  if ($AcceptRisks) { foreach ($l in $lines) { Say $l[1] $l[0] }; Say "Disclaimer accepted with -AcceptRisks."; return }
  # one section per screen: clear the window and wait for a key, so nothing scrolls out of view
  $first = $true
  foreach ($l in $lines) {
    if ($l[1] -match '^ (RISKS|SAFETY RULES|HOW TO STOP THE SCRIPT)\s*$') {
      Pause-Key "Press any key to continue (next section)..."
      try { Clear-Host } catch {}
      Say $lines[0][1] 'Yellow'
    }
    Say $l[1] $l[0]
  }
  Pause-Key "Press any key to continue..."
  if (-not (Ask-Yes "Press Y to accept the risks and continue (any other key cancels):")) { Say "Not accepted. Nothing was done."; exit 0 }
  Say "Disclaimer accepted."
}
try { Clear-Host } catch {}
Show-Banner
if (-not $AcceptRisks) { Pause-Key "Press any key to continue..."; try { Clear-Host } catch {} }
Say "=== AOO - Repeated attacks on one city ===  (BR1GH v.$ScriptVersion)" Cyan
Show-Disclaimer

# ---------------------------------------------------------------- adb
function Find-Adb {
  $c = @("$Base\platform-tools\adb.exe", "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe")
  foreach ($p in $c) { if (Test-Path $p) { return $p } }
  # first real adb.exe found in PATH (PATH may contain several: taking .Source of all of them gave an array and broke "& $AdbExe")
  $g = @(Get-Command adb.exe -CommandType Application -ErrorAction SilentlyContinue | Where-Object { $_.Source -and (Test-Path $_.Source) }) | Select-Object -First 1
  if ($g) { return [string]$g.Source }
  Say "adb not found." Yellow
  if (Ask-Yes "Download the official Android platform-tools from Google (about 7 MB) into '$Base\platform-tools'? Press Y for yes (any other key = no):") {
    $zip = Join-Path $env:TEMP 'platform-tools.zip'
    Invoke-WebRequest 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $zip -UseBasicParsing
    Expand-Archive $zip -DestinationPath $Base -Force
    return "$Base\platform-tools\adb.exe"
  }
  Fail "adb is required. Download it from https://developer.android.com/tools/releases/platform-tools"
}
function Adb {
  # adb warnings on stderr (e.g. "Shell does not have permission to access user 10") are not fatal errors
  $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  try { & $script:AdbExe -s $script:Dev @args 2>$null } finally { $ErrorActionPreference = $prev }
}

function Select-Device {
  while ($true) {
    $lines = @(& $script:AdbExe devices -l | Select-Object -Skip 1 | Where-Object { $_.Trim() })
    $devs = @()
    foreach ($l in $lines) { $p = $l -split '\s+'; $devs += [pscustomobject]@{ Serial = $p[0]; State = $p[1]; Info = ($l -replace '^\S+\s+\S+\s*', '') } }
    $ok = @($devs | Where-Object { $_.State -eq 'device' })
    if ($Serial) { if ($ok.Serial -contains $Serial) { return $Serial } else { Say "Device $Serial is not available." Yellow } }
    elseif ($ok.Count -eq 1) { Say "Device: $($ok[0].Serial) $($ok[0].Info)"; return $ok[0].Serial }
    elseif ($ok.Count -gt 1) {
      for ($i = 0; $i -lt $ok.Count; $i++) { Say "  [$($i + 1)] $($ok[$i].Serial) $($ok[$i].Info)" }
      $n = AskInt "device choice" "Which device should be used?" 1 1 $ok.Count
      return $ok[$n - 1].Serial
    }
    foreach ($d in $devs) { if ($d.State -eq 'unauthorized') { Say "  $($d.Serial): unlock the phone and confirm 'Allow USB debugging' (check 'Always allow')." Yellow } }
    if (-not $devs) { Say "No phone found: plug in the USB cable and enable Developer options > USB debugging." Yellow }
    Pause-Key "Press any key to retry..."
  }
}

# ---------------------------------------------------------------- human-like input
function Rnd { Get-Random -Minimum 0.0001 -Maximum 0.9999 }
function Gauss { [math]::Sqrt(-2 * [math]::Log((Rnd))) * [math]::Cos(2 * [math]::PI * (Rnd)) }
function Sleep-Human([double]$sec, [double]$pct = 25) {
  $f = 1 + ((Get-Random -Minimum -100 -Maximum 101) / 100.0) * $pct / 100
  Start-Sleep -Milliseconds ([int][math]::Max(30, $sec * 1000 * $f))
}
$script:StopReq = $false
function Check-Stop {
  if (Test-Path $StopFile) { Say "STOP.txt found: stopping."; $script:StopReq = $true }
  try { if ([Console]::KeyAvailable -and ([Console]::ReadKey($true).Key -eq 'Q')) { Say "Q pressed: stopping."; $script:StopReq = $true } } catch {}
  return $script:StopReq
}
$script:Keys = 0; $script:LastKey = Get-Date; $script:NextKey = Get-Random -Minimum 15 -Maximum 31
function Keep-Awake {
  # Shift key (keyevent 59) at random intervals (15-30 s): it has no effect on the game, but counts as input,
  # so the game's screensaver / power-saving mode and the Android screen timeout do not start while we wait.
  if (((Get-Date) - $script:LastKey).TotalSeconds -ge $script:NextKey) {
    Adb shell input keyevent 59 | Out-Null; $script:Keys++
    $script:LastKey = Get-Date; $script:NextKey = Get-Random -Minimum 15 -Maximum 31
  }
}
function Rest([double]$sec) {
  # waits, but checks for a stop request twice per second and keeps the phone awake with the Shift key
  $end = (Get-Date).AddMilliseconds($sec * 1000 * (1 + ((Get-Random -Minimum -100 -Maximum 101) / 100.0) * 0.20))
  while ((Get-Date) -lt $end) { if (Check-Stop) { return }; Keep-Awake; Start-Sleep -Milliseconds 500 }
}
$script:LastGameCheck = [datetime]::MinValue
function Tap($pt, [int]$r = 12, [double]$after = 0.5) {
  # safety: never tap if the game is not in the foreground (checked at most every 3 s)
  if (((Get-Date) - $script:LastGameCheck).TotalSeconds -gt 3) {
    if (-not (In-Game)) { throw "The game is not in the foreground (call, pop-up, other app?): tap cancelled so nothing else on the phone is touched." }
    $script:LastGameCheck = Get-Date
  }
  $rr = [math]::Max(2, [int]($r * $script:Sx))
  $dx = [int][math]::Max(-$rr, [math]::Min($rr, (Gauss) * $rr / 2.5))
  $dy = [int][math]::Max(-$rr, [math]::Min($rr, (Gauss) * $rr / 2.5))
  $x = [int]$pt[0] + $dx; $y = [int]$pt[1] + $dy
  $dur = Get-Random -Minimum 45 -Maximum 150
  Adb shell input swipe $x $y $x $y $dur | Out-Null
  Sleep-Human $after 40
}

# ---------------------------------------------------------------- screen
function Snap {
  $rem = "/sdcard/aoo_farm_attack.png"
  Adb shell screencap -p $rem | Out-Null
  Adb pull $rem $script:Png | Out-Null
  $bytes = [IO.File]::ReadAllBytes($script:Png)
  $ms = New-Object IO.MemoryStream(, $bytes)
  return (New-Object Drawing.Bitmap($ms))
}
function Get-Bar($img) {
  $v = @()
  foreach ($fy in 0.953, 0.970, 0.987) {
    foreach ($fx in 0.056, 0.157, 0.278, 0.389, 0.5, 0.611, 0.722, 0.833, 0.926) {
      $p = $img.GetPixel([int]($fx * $img.Width), [int]($fy * $img.Height)); $v += [int](($p.R + $p.G + $p.B) / 3)
    }
  }
  return , $v
}
function Get-State {
  # 'troops' = troop selection screen (green "March" button), 'map' = world map, 'unknown' = anything else
  $img = Snap
  try {
    foreach ($o in @(@(-130, -30), @(120, -30), @(-130, 34), @(120, 34))) {
      $x = [int]($script:P.go[0] + $o[0] * $script:Sx); $y = [int]($script:P.go[1] + $o[1] * $script:Sy)
      $c = $img.GetPixel($x, $y)
      if ($c.G -gt 110 -and $c.G -gt ($c.B + 50) -and $c.R -lt 170) { return 'troops' }
    }
    $sig = Get-Bar $img
    if (-not $script:BarRef) { $script:BarRef = $sig; return 'map' }
    $d = 0; for ($k = 0; $k -lt $sig.Count; $k++) { $d += [math]::Abs($sig[$k] - $script:BarRef[$k]) }; $d = $d / $sig.Count
    if ($d -lt 32) { return 'map' }
    return 'unknown'
  } finally { $img.Dispose() }
}
function Get-AttackPatch {
  # brightness samples (7x7 grid) around the Attack button point: used to see whether the city menu has been drawn there
  $img = Snap
  try {
    $r = [math]::Max(8, [int](45 * $script:Sx)); $v = @()
    foreach ($ix in -3..3) { foreach ($iy in -3..3) {
      $x = [math]::Min($img.Width - 1, [math]::Max(0, [int]($script:P.attack[0] + $ix * $r / 3)))
      $y = [math]::Min($img.Height - 1, [math]::Max(0, [int]($script:P.attack[1] + $iy * $r / 3)))
      $c = $img.GetPixel($x, $y); $v += [int](($c.R + $c.G + $c.B) / 3)
    } }
    return , $v
  } finally { $img.Dispose() }
}
function Wait-CityMenu($base) {
  # the Attack tap must never land on the bare map (it hit a neighbouring building): wait until the area around the button has changed
  for ($k = 0; $k -lt 10; $k++) {
    Sleep-Human 0.5 30
    $cur = Get-AttackPatch; $d = 0
    for ($j = 0; $j -lt $cur.Count; $j++) { $d += [math]::Abs($cur[$j] - $base[$j]) }
    if (($d / $cur.Count) -gt 18) { if ($k -ge 3) { Say ("  (city menu took about {0:N1} s to appear)" -f (($k + 1) * 0.5 + 0.3)) Yellow }; return $true }
  }
  return $false
}
function Get-HeroChecks($img) {
  # the 3 cards at the top of the troop screen (Titan, Empress, aircraft) have a check box in their top-left corner.
  # Checked = green tick (many green pixels); unchecked = dark empty box. Returns $true/$false for each card.
  $res = @()
  foreach ($b in @(@(59, 535), @(397, 535), @(741, 535))) {
    $cx = [int]($b[0] * $img.Width / $RefW); $cy = [int]($b[1] * $img.Height / $RefH)
    $g = 0; $rad = [math]::Max(4, [int](14 * $script:Sx)); $step = [math]::Max(1, [int](2 * $script:Sx))
    for ($dx = -$rad; $dx -le $rad; $dx += $step) { for ($dy = -$rad; $dy -le $rad; $dy += $step) {
      $c = $img.GetPixel($cx + $dx, $cy + $dy)
      if ($c.G -gt 150 -and $c.R -lt 120 -and $c.B -lt 120) { $g++ }
    } }
    $res += ($g -ge 12)
  }
  return , $res
}
function Deselect-Heroes {
  # Before marching: untick Titan, Empress and aircraft (no carrying capacity, and they get tired / lose energy after repeated attacks).
  # Returns 'ok' (all three unticked, verified), 'notroops' (the troop screen is not showing: nothing tapped) or 'fail'.
  $seen = $false
  for ($try = 0; $try -lt 4; $try++) {
    Sleep-Human 0.8
    $img = Snap
    try {
      $isTroops = $false
      foreach ($o in @(@(-130, -30), @(120, -30), @(-130, 34), @(120, 34))) {
        $x = [int]($script:P.go[0] + $o[0] * $script:Sx); $y = [int]($script:P.go[1] + $o[1] * $script:Sy)
        $c = $img.GetPixel($x, $y)
        if ($c.G -gt 110 -and $c.G -gt ($c.B + 50) -and $c.R -lt 170) { $isTroops = $true }
      }
      if (-not $isTroops) { if ($seen) { return 'fail' } else { continue } }
      $seen = $true
      $on = Get-HeroChecks $img
    } finally { $img.Dispose() }
    if (-not ($on[0] -or $on[1] -or $on[2])) { if ($try -gt 0) { Say "  Titan / Empress / aircraft unticked." }; return 'ok' }
    $pts = @(@(59, 535), @(397, 535), @(741, 535))
    for ($k = 0; $k -lt 3; $k++) { if ($on[$k]) { Tap @([int]($pts[$k][0] * $script:Sx), [int]($pts[$k][1] * $script:Sy)) 5 0.7 } }
  }
  if ($seen) { return 'fail' } else { return 'notroops' }
}
function In-Game { return ((Adb shell dumpsys window | Select-String 'mCurrentFocus') -match $Pkg) }
function Wake-Screen {
  # dumpsys prints several mWakefulness lines: join them and test the whole text (testing line by line was always true)
  $w = (Adb shell dumpsys power | Out-String)
  if ($w -notmatch 'mWakefulness=Awake') {
    Adb shell input keyevent KEYCODE_WAKEUP | Out-Null; Start-Sleep 1
    # swipe only if a lock screen is really showing: on the game map a swipe would DRAG THE MAP
    if ((Adb shell dumpsys window | Out-String) -match 'isKeyguardShowing=true') {
      Adb shell input swipe ([int]($script:W * 0.5)) ([int]($script:H * 0.8)) ([int]($script:W * 0.5)) ([int]($script:H * 0.2)) 300 | Out-Null; Start-Sleep 1
    }
  }
}
function Ensure-Map {
  for ($i = 0; $i -lt 5; $i++) {
    Wake-Screen
    if (-not (In-Game)) {
      Say "  The game is not in the foreground: launching it and waiting 45 s." Yellow
      Adb shell monkey -p $Pkg -c android.intent.category.LAUNCHER 1 | Out-Null; Start-Sleep 45; continue
    }
    $s = Get-State
    if ($s -eq 'map') { return $true }
    if ($s -eq 'troops') { Tap $script:P.back 14 1.2; continue }
    Adb shell input keyevent KEYCODE_BACK | Out-Null; Sleep-Human 1.6
  }
  return $false
}

# ---------------------------------------------------------------- profile (button positions)
$RefW = 1080; $RefH = 2340
$RefProfile = @{
  coordbar = @(509, 2021); xfield = @(378, 1114); yfield = @(772, 1114)
  k1 = @(147, 1561); k9 = @(671, 1918); k0 = @(409, 2097); kback = @(933, 1563); kok = @(972, 1247)
  vai = @(540, 1338); city = @(517, 1018); attack = @(713, 841); go = @(880, 2256); back = @(70, 150)
}
$PointNames = 'coordbar', 'xfield', 'yfield', 'k1', 'k9', 'k0', 'kback', 'kok', 'vai', 'city', 'attack', 'go', 'back'

function Get-TouchDevice {
  $cur = $null; $best = $null
  foreach ($l in (Adb shell getevent -lp)) {
    if ($l -match '^add device \d+: (\S+)') { $cur = @{ Node = $Matches[1]; MaxX = 0; MaxY = 0 }; continue }
    if ($cur -and $l -match 'ABS_MT_POSITION_X.*max (\d+)') { $cur.MaxX = [int]$Matches[1] }
    if ($cur -and $l -match 'ABS_MT_POSITION_Y.*max (\d+)') { $cur.MaxY = [int]$Matches[1]; if ($cur.MaxX -gt 0 -and (-not $best -or $cur.MaxX -gt $best.MaxX)) { $best = $cur } }
  }
  return $best
}
function Calibrate {
  Say "`n=== CALIBRATION: once per phone model ===" Cyan
  Say "WARNING: the taps you make on the phone are really executed in the game (including sending an army)." Yellow
  $td = Get-TouchDevice
  if (-not $td) { Fail "Cannot read the touchscreen (getevent). Use a profile from a phone with the same resolution (see README.md)." }
  $out = Join-Path $env:TEMP 'aoo-getevent.txt'
  $proc = Start-Process -FilePath $script:AdbExe -ArgumentList @('-s', $script:Dev, 'shell', 'getevent', '-l', $td.Node) -RedirectStandardOutput $out -NoNewWindow -PassThru
  $script:GeX = 0; $script:GeY = 0
  function Wait-Tap {
    $pos = 0
    if (Test-Path $out) { $pos = (Get-Item $out).Length }
    while ($true) {
      Start-Sleep -Milliseconds 150
      if (-not (Test-Path $out)) { continue }
      $fs = [IO.File]::Open($out, 'Open', 'Read', 'ReadWrite'); $sr = New-Object IO.StreamReader($fs)
      $null = $fs.Seek($pos, 'Begin'); $txt = $sr.ReadToEnd(); $pos = $fs.Position; $sr.Close(); $fs.Close()
      foreach ($line in ($txt -split "`n")) {
        if ($line -match 'ABS_MT_POSITION_X\s+([0-9a-fA-F]+)') { $script:GeX = [Convert]::ToInt32($Matches[1], 16) }
        elseif ($line -match 'ABS_MT_POSITION_Y\s+([0-9a-fA-F]+)') { $script:GeY = [Convert]::ToInt32($Matches[1], 16) }
        elseif ($line -match 'BTN_TOUCH\s+UP' -or $line -match 'ABS_MT_TRACKING_ID\s+ffffffff') {
          return @(([int]($script:GeX * $script:W / ($td.MaxX + 1))), ([int]($script:GeY * $script:H / ($td.MaxY + 1))))
        }
      }
    }
  }
  $steps = @(
    @('coordbar', "On the WORLD MAP tap the coordinates bar at the bottom (X: ... Y: ...)"),
    @('xfield', "Tap the X field of the 'Enter Coordinates' window"),
    @('k1', "Tap the key 1 of the number pad"),
    @('k9', "Tap the key 9"),
    @('k0', "Tap the key 0"),
    @('kback', "Tap the delete (arrow) key of the number pad"),
    @('kok', "Tap the OK / confirm key of the number pad"),
    @('yfield', "Tap the Y field"),
    @(''     , "Tap OK / confirm again"),
    @('vai', "Tap Go (the map centers: type the coordinates of the city you want to attack first!)"),
    @('city', "Tap the CITY to attack (the menu with Scout / Attack / Rally appears)"),
    @('attack', "Tap Attack"),
    @('back', "Tap the BACK arrow at the top left"),
    @(''     , "Tap the city again"),
    @(''     , "Tap Attack again"),
    @('go', "Tap 'March' (an army leaves)")
  )
  $new = @{}
  try {
    foreach ($s in $steps) {
      Say "-> $($s[1])" Cyan
      $pt = Wait-Tap
      if ($s[0]) { $new[$s[0]] = $pt; Say "   ok ($($pt[0]),$($pt[1]))" Green } else { Say "   ok" Green }
    }
  } finally { try { Stop-Process -Id $proc.Id -Force } catch {} }
  $obj = [ordered]@{ width = $script:W; height = $script:H; points = $new }
  $obj | ConvertTo-Json -Depth 4 | Set-Content -Path $script:ProfileFile -Encoding UTF8
  Say "Profile saved to $script:ProfileFile (you can give it to friends with the same phone/resolution)." Green
  return $new
}
function Load-Profile {
  if ((Test-Path $script:ProfileFile) -and -not $Calibrate) {
    $p = @{}
    try {
      $o = Get-Content $script:ProfileFile -Raw | ConvertFrom-Json
      if ([int]$o.width -ne $script:W -or [int]$o.height -ne $script:H) { throw "the profile resolution differs from the phone's" }
      foreach ($n in $PointNames) {
        $a = @($o.points.$n)
        if ($a.Count -ne 2) { throw "point '$n' is missing or invalid" }
        $px = [int]$a[0]; $py = [int]$a[1]
        if ($px -lt 0 -or $px -ge $script:W -or $py -lt 0 -or $py -ge $script:H) { throw "point '$n' is outside the screen ($px,$py)" }
        $p[$n] = @($px, $py)
      }
    } catch { Fail "Profile '$(Split-Path $script:ProfileFile -Leaf)' is not valid ($($_.Exception.Message)). Delete it and run again (or use -Calibrate)." }
    Say "Profile loaded: $(Split-Path $script:ProfileFile -Leaf)"
    return $p
  }
  if (-not $Calibrate) {
    $ratio = ($script:W / $script:H) / ($RefW / $RefH)
    if ([math]::Abs($ratio - 1) -lt 0.02) {
      Say "No profile for $($script:W)x$($script:H), but the proportions match the reference phone (1080x2340): using scaled values." Yellow
      Say "If a tap hits the wrong button, run again with -Calibrate." Yellow
      $p = @{}; foreach ($n in $PointNames) { $p[$n] = @([int]($RefProfile[$n][0] * $script:W / $RefW), [int]($RefProfile[$n][1] * $script:H / $RefH)) }
      return $p
    }
    Say "Screen proportions differ from the reference phone: calibration is needed." Yellow
  }
  return (Calibrate)
}

# ---------------------------------------------------------------- config.txt (tap offsets)
$ConfigFile = Join-Path $Base 'config.txt'
$DefaultConfig = @'
# AOO Farm Attack - settings (optional)
# Lines starting with # are comments. Change only the numbers after the = sign.
#
# The script taps TWO points that depend on the map. In the check screenshot you see them as circles:
#
#   POINT 1 - CITY    (RED circle)    the target city on the map
#   POINT 2 - ATTACK  (GREEN circle)  the "Attack" button of the city menu
#
# Each point has its own offset. Use them if a circle is not exactly on its target
# (different phone, graphics or zoom). 0 = no change.
#
# IMPORTANT: these are SCREEN directions, not the X/Y map coordinates of the game:
#
#   X offset  positive number = move the point to the RIGHT     negative = to the LEFT
#   Y offset  positive number = move the point DOWN             negative = UP
#
#            -Y (up)
#               ^
#   -X (left) <-+-> +X (right)
#               v
#            +Y (down)
#
# Unit: pixels on a 1080 x 2340 screen (the script scales them for other screens).
# The circles are about 90 px wide, so you can use them as a ruler.
# Example: the RED circle is about 50 px ABOVE the city center       -> CityOffsetY=50
# Example: the GREEN circle is about 30 px to the LEFT of the button -> AttackOffsetX=30
# Allowed values: -400 to 400. Typical values: between -100 and 100.
# After changing the file, start the script again and check the circles once more.

# --- POINT 1: CITY (red circle) ---
CityOffsetX=0
CityOffsetY=0

# --- POINT 2: ATTACK button (green circle) ---
AttackOffsetX=0
AttackOffsetY=0
'@
function Load-Config {
  if (-not (Test-Path $ConfigFile)) { Set-Content -Path $ConfigFile -Value $DefaultConfig -Encoding ASCII; Say "Created $ConfigFile (all offsets 0)." }
  $o = @{ CityOffsetX = 0; CityOffsetY = 0; AttackOffsetX = 0; AttackOffsetY = 0 }
  $n = 0
  foreach ($line in (Get-Content $ConfigFile)) {
    $n++; $s = "$line".Trim()
    if ($s -eq '' -or $s.StartsWith('#')) { continue }
    if ($s -notmatch '^(CityOffsetX|CityOffsetY|AttackOffsetX|AttackOffsetY)\s*=\s*(-?\d{1,4})$') { Fail "config.txt line ${n}: '$s' is not valid. Allowed lines: CityOffsetX=, CityOffsetY=, AttackOffsetX=, AttackOffsetY= followed by a whole number from -400 to 400." }
    $v = [int]$Matches[2]
    if ($v -lt -400 -or $v -gt 400) { Fail "config.txt line ${n}: $($Matches[1]) = $v is out of range (allowed -400 to 400)." }
    $o[$Matches[1]] = $v
  }
  return $o
}
function Apply-Offsets {
  $cfg = Load-Config
  $script:Off = @{ city = @($cfg.CityOffsetX, $cfg.CityOffsetY); attack = @($cfg.AttackOffsetX, $cfg.AttackOffsetY) }
  foreach ($k in 'city', 'attack') {
    $ox = $script:Off[$k][0]; $oy = $script:Off[$k][1]
    if ($ox -eq 0 -and $oy -eq 0) { continue }
    $nx = [int]($script:P[$k][0] + $ox * $script:Sx); $ny = [int]($script:P[$k][1] + $oy * $script:Sy)
    if ($nx -lt 0 -or $nx -ge $script:W -or $ny -lt 0 -or $ny -ge $script:H) { Fail "The offsets in config.txt move the $k point outside the screen." }
    $script:P[$k] = @($nx, $ny)
    Say "config.txt: $k point moved by X=$ox (+ = right), Y=$oy (+ = down)." Yellow
  }
}

# ---------------------------------------------------------------- startup
$script:AdbExe = @(Find-Adb) | Where-Object { $_ -is [string] -and $_ -match 'adb(\.exe)?$' } | Select-Object -Last 1
if (-not $script:AdbExe -or -not (Test-Path $script:AdbExe)) { Fail "Could not locate adb.exe (found: '$script:AdbExe'). Put the Android platform-tools folder next to the script (folder 'platform-tools') or install adb and add it to PATH." }
Say "adb: $script:AdbExe"
$script:Dev = Select-Device
$script:Png = Join-Path $env:TEMP ("aoo-farm-attack-" + ($script:Dev -replace '[^\w]', '_') + ".png")
$sz = (Adb shell wm size | Select-String 'size:') | Select-Object -Last 1
if ($sz -notmatch '(\d+)x(\d+)') { Fail "Cannot read the screen resolution from the phone." }
$script:W = [int]$Matches[1]; $script:H = [int]$Matches[2]
if ($script:W -lt 480 -or $script:H -lt 800 -or $script:W -gt 4000 -or $script:H -gt 8000) { Fail "Unusual screen resolution: $($script:W)x$($script:H)." }
if ($script:W -gt $script:H) { $t = $script:W; $script:W = $script:H; $script:H = $t }
$script:Sx = $script:W / $RefW; $script:Sy = $script:H / $RefH
Say "Screen: $($script:W)x$($script:H)"
$script:ProfileFile = Join-Path $Base "profile-$($script:W)x$($script:H).json"
if (-not (Adb shell pm list packages | Select-String $Pkg)) { Fail "The game ($Pkg) does not seem to be installed on this phone." }
$script:P = Load-Profile
Apply-Offsets

# keep the screen on from now on (also while you answer the questions) and restore your own setting at exit
$script:OrigStay = ("" + (Adb shell settings get global stay_on_while_plugged_in)).Trim()
if ($script:OrigStay -notmatch '^\d+$') { $script:OrigStay = '0' }
# keep the PC awake while the script runs: no sleep, no screensaver, no display off (otherwise the script freezes until you unlock the PC)
try {
  Add-Type -Namespace AooWin -Name Power -MemberDefinition '[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);'
  # ES_CONTINUOUS (0x80000000) | ES_SYSTEM_REQUIRED (0x1) | ES_DISPLAY_REQUIRED (0x2): lasts until the script ends or we clear it
  $null = [AooWin.Power]::SetThreadExecutionState([uint32]2147483651)
  Say "PC kept awake while the script runs (no sleep / screensaver)."
} catch { Say "Could not block the PC screensaver/sleep: change the Windows power settings by hand ($($_.Exception.Message))." Yellow }
function Restore-PcSleep { try { $null = [AooWin.Power]::SetThreadExecutionState([uint32]2147483648) } catch {} }
function Restore-Stay { Adb shell settings put global stay_on_while_plugged_in $script:OrigStay | Out-Null }
Adb shell svc power stayon true | Out-Null
$null = Register-EngineEvent -SourceIdentifier PowerShell.Exiting -MessageData @{ Adb = $script:AdbExe; Dev = $script:Dev; Orig = $script:OrigStay } -Action {
  & $Event.MessageData.Adb -s $Event.MessageData.Dev shell settings put global stay_on_while_plugged_in $Event.MessageData.Orig 2>$null | Out-Null
}
Wake-Screen
$script:BarRef = $null

function Start-Game {
  Wake-Screen
  if (-not (In-Game)) {
    Say "The game is not in the foreground: bringing it up and waiting 20 s." Yellow
    Adb shell monkey -p $Pkg -c android.intent.category.LAUNCHER 1 | Out-Null; Start-Sleep 20
    if (-not (In-Game)) { Fail "Cannot bring the game to the foreground." }
  }
}
function Show-Crosshair([string[]]$Only = @('city', 'attack')) {
  # draws where the script will tap (city = red, Attack = green) on a fresh screenshot so the user can verify it
  $img = Snap
  try {
    $g = [Drawing.Graphics]::FromImage($img)
    $items = @(@('city', "1 CITY TAP (offset $($script:Off['city'][0]),$($script:Off['city'][1]))", [Drawing.Color]::Red), @('attack', "2 ATTACK TAP (offset $($script:Off['attack'][0]),$($script:Off['attack'][1]))", [Drawing.Color]::Lime))
    foreach ($it in $items) {
      if ($Only -notcontains $it[0]) { continue }
      $pt = $script:P[$it[0]]; $pen = New-Object Drawing.Pen($it[2], [math]::Max(4, [int](6 * $script:Sx)))
      $r = [int](45 * $script:Sx)
      $g.DrawEllipse($pen, $pt[0] - $r, $pt[1] - $r, 2 * $r, 2 * $r)
      $g.DrawLine($pen, $pt[0] - 2 * $r, $pt[1], $pt[0] + 2 * $r, $pt[1]); $g.DrawLine($pen, $pt[0], $pt[1] - 2 * $r, $pt[0], $pt[1] + 2 * $r)
      $f = New-Object Drawing.Font('Arial', [single](28 * $script:Sx), [Drawing.FontStyle]::Bold)
      $g.DrawString($it[1], $f, (New-Object Drawing.SolidBrush($it[2])), [single]($pt[0] + 2.2 * $r), [single]($pt[1] - $r))
    }
    $g.Dispose()
    $out = Join-Path $env:TEMP 'aoo-farm-attack-check.png'
    $img.Save($out, [Drawing.Imaging.ImageFormat]::Png)
    Start-Process $out
  } finally { $img.Dispose() }
}
function Confirm-Map {
  # the game resumes on its last page (chat, city, ...): nothing is tapped until the user confirms the map
  if ($Yes) { return }
  Say "PREREQUISITE (do it in the game before continuing):" Cyan
  Say "  1. Open the WORLD MAP. Use the coordinates bar > type X and Y of the target > Go." Cyan
  Say "  2. Tap the city > Attack. Read the march time on the troop screen (you will need it)." Cyan
  Say "  3. Press the BACK arrow (top left) to return to the map. Do not press March." Cyan
  Say "  4. Do not drag the map afterwards. The script does NOT move the map." Cyan
  if (-not (Ask-Yes "When you are back on the map with the city centered press Y to continue (any other key cancels):")) { Say "Cancelled. Nothing was tapped."; exit 0 }
}
Start-Game
Confirm-Map
if ($Armies -eq "") { $Armies = AskInt "number of armies" "How many armies should be kept out at the same time? (1-5; the game allows only as many as you have unlocked)" 4 1 5 }
$Armies = ToInt "number of armies" $Armies 1 5
if ($March -eq "") { $March = AskInt "march time" "March time in seconds (shown on the troop screen before 'March', e.g. 00:20 = 20)" 20 3 600 }
$March = ToInt "march time" $March 3 600
if ($Attacks -eq "") { $Attacks = AskInt "number of attacks" "How many attacks in total? FIRST RUN: use 1. (0 = no limit, runs until you press Q)" 1 0 100000 }
$Attacks = ToInt "number of attacks" $Attacks 0 100000
if ($Minutes -eq "") { $Minutes = AskInt "maximum duration" "Maximum duration in minutes? (0 = no limit)" 0 0 1440 }
$Minutes = ToInt "maximum duration" $Minutes 0 1440
if (-not $Yes) {
  Say "`nSummary: city prepared on the map | $Armies armies | march ${March}s | attacks: $(if ($Attacks) { $Attacks } else { 'no limit' }) | max duration: $(if ($Minutes) { "$Minutes min" } else { 'none' })"
  if ($Attacks -ne 1) { Say "Reminder: if this is your FIRST run, cancel and start again with 1 attack to verify that everything works." Yellow }
  if (-not (Ask-Yes "Press Y to start (any other key cancels):")) { Say "Cancelled. Nothing was tapped."; exit 0 }
}

Remove-Item $StopFile -ErrorAction SilentlyContinue
$I = (2 * $March + 4) / $Armies            # theoretical interval between two launches
$Imin = 5.0; $Imax = 2 * $March + 10
$noMenu = 0; $sent = 0; $noTroops = 0; $recov = 0; $okRun = 0; $failRec = 0
$t0 = Get-Date
try {
  Say "Do not touch the phone or move the map. To stop: click this window and press Q (or create STOP.txt)." Cyan
  if ((Get-State) -ne 'map') { Fail "I do not recognize the world map (bottom bar looks different). Fix the screen and run again." }
  $img = Snap; $script:BarRef = Get-Bar $img; $img.Dispose()
  $menuOpen = $false
  if (-not $Yes) {
    Show-Crosshair @('city')
    Say "A screenshot just opened with a RED circle: POINT 1, where the script will tap the CITY (it already includes CityOffset from config.txt)." Cyan
    if (-not (Ask-Yes "If the RED circle is ON the target city press Y (any other key cancels):")) { Say "Cancelled. Nothing was tapped."; exit 0 }
    Say "Tapping the city once to open its menu..." Cyan
    Tap $script:P.city 20 1.5
    Show-Crosshair @('attack')
    Say "A second screenshot opened with a GREEN circle: POINT 2, where the script will tap ATTACK (it already includes AttackOffset from config.txt)." Cyan
    if (-not (Ask-Yes "If the GREEN circle is ON the Attack button of the city menu press Y (any other key cancels):")) { Say "Cancelled. No attack was sent. The city menu may still be open on the phone."; exit 0 }
    $menuOpen = $true
  }
  Say "Initial interval: $([math]::Round($I,1)) s (adjusts itself). Starting." Green
  while ($true) {
    if (Check-Stop) { break }
    if ($Attacks -gt 0 -and $sent -ge $Attacks) { Say "Reached $Attacks attacks."; break }
    if ($Minutes -gt 0 -and ((Get-Date) - $t0).TotalMinutes -ge $Minutes) { Say "Reached $Minutes minutes."; break }
    $ti = Get-Date
    if ($menuOpen) { $menuOpen = $false }
    else {
      $base = Get-AttackPatch
      Tap $script:P.city 20 0.3
      if (-not (Wait-CityMenu $base)) {
        Say "  City menu did not appear: not tapping Attack, trying again." Yellow
        $noMenu++
        if ($noMenu -ge 4) { Say "City menu missing 4 times in a row: stopping. Check the phone." Red; break }
        if ((Get-State) -ne 'map') { if (-not (Ensure-Map)) { Say "Cannot get back to the map: stopping. Check the phone." Red; break } }
        Rest 3; continue
      }
      $noMenu = 0
    }
    Tap $script:P.attack 15 0.9
    $hd = Deselect-Heroes
    if ($hd -eq 'fail') {
      Say "  Could not untick Titan / Empress / aircraft: NOT marching. Going back and stopping. Check the phone." Red
      Tap $script:P.back 14 1; Ensure-Map | Out-Null; break
    }
    if ($hd -eq 'ok') { Tap $script:P.go 20 0.8; $s = Get-State } else { $s = 'unknown' }
    if ($s -eq 'unknown') { Start-Sleep 1.5; $s = Get-State }
    if ($s -eq 'map') { $sent++; $okRun++; $failRec = 0
      Say ("[{0}] sent  (t={1:N0}s, interval {2:N1}s)" -f $sent, ((Get-Date) - $t0).TotalSeconds, $I)
      if ($okRun -ge 15) { $I = [math]::Max($Imin, $I * 0.97); $okRun = 0 }
    }
    elseif ($s -eq 'troops') {
      $noTroops++; $okRun = 0; $I = [math]::Min($Imax, $I * 1.12)
      Say ("  no free troops: waiting, interval is now {0:N1}s" -f $I) Yellow
      Tap $script:P.back 14 1; Sleep-Human 2.5
      if ((Get-State) -ne 'map') { if (-not (Ensure-Map)) { $failRec++ } }
    }
    else {
      Say "  Unexpected page (pop-up, call, notification?): trying to get back to the map." Yellow
      $recov++; $okRun = 0
      Ensure-Map | Out-Null
      Say "  Stopping for safety: I cannot know whether the map is still centered on the city. Check the phone, redo Go and city > Attack > Back, and restart." Red
      $failRec = 2
    }
    if ($failRec -ge 2) { Say "Cannot get back to the map: stopping. Check the phone." Red; break }
    $rest = $I - ((Get-Date) - $ti).TotalSeconds
    if ($rest -gt 0) { Rest $rest }
    if ($script:StopReq) { break }
  }
} catch {
  Say "" White
  Say "STOPPED BECAUSE OF A PROBLEM: $($_.Exception.Message)" Red
  Say "Typical causes: incoming call, pop-up, notification, another app on top, USB cable unplugged." Red
  Say "Check the phone, dismiss whatever is in the way, go back to the world map, redo Go and city > Attack > Back, and restart the script." Red
} finally {
  Restore-Stay; Restore-PcSleep
  $mins = ((Get-Date) - $t0).TotalMinutes
  Say ("`nDONE. Attacks sent: {0} | no free troops: {1} | recoveries from unexpected pages: {2} | duration: {3:N1} min | keep-awake keys: {4}" -f $sent, $noTroops, $recov, $mins, $script:Keys) Cyan
  if ($Attacks -eq 1 -and $sent -ge 1) { Say "Test run finished: check on the phone that the army left toward the right city. If so, run again with more attacks." Green }
  Say "To know whether the city still has resources use Scout in the game: the script does not check." Yellow
}
