# VIctory Controls - mouse and keyboard layout editor for VIctory (VICTORY_KBM=1)
#
# Edits the keybinds file VIctory reads at game start: VICTORY_KBM_BINDS if set,
# otherwise %LOCALAPPDATA%\victory\keybinds.txt. Profiles live in
# %LOCALAPPDATA%\victory\keybind-profiles\.
#
#   -SelfTest           check the presets and the file format, no window
#   -Screenshot x.png   render the window to a png and exit (-Tab drive for the driving page)
#   -PrintPreview x.png render the A4 key sheet to a png and exit
param([switch]$SelfTest, [string]$Screenshot = '', [string]$PrintPreview = '', [ValidateSet('foot', 'drive', 'cheats')][string]$Tab = 'foot')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$Inv = [Globalization.CultureInfo]::InvariantCulture

$VictoryDir = Join-Path $env:LOCALAPPDATA 'victory'
$BindsFile = if ($env:VICTORY_KBM_BINDS) { $env:VICTORY_KBM_BINDS } else { Join-Path $VictoryDir 'keybinds.txt' }
$ProfileDir = Join-Path $VictoryDir 'keybind-profiles'

# ---------------------------------------------------------------- keys and pad targets (as kbm.rs)
$KeyAlias = @{ MOUSE1 = 'LMB'; MOUSE2 = 'RMB'; MOUSE3 = 'MMB'; MOUSE4 = 'MB4'; MOUSE5 = 'MB5'; BACKSPACE = 'BACK'
    RETURN = 'ENTER'; CAPSLOCK = 'CAPS'; ESCAPE = 'ESC'; SHIFT = 'LSHIFT'; CTRL = 'LCTRL'; ALT = 'LALT' }
$NamedKeys = 'LMB RMB MMB MB4 MB5 BACK TAB ENTER CAPS ESC SPACE PAGEUP PAGEDOWN END HOME LEFT UP RIGHT DOWN INSERT DELETE LSHIFT RSHIFT LCTRL RCTRL LALT RALT' -split ' '
function ConvertTo-KeyName([string]$k) {
    $n = $k.Trim().ToUpperInvariant()
    if ($KeyAlias.ContainsKey($n)) { $n = $KeyAlias[$n] }
    if ($NamedKeys -contains $n) { return $n }
    if ($n -match '^[A-Z0-9]$') { return $n }
    if ($n -match '^F(\d{1,2})$' -and [int]$Matches[1] -ge 2 -and [int]$Matches[1] -le 12) { return $n }
    $null
}
$Targets = 'A B X Y LB RB LT RT L3 R3 MENU VIEW DUP DDOWN DLEFT DRIGHT LS_UP LS_DOWN LS_LEFT LS_RIGHT RS_UP RS_DOWN RS_LEFT RS_RIGHT SPIN' -split ' '
$TargetAlias = @{ SPIN_CW = 'SPIN';LS = 'L3'; RS = 'R3'; START = 'MENU'; SELECT = 'VIEW'; DPAD_UP = 'DUP'; DPAD_DOWN = 'DDOWN'; DPAD_LEFT = 'DLEFT'; DPAD_RIGHT = 'DRIGHT' }
function ConvertTo-TargetName([string]$t) {
    $n = $t.Trim().ToUpperInvariant()
    if ($TargetAlias.ContainsKey($n)) { $n = $TargetAlias[$n] }
    if ($Targets -contains $n) { $n } else { $null }
}
$KeyLabel = @{ LMB = 'Mouse L'; RMB = 'Mouse R'; MMB = 'Mouse M'; MB4 = 'Mouse 4'; MB5 = 'Mouse 5'; BACK = 'Backspace'
    TAB = 'Tab'; ENTER = 'Enter'; ESC = 'Esc'; SPACE = 'Space'; PAGEUP = 'Page Up'; PAGEDOWN = 'Page Dn'; END = 'End'
    HOME = 'Home'; LEFT = '←'; UP = '↑'; RIGHT = '→'; DOWN = '↓'; INSERT = 'Insert'; DELETE = 'Delete'
    LSHIFT = 'L Shift'; RSHIFT = 'R Shift'; LCTRL = 'L Ctrl'; RCTRL = 'R Ctrl'; LALT = 'L Alt'; RALT = 'R Alt' }
function Get-KeyLabel([string]$k) { if ($KeyLabel.ContainsKey($k)) { $KeyLabel[$k] } else { $k } }

# A WPF key to the file's name; '!' marks keys the layer keeps for itself.
function Get-WpfKeyName($key) {
    $n = $key.ToString()
    if ($n -match '^[A-Z]$') { return $n }
    if ($n -match '^D(\d)$') { return $Matches[1] }
    if ($n -eq 'F1') { return '!F1' }
    if ($n -match '^F(\d+)$') { if ([int]$Matches[1] -le 12) { return $n } else { return $null } }
    $map = @{ Space = 'SPACE'; Tab = 'TAB'; Return = 'ENTER'; Enter = 'ENTER'; Back = 'BACK'; Escape = 'ESC'
        LeftShift = 'LSHIFT'; RightShift = 'RSHIFT'; LeftCtrl = 'LCTRL'; RightCtrl = 'RCTRL'; LeftAlt = 'LALT'; RightAlt = 'RALT'
        Up = 'UP'; Down = 'DOWN'; Left = 'LEFT'; Right = 'RIGHT'; Insert = 'INSERT'; Delete = 'DELETE'; Home = 'HOME'; End = 'END'
        PageUp = 'PAGEUP'; Prior = 'PAGEUP'; PageDown = 'PAGEDOWN'; Next = 'PAGEDOWN'; Capital = '!CAPS'; CapsLock = '!CAPS'
        LWin = '!WIN'; RWin = '!WIN' }
    if ($map.ContainsKey($n)) { $map[$n] } else { $null }
}

# ---------------------------------------------------------------- what each pad button does
# Group | target | name (in the GTA titles on VIctory). The generic names are for other titles.
$Rows = @{
    foot  = @(
        'Movement|LS_UP|Walk forward', 'Movement|LS_DOWN|Walk backward', 'Movement|LS_LEFT|Walk left', 'Movement|LS_RIGHT|Walk right',
        'Movement|A|Sprint  ·  select in menus', 'Movement|X|Jump  ·  climb', 'Movement|L3|Crouch  ·  stealth',
        'Combat|LT|Aim', 'Combat|RT|Shoot', 'Combat|B|Melee  ·  back in menus', 'Combat|RB|Take cover', 'Combat|LB|Weapon wheel',
        'Actions|Y|Enter vehicle  ·  interact', 'Actions|SPIN|Hotwire (hold: both sticks sweep up)', 'Actions|R3|Look behind', 'Actions|VIEW|Map', 'Actions|MENU|Pause menu',
        'D-pad|DUP|Phone', 'D-pad|DDOWN|D-pad down', 'D-pad|DLEFT|D-pad left', 'D-pad|DRIGHT|D-pad right',
        'Camera with keys (optional)|RS_UP|Look up', 'Camera with keys (optional)|RS_DOWN|Look down',
        'Camera with keys (optional)|RS_LEFT|Look left', 'Camera with keys (optional)|RS_RIGHT|Look right')
    drive = @(
        'Driving|RT|Accelerate', 'Driving|LT|Brake  ·  reverse', 'Driving|LS_LEFT|Steer left', 'Driving|LS_RIGHT|Steer right',
        'Driving|RB|Handbrake', 'Driving|LS_UP|Lean forward (bikes)', 'Driving|LS_DOWN|Lean back (bikes)',
        'Vehicle|Y|Exit vehicle', 'Vehicle|SPIN|Hotwire (hold: both sticks sweep up)','Vehicle|LB|Aim  ·  drive-by', 'Vehicle|A|A button', 'Vehicle|X|X button', 'Vehicle|B|B button',
        'Vehicle|L3|Horn', 'Vehicle|R3|Look behind',
        'Menus|VIEW|Map', 'Menus|MENU|Pause menu',
        'D-pad|DUP|Phone', 'D-pad|DDOWN|D-pad down', 'D-pad|DLEFT|D-pad left  ·  radio', 'D-pad|DRIGHT|D-pad right  ·  radio',
        'Camera with keys (optional)|RS_UP|Look up', 'Camera with keys (optional)|RS_DOWN|Look down',
        'Camera with keys (optional)|RS_LEFT|Look left', 'Camera with keys (optional)|RS_RIGHT|Look right')
}
foreach ($t in 'foot', 'drive') {
    $Rows[$t] = @($Rows[$t] | ForEach-Object { $p = $_ -split '\|'; [pscustomobject]@{ Group = $p[0]; T = $p[1]; Name = $p[2] } })
}
$Generic = @{ A = 'A button'; B = 'B button'; X = 'X button'; Y = 'Y button'; LB = 'Left bumper'; RB = 'Right bumper'
    LT = 'Left trigger'; RT = 'Right trigger'; L3 = 'Left stick click'; R3 = 'Right stick click'; MENU = 'Menu button'
    VIEW = 'View button'; DUP = 'D-pad up'; DDOWN = 'D-pad down'; DLEFT = 'D-pad left'; DRIGHT = 'D-pad right'
    LS_UP = 'Left stick up'; LS_DOWN = 'Left stick down'; LS_LEFT = 'Left stick left'; LS_RIGHT = 'Left stick right'
    RS_UP = 'Right stick up'; RS_DOWN = 'Right stick down'; RS_LEFT = 'Right stick left'; RS_RIGHT = 'Right stick right'
    SPIN = 'Both sticks sweep up (hotwire)' }
# Chip: text, background, text colour.
$Chip = @{ A = 'A', '#5DBB3F', '#0B1A06'; B = 'B', '#E5484D', '#FFFFFF'; X = 'X', '#3D8EF0', '#FFFFFF'; Y = 'Y', '#F5C518', '#1A1400'
    LB = 'LB', '#2B303C', '#DDE1EA'; RB = 'RB', '#2B303C', '#DDE1EA'; LT = 'LT', '#2B303C', '#DDE1EA'; RT = 'RT', '#2B303C', '#DDE1EA'
    L3 = 'L3', '#2B303C', '#DDE1EA'; R3 = 'R3', '#2B303C', '#DDE1EA'; MENU = '☰', '#2B303C', '#DDE1EA'; VIEW = '⧉', '#2B303C', '#DDE1EA'
    DUP = '✚ ↑', '#262A35', '#B8BECC'; DDOWN = '✚ ↓', '#262A35', '#B8BECC'; DLEFT = '✚ ←', '#262A35', '#B8BECC'; DRIGHT = '✚ →', '#262A35', '#B8BECC'
    LS_UP = 'L ↑', '#1F2A3A', '#9CC3FF'; LS_DOWN = 'L ↓', '#1F2A3A', '#9CC3FF'; LS_LEFT = 'L ←', '#1F2A3A', '#9CC3FF'; LS_RIGHT = 'L →', '#1F2A3A', '#9CC3FF'
    RS_UP = 'R ↑', '#2E2238', '#E2A8FF'; RS_DOWN = 'R ↓', '#2E2238', '#E2A8FF'; RS_LEFT = 'R ←', '#2E2238', '#E2A8FF'; RS_RIGHT = 'R →', '#2E2238', '#E2A8FF'
    SPIN = 'L+R ⟳', '#3A2A14', '#FFC37A' }

# ---------------------------------------------------------------- layouts
# "KEY=TARGET; KEY=T1+T2"
$Menus = 'ESC=MENU; ENTER=A; BACK=B; UP=DUP; DOWN=DDOWN; LEFT=DLEFT; RIGHT=DRIGHT'
$Wasd = 'W=LS_UP; S=LS_DOWN; A=LS_LEFT; D=LS_RIGHT'
$Steer = 'W=RT; S=LT; A=LS_LEFT; D=LS_RIGHT'
# The layer's own layout (kbm.rs default_binds): what a deleted line falls back to.
$Defaults = @{
    foot  = "$Menus; M=VIEW; F=Y; E=Y; C=R3; TAB=LB; G=SPIN; $Wasd; RMB=LT; LMB=RT; LSHIFT=A; SPACE=X; Q=RB; R=B; LCTRL=L3"
    drive = "$Menus; M=VIEW; F=Y; E=Y; C=R3; TAB=LB; G=SPIN; $Steer; SPACE=RB; LSHIFT=A; LMB=RB; RMB=LB; Q=X; R=B; LCTRL=L3"
}
$Presets = @(
    [pscustomobject]@{ Name = 'VIctory default'; Sub = 'The built-in layout, made for GTA VI'; C1 = '#FF5E8A'; C2 = '#FFB347'
        foot = $Defaults.foot; drive = $Defaults.drive }
    [pscustomobject]@{ Name = 'GTA V style'; Sub = 'Shift sprint · F car · Q cover · E context · P map'; C1 = '#3DDC84'; C2 = '#138A52'
        foot = "$Menus; P=VIEW; $Wasd; LMB=RT; RMB=LT; LSHIFT=A; SPACE=X; F=Y; E=DRIGHT; Q=RB; R=B; TAB=LB; C=R3; LCTRL=L3"
        drive = "$Menus; P=VIEW; $Steer; SPACE=RB; E=L3; H=DRIGHT; F=Y; LMB=RB; RMB=LB; C=R3; TAB=LB; LSHIFT=A; X=X; R=B" }
    [pscustomobject]@{ Name = 'GTA IV style'; Sub = 'Shift sprint · F car · Q cover · C crouch · H horn'; C1 = '#A9B6C8'; C2 = '#4C5A6E'
        foot = "$Menus; M=VIEW; $Wasd; LMB=RT; RMB=LT; LSHIFT=A; SPACE=X; F=Y; Q=RB; R=B; E=DRIGHT; C=L3; MMB=R3; TAB=LB"
        drive = "$Menus; M=VIEW; $Steer; SPACE=RB; H=L3; F=Y; C=R3; LMB=RB; RMB=LB; LSHIFT=A; TAB=LB; E=DRIGHT; R=B" }
    [pscustomobject]@{ Name = 'Vice City style'; Sub = 'Space sprint · Shift jump · Ctrl fires · Q/E look in cars'; C1 = '#FF4FD8'; C2 = '#22D3EE'
        foot = "$Menus; M=VIEW; $Wasd; LMB=RT; LCTRL=RT; RMB=LT; SPACE=A; LSHIFT=X; F=Y; Q=LB; E=LB; TAB=LB; C=R3; R=B; Z=L3; X=RB"
        drive = "$Menus; M=VIEW; $Steer; SPACE=RB; LMB=RB; LCTRL=RB; RMB=LB; Q=RS_LEFT; E=RS_RIGHT; C=R3; H=L3; F=Y; LSHIFT=A; R=B; TAB=LB" }
    [pscustomobject]@{ Name = 'GTA III style'; Sub = 'Arrows move too · Ctrl fires · d-pad on 1-4'; C1 = '#F5C518'; C2 = '#E8542A'
        foot = 'ESC=MENU; ENTER=A; BACK=B; 1=DUP; 2=DDOWN; 3=DLEFT; 4=DRIGHT; M=VIEW; W=LS_UP; UP=LS_UP; S=LS_DOWN; DOWN=LS_DOWN; A=LS_LEFT; LEFT=LS_LEFT; D=LS_RIGHT; RIGHT=LS_RIGHT; LMB=RT; LCTRL=RT; RMB=LT; SPACE=A; LSHIFT=X; F=Y; Q=LB; E=LB; C=R3; R=B; Z=L3; X=RB'
        drive = 'ESC=MENU; ENTER=A; BACK=B; 1=DUP; 2=DDOWN; 3=DLEFT; 4=DRIGHT; M=VIEW; W=RT; UP=RT; S=LT; DOWN=LT; A=LS_LEFT; LEFT=LS_LEFT; D=LS_RIGHT; RIGHT=LS_RIGHT; SPACE=RB; LMB=RB; LCTRL=RB; RMB=LB; Q=RS_LEFT; E=RS_RIGHT; C=R3; H=L3; F=Y; LSHIFT=A; R=B; TAB=LB' }
)
# Every preset hotwires on G (none of them uses G otherwise).
foreach ($p in $Presets) { foreach ($t in 'foot', 'drive') { if ($p.$t -notmatch '(^|; )G=') { $p.$t += '; G=SPIN' } } }

# ---------------------------------------------------------------- cheats (macro keys)
# GTA VI on Xbox: phone up (d-pad up), hold LB + RB, type the d-pad code. Codes as published by Pure Xbox
# (Nov 2026); they work only after the story is finished and each cheat is unlocked, and turn off saving.
# Seq: U D L R. Sure = $false: listed by one site only.
$CheatStart = 'DUP 900ms hold:LB+RB 300ms'
$CheatEnd = '300ms release'
$Cheats = @(
    ,@('Vehicles', 'Boomazoom', 'LURDLLUL', '5 shopping challenges', $true)
    ,@('Vehicles', 'MTL Pumper', 'LURDLRRU', 'Find the MTL Pumper (Progress menu)', $true)
    ,@('Vehicles', 'HVY Bulldozer', 'LURDLRRD', 'Find the HVY Bulldozer (Progress menu)', $true)
    ,@('Vehicles', 'Airboat', 'LURDLDUR', '5 survival challenges', $false)
    ,@('Vehicles', 'Progen Emerus', 'LURDLRUR', 'All vehicle challenges', $false)
    ,@('Vehicles', 'P-996 Lazer', 'LURDLUUD', 'All challenges', $false)
    ,@('Weapons', 'Max Ammo', 'DURDLLUUDL', '25 bronze shooting range medals', $true)
    ,@('Weapons', 'Infinite Ammo', 'DURDLLUDDD', '25 silver shooting range medals', $true)
    ,@('Weapons', 'No Reload', 'DURDLLUDDU', '25 gold shooting range medals', $true)
    ,@('Weapons', 'Exploding Balls', 'DULLRDDUR', 'Hit 20 enemies with explosives', $true)
    ,@('Player', 'Body Armor', 'DULUUUUUDD', '100 workouts', $true)
    ,@('Player', 'Unlimited Focus', 'DUUDUDUDUR', 'Finish the story', $true)
    ,@('Player', 'Attack Force', 'DULLRDDUD', '100 melee takedowns', $true)
    ,@('Player', 'Vehicle Force', 'DULLRDLUD', 'Run over 25 enemies', $true)
    ,@('Player', 'Drunk', 'ULRUULRULR', 'Spend $2,500 on alcohol', $true)
    ,@('World', '$250,000', 'URDLULDR', 'Make $250,000 fencing goods', $true)
    ,@('World', 'Cycle Weather', 'DRUDRUR', 'Reveal the whole map', $true)
    ,@('World', 'Raise Heat Level', 'LDRDUDU', 'Lose a 3-star wanted level 25 times', $true)
    ,@('World', 'Raise Wanted Level', 'LDRDURU', 'Lose a 3-star wanted level 50 times', $true)
    ,@('World', 'Cataclysm', 'DDURRULLRR', "Find Martha's Vamos (Progress menu)", $false)
    ,@('World', 'Dark Mirror', 'DDURRULLRL', 'Make $500,000 selling vehicles', $true)
    ,@('World', 'Dollhouse', 'DDURRULLDR', '8 hours with your partner', $true)
    ,@('World', 'Faded Glory', 'DDURRULLLR', 'Rob 50 stores with your partner', $true)
) | ForEach-Object { [pscustomobject]@{ Group = $_[0]; Name = $_[1]; Seq = $_[2]; Unlock = $_[3]; Sure = $_[4] } }
$SuggestedCheatKeys = [ordered]@{ F5 = 'Boomazoom'; F6 = 'MTL Pumper'; F7 = 'HVY Bulldozer'; F8 = 'Body Armor'
    F9 = 'Max Ammo'; F10 = 'Infinite Ammo'; F11 = '$250,000'; F12 = 'Cycle Weather' }
$DirStep = @{ U = 'DUP'; D = 'DDOWN'; L = 'DLEFT'; R = 'DRIGHT' }
$DirArrow = @{ U = '↑'; D = '↓'; L = '←'; R = '→' }
function Get-CheatSpec($c) { "$CheatStart " + (($c.Seq.ToCharArray() | ForEach-Object { $DirStep[[string]$_] }) -join ' ') + " $CheatEnd" }
function Get-CheatArrows($c) { ($c.Seq.ToCharArray() | ForEach-Object { $DirArrow[[string]$_] }) -join ' ' }
function ConvertTo-MacroSpec([string]$s) { (($s.Trim() -split '[\s,]+') | Where-Object { $_ } | ForEach-Object { $_.ToUpperInvariant() -replace '^HOLD:', 'hold:' -replace '^RELEASE$', 'release' -replace '^(\d+)MS$', '$1ms' }) -join ' ' }
function Test-MacroSpec([string]$s) {
    foreach ($tok in ($s.Trim() -split '[\s,]+' | Where-Object { $_ })) {
        $t = $tok.ToUpperInvariant()
        if ($t -match '^\d+MS$' -or $t -eq 'RELEASE') { continue }
        $t = $t -replace '^HOLD:', ''
        foreach ($b in $t -split '\+') { if ((ConvertTo-TargetName $b) -notin 'A B X Y LB RB L3 R3 MENU VIEW DUP DDOWN DLEFT DRIGHT'.Split(' ')) { return $false } }
    }
    $true
}
function Get-MacroName([string]$spec) {
    foreach ($c in $Cheats) { if ((Get-CheatSpec $c) -eq $spec) { return $c.Name } }
    'Custom macro'
}

function New-List { , (New-Object 'Collections.Generic.List[string]') }
function New-Table([string]$spec) {
    $t = [ordered]@{}
    foreach ($part in $spec -split ';') {
        if (-not $part.Trim()) { continue }
        $k, $v = $part -split '=', 2
        $l = New-List; foreach ($x in $v -split '\+') { $l.Add($x.Trim().ToUpperInvariant()) }
        $t[$k.Trim().ToUpperInvariant()] = $l
    }
    $t
}
function Copy-Table($src) { $t = [ordered]@{}; foreach ($k in $src.Keys) { $l = New-List; $l.AddRange($src[$k]); $t[$k] = $l }; $t }
function New-Tuning { @{ sens = 1.0; deadzone = 0.20; curve = 0.6; smooth_ms = 30.0; invert_y = $false; macro_tap_ms = 150.0; macro_gap_ms = 150.0; spin_ms = 2000.0; spin_deg = 220.0 } }
function Set-Tuning($tu, [string]$name, [string]$value) {
    $v = $value.Trim(); $num = 0.0
    $isNum = [double]::TryParse($v, [Globalization.NumberStyles]::Float, $Inv, [ref]$num)
    switch ($name.Trim().ToLowerInvariant()) {
        { $_ -in 'sens', 'sensitivity' } { if ($isNum) { $tu.sens = [math]::Min(20.0, [math]::Max(0.01, [double]$num)) }; return $isNum }
        'deadzone' { if ($isNum) { $tu.deadzone = [math]::Min(0.9, [math]::Max(0.0, [double]$num)) }; return $isNum }
        'curve' { if ($isNum) { $tu.curve = [math]::Min(3.0, [math]::Max(0.1, [double]$num)) }; return $isNum }
        { $_ -in 'smooth_ms', 'smooth' } { if ($isNum) { $tu.smooth_ms = [math]::Min(500.0, [math]::Max(0.0, [double]$num)) }; return $isNum }
        'invert_y' { $tu.invert_y = $v -in '1', 'true', 'yes', 'on'; return $true }
        'macro_tap_ms' { if ($isNum) { $tu.macro_tap_ms = [math]::Min(2000.0, [math]::Max(16.0, [double]$num)) }; return $isNum }
        'macro_gap_ms' { if ($isNum) { $tu.macro_gap_ms = [math]::Min(2000.0, [math]::Max(16.0, [double]$num)) }; return $isNum }
        'spin_ms' { if ($isNum) { $tu.spin_ms = [math]::Min(5000.0, [math]::Max(100.0, [double]$num)) }; return $isNum }
        'spin_deg' { if ($isNum) { $tu.spin_deg = [math]::Min(360.0, [math]::Max(10.0, [double]$num)) }; return $isNum }
    }
    $false
}
# Read a keybinds file over the defaults, like kbm.rs parse().
function Read-Binds([string]$path) {
    $r = @{ foot = (New-Table $Defaults.foot); drive = (New-Table $Defaults.drive); tuning = (New-Tuning); bad = @(); macros = [ordered]@{} }
    if (-not (Test-Path -LiteralPath $path)) { return $r }
    foreach ($raw in [IO.File]::ReadAllLines($path)) {
        $line = ($raw -split '#', 2)[0].Trim()
        if (-not $line) { continue }
        $eq = $line.IndexOf('='); if ($eq -lt 0) { $r.bad += $raw; continue }
        $left = $line.Substring(0, $eq).Trim(); $right = $line.Substring($eq + 1).Trim()
        $dot = $left.IndexOf('.')
        if ($dot -lt 0) { if (-not (Set-Tuning $r.tuning $left $right)) { $r.bad += $raw }; continue }
        $tname = $left.Substring(0, $dot).Trim().ToLowerInvariant()
        if ($tname -notin 'foot', 'drive', 'macro') { $r.bad += $raw; continue }
        $key = ConvertTo-KeyName $left.Substring($dot + 1)
        if (-not $key) { $r.bad += $raw; continue }
        if ($tname -eq 'macro') {
            if ($r.macros.Contains($key)) { $r.macros.Remove($key) }
            if (-not $right) { continue }
            if (Test-MacroSpec $right) { $r.macros[$key] = ConvertTo-MacroSpec $right } else { $r.bad += $raw }
            continue
        }
        $tbl = $r[$tname]
        if ($tbl.Contains($key)) { $tbl.Remove($key) }
        if (-not $right) { continue }
        $l = New-List
        foreach ($x in $right -split '\+') { $tt = ConvertTo-TargetName $x; if ($tt) { $l.Add($tt) } else { $r.bad += $raw } }
        if ($l.Count) { $tbl[$key] = $l }
    }
    $r
}
function Format-Number([double]$v) { $v.ToString('0.###', $Inv) }
function Format-Binds($state, $tuning, $macros) {
    $o = New-Object Text.StringBuilder
    $w = { param($s) [void]$o.AppendLine($s) }
    & $w '# Mouse and keyboard for VIctory (VICTORY_KBM=1). Written by VIctory Controls;'
    & $w '# you can also edit it by hand. The game reads it when it starts.'
    & $w '#'
    & $w '#   Caps Lock OFF = on foot (foot.* lines)     Caps Lock ON = driving (drive.* lines)'
    & $w '#'
    & $w '# Keys: A-Z 0-9 F2-F12 SPACE TAB ENTER BACK ESC LSHIFT RSHIFT LCTRL RCTRL LALT RALT UP DOWN LEFT RIGHT'
    & $w '#       LMB RMB MMB MB4 MB5 (mouse buttons) INSERT DELETE HOME END PAGEUP PAGEDOWN'
    & $w '# Pad:  A B X Y LB RB LT RT L3 R3 MENU VIEW DUP DDOWN DLEFT DRIGHT'
    & $w '#       LS_UP LS_DOWN LS_LEFT LS_RIGHT RS_UP RS_DOWN RS_LEFT RS_RIGHT    two at once: LB + RB'
    & $w '#       SPIN: hotwire, held: both sticks sweep half a circle, bottom to top, towards each other'
    & $w '#       A key left empty (foot.R =) does nothing; a key not listed keeps the built-in binding.'
    & $w ''
    & $w '# ---- mouse feel ----'
    & $w ('sens = ' + (Format-Number $tuning.sens))
    & $w ('deadzone = ' + (Format-Number $tuning.deadzone))
    & $w ('curve = ' + (Format-Number $tuning.curve))
    & $w ('smooth_ms = ' + (Format-Number $tuning.smooth_ms))
    & $w ('invert_y = ' + $(if ($tuning.invert_y) { '1' } else { '0' }))
    & $w ('spin_ms = ' + (Format-Number $tuning.spin_ms) + '                # the hotwire sweep, bottom to top')
    & $w ('spin_deg = ' + (Format-Number $tuning.spin_deg) + '               # how far round the hotwire sweep goes, from straight down (180 = straight up)')
    foreach ($tab in 'foot', 'drive') {
        & $w ''
        & $w $(if ($tab -eq 'foot') { '# ---- on foot (Caps Lock off) ----' } else { '# ---- driving (Caps Lock on) ----' })
        $tbl = $state[$tab]; $order = @{}; $names = @{}; $i = 0
        foreach ($r in $Rows[$tab]) { $order[$r.T] = $i++; $names[$r.T] = $r.Name -replace '\s+·\s+', ' / ' }
        $keys = @($tbl.Keys | Where-Object { $tbl[$_].Count }) |
            Sort-Object { ($tbl[$_] | ForEach-Object { $order[$_] } | Measure-Object -Minimum).Minimum }, { $_ }
        foreach ($k in $keys) {
            $ts = @($tbl[$k] | Sort-Object { $order[$_] })
            & $w (("$tab.$k = " + ($ts -join ' + ')).PadRight(28) + '# ' + (($ts | ForEach-Object { $names[$_] }) -join ' + '))
        }
        $off = @((New-Table $Defaults[$tab]).Keys | Where-Object { -not ($tbl.Contains($_) -and $tbl[$_].Count) })
        if ($off) {
            & $w '# built-in keys this layout leaves free:'
            foreach ($k in $off) { & $w "$tab.$k =" }
        }
    }
    & $w ''
    & $w '# ---- macro keys: one key plays a pad sequence (both tables) ----'
    & $w '# Each button is pressed for macro_tap_ms, then let go for macro_gap_ms. 900ms waits;'
    & $w '# hold:LB+RB keeps buttons down until release.'
    & $w ('macro_tap_ms = ' + (Format-Number $tuning.macro_tap_ms))
    & $w ('macro_gap_ms = ' + (Format-Number $tuning.macro_gap_ms))
    if ($macros) { foreach ($k in $macros.Keys) { & $w ("macro.$k = $($macros[$k])".PadRight(28) + '  # ' + (Get-MacroName $macros[$k])) } }
    $o.ToString()
}
function Get-Signature($tbl) {
    (@($tbl.Keys | Where-Object { $tbl[$_].Count } | Sort-Object | ForEach-Object { "$_=" + ((@($tbl[$_]) | Sort-Object) -join '+') })) -join ';'
}

# ---------------------------------------------------------------- self test
if ($SelfTest) {
    $fail = 0
    foreach ($p in $Presets) {
        foreach ($tab in 'foot', 'drive') {
            $t = New-Table $p.$tab
            foreach ($k in $t.Keys) {
                if ((ConvertTo-KeyName $k) -ne $k) { "FAIL $($p.Name) $tab key $k"; $fail++ }
                foreach ($x in $t[$k]) { if ((ConvertTo-TargetName $x) -ne $x) { "FAIL $($p.Name) $tab target $x"; $fail++ } }
            }
            foreach ($must in 'ESC', 'ENTER') { if (-not $t.Contains($must)) { "FAIL $($p.Name) $tab has no $must"; $fail++ } }
        }
        $st = @{ foot = (New-Table $p.foot); drive = (New-Table $p.drive) }
        $tu = New-Tuning; $tu.sens = 1.35; $tu.invert_y = $true
        $tmp = [IO.Path]::GetTempFileName()
        $mac = [ordered]@{ F5 = (Get-CheatSpec $Cheats[0]); F6 = 'A 500ms hold:LB+RB DUP release' }
        [IO.File]::WriteAllText($tmp, (Format-Binds $st $tu $mac), (New-Object Text.UTF8Encoding $false))
        $back = Read-Binds $tmp; Remove-Item $tmp
        if (($back.macros.Keys -join ',') -ne 'F5,F6' -or $back.macros.F5 -ne $mac.F5 -or $back.macros.F6 -ne $mac.F6) { "FAIL macro round trip $($p.Name)"; $fail++ }
        foreach ($tab in 'foot', 'drive') {
            if ((Get-Signature $back[$tab]) -ne (Get-Signature $st[$tab])) { "FAIL round trip $($p.Name) $tab"; $fail++ }
        }
        if ($back.bad.Count) { "FAIL $($p.Name): lines not understood: $($back.bad -join ' | ')"; $fail++ }
        if ($back.tuning.sens -ne 1.35 -or -not $back.tuning.invert_y) { "FAIL tuning round trip $($p.Name)"; $fail++ }
    }
    foreach ($c in $Cheats) {
        if ($c.Seq -notmatch '^[UDLR]{6,12}$' -or -not (Test-MacroSpec (Get-CheatSpec $c))) { "FAIL cheat $($c.Name)"; $fail++ }
    }
    foreach ($n in $SuggestedCheatKeys.Values) { if ($n -notin $Cheats.Name) { "FAIL suggested $n"; $fail++ } }
    if (@($Cheats | ForEach-Object Seq | Sort-Object -Unique).Count -ne $Cheats.Count) { 'FAIL two cheats share a code'; $fail++ }
    foreach ($tab in 'foot', 'drive') {
        $seen = @($Rows[$tab] | ForEach-Object T | Sort-Object -Unique)
        if ($seen.Count -ne $Targets.Count) { "FAIL $tab rows cover $($seen.Count) of $($Targets.Count) targets"; $fail++ }
    }
    if (Test-Path $BindsFile) { $cur = Read-Binds $BindsFile; "current file: $BindsFile, $($cur.bad.Count) lines not understood" }
    if ($fail) { "SELF TEST: $fail failures"; exit 1 } else { "SELF TEST: ok ($($Presets.Count) presets)"; exit 0 }
}

# ---------------------------------------------------------------- window
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="VIctory Controls" Width="1280" Height="820" MinWidth="1060" MinHeight="660"
        Background="#0D0F15" Foreground="#E8EAF0" FontFamily="Segoe UI" FontSize="13"
        WindowStartupLocation="CenterScreen" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <LinearGradientBrush x:Key="Accent" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#FF5E8A" Offset="0"/><GradientStop Color="#FF9F43" Offset="1"/>
    </LinearGradientBrush>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="#151821"/><Setter Property="BorderBrush" Value="#222633"/>
      <Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="14"/><Setter Property="Padding" Value="16"/>
    </Style>
    <Style x:Key="Caption" TargetType="TextBlock">
      <Setter Property="FontSize" Value="11"/><Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Foreground" Value="#7D8394"/><Setter Property="Margin" Value="2,0,0,10"/>
    </Style>
    <Style x:Key="Flat" TargetType="Button">
      <Setter Property="Background" Value="#222632"/><Setter Property="Foreground" Value="#E8EAF0"/>
      <Setter Property="Padding" Value="16,9"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.82"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="AccentBtn" TargetType="Button" BasedOn="{StaticResource Flat}">
      <Setter Property="Background" Value="{StaticResource Accent}"/><Setter Property="Foreground" Value="#1A0B10"/>
      <Setter Property="Padding" Value="22,10"/><Setter Property="FontSize" Value="14"/>
    </Style>
    <Style x:Key="Seg" TargetType="Button" BasedOn="{StaticResource Flat}">
      <Setter Property="Background" Value="Transparent"/><Setter Property="Padding" Value="20,8"/>
    </Style>
    <Style x:Key="KeyCap" TargetType="Button">
      <Setter Property="Foreground" Value="#F2F3F7"/><Setter Property="Background" Value="#242835"/>
      <Setter Property="BorderBrush" Value="#0B0D12"/><Setter Property="MinWidth" Value="78"/><Setter Property="Height" Value="34"/>
      <Setter Property="Margin" Value="6,0,0,0"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                  BorderThickness="1,1,1,3" CornerRadius="7" Padding="12,0">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
            <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="BorderThickness" Value="1,2,1,1"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Foreground" Value="#C9CDD8"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <StackPanel Orientation="Horizontal" Background="Transparent">
            <Border x:Name="track" Width="38" Height="22" CornerRadius="11" Background="#2A2F3B">
              <Ellipse x:Name="knob" Width="16" Height="16" Fill="#C9CDD8" HorizontalAlignment="Left" Margin="3,0,0,0"/>
            </Border>
            <ContentPresenter Margin="10,0,0,0" VerticalAlignment="Center"/>
          </StackPanel>
          <ControlTemplate.Triggers>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="track" Property="Background" Value="#FF5E8A"/>
              <Setter TargetName="knob" Property="HorizontalAlignment" Value="Right"/>
              <Setter TargetName="knob" Property="Margin" Value="0,0,3,0"/>
              <Setter TargetName="knob" Property="Fill" Value="White"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/><Setter Property="MinWidth" Value="8"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ScrollBar">
          <Track x:Name="PART_Track" IsDirectionReversed="True">
            <Track.Thumb><Thumb><Thumb.Template><ControlTemplate>
              <Border CornerRadius="4" Background="#343948"/>
            </ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
          </Track>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="TextBox">
      <Setter Property="Background" Value="#0D0F15"/><Setter Property="Foreground" Value="#E8EAF0"/>
      <Setter Property="BorderBrush" Value="#2A2F3B"/><Setter Property="Padding" Value="8,6"/><Setter Property="CaretBrush" Value="#FF5E8A"/>
    </Style>
    <Style TargetType="Slider">
      <Setter Property="Margin" Value="0,2,0,10"/><Setter Property="IsSnapToTickEnabled" Value="True"/>
    </Style>
  </Window.Resources>

  <Grid Margin="22,18,22,18">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <Grid.ColumnDefinitions><ColumnDefinition Width="290"/><ColumnDefinition Width="*"/><ColumnDefinition Width="310"/></Grid.ColumnDefinitions>

    <!-- header -->
    <StackPanel Grid.ColumnSpan="2" Orientation="Horizontal" Margin="0,0,0,16">
      <Border Width="44" Height="44" CornerRadius="12" Background="{StaticResource Accent}" Margin="0,0,14,0">
        <TextBlock Text="&#x2328;" FontSize="24" Foreground="#1A0B10" HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
      <StackPanel VerticalAlignment="Center">
        <TextBlock FontSize="24" FontWeight="Bold"><Run Text="VIctory "/><Run Text="Controls" Foreground="#FF7A7A"/></TextBlock>
        <TextBlock Text="Mouse and keyboard for Xbox games on VIctory" Foreground="#8A90A0" FontSize="12.5"/>
      </StackPanel>
    </StackPanel>
    <Border x:Name="CapsPill" Grid.Column="2" HorizontalAlignment="Right" VerticalAlignment="Center" CornerRadius="16"
            Padding="14,7" Background="#1A1E28" BorderBrush="#2A2F3B" BorderThickness="1" Margin="0,0,0,16">
      <StackPanel Orientation="Horizontal">
        <Ellipse x:Name="CapsDot" Width="9" Height="9" Fill="#5A6070" Margin="0,0,9,0" VerticalAlignment="Center"/>
        <TextBlock x:Name="CapsText" Text="Caps Lock off  ·  on-foot keys" Foreground="#C9CDD8" FontSize="12"/>
      </StackPanel>
    </Border>

    <!-- left: presets and profiles -->
    <DockPanel Grid.Row="1" Margin="0,0,16,0">
      <Border DockPanel.Dock="Bottom" Style="{StaticResource Card}" Margin="0,14,0,0">
        <StackPanel>
          <TextBlock Text="MY PROFILES  ·  for other games too" Style="{StaticResource Caption}"/>
          <DockPanel Margin="0,0,0,8">
            <Button x:Name="SaveProfileBtn" DockPanel.Dock="Right" Content="Save" Style="{StaticResource Flat}" Padding="14,6" Margin="8,0,0,0"/>
            <TextBox x:Name="ProfileName" ToolTip="Name for the current layout, e.g. the game it is for"/>
          </DockPanel>
          <ListBox x:Name="ProfileList" Height="62" Background="Transparent" BorderThickness="0" Foreground="#E8EAF0"
                   ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
          <StackPanel Orientation="Horizontal" Margin="0,8,0,0">
            <Button x:Name="LoadProfileBtn" Content="Load" Style="{StaticResource Flat}" Padding="14,6"/>
            <Button x:Name="DeleteProfileBtn" Content="Delete" Style="{StaticResource Flat}" Padding="14,6" Margin="8,0,0,0"/>
          </StackPanel>
        </StackPanel>
      </Border>
      <Border Style="{StaticResource Card}">
        <DockPanel>
          <TextBlock DockPanel.Dock="Top" Text="PRESETS" Style="{StaticResource Caption}"/>
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
            <StackPanel x:Name="PresetPanel"/>
          </ScrollViewer>
        </DockPanel>
      </Border>
    </DockPanel>

    <!-- middle: the bindings -->
    <Border Grid.Row="1" Grid.Column="1" Style="{StaticResource Card}" Padding="16,14,8,14">
      <DockPanel>
        <DockPanel DockPanel.Dock="Top" Margin="0,0,8,12">
          <Border CornerRadius="11" Background="#0D0F15" Padding="3" DockPanel.Dock="Left">
            <StackPanel Orientation="Horizontal">
              <Button x:Name="FootTab" Content="&#x1F6B6;  On foot" Style="{StaticResource Seg}"/>
              <Button x:Name="DriveTab" Content="&#x1F697;  Driving  (Caps Lock on)" Style="{StaticResource Seg}"/>
              <Button x:Name="CheatTab" Content="&#x2605;  Cheats" Style="{StaticResource Seg}"/>
            </StackPanel>
          </Border>
          <CheckBox x:Name="GenericNames" Content="Xbox button names" Style="{StaticResource Switch}"
                    HorizontalAlignment="Right" VerticalAlignment="Center"
                    ToolTip="Name rows by pad button instead of GTA action, for other games"/>
        </DockPanel>
        <TextBlock DockPanel.Dock="Top" Foreground="#7D8394" FontSize="12" Margin="2,0,0,10"
                   TextWrapping="Wrap" Text="Click a key, then press the new key or mouse button.  Right-click a key to remove it.  + adds another key."/>
        <ScrollViewer x:Name="RowsScroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
          <StackPanel x:Name="RowsPanel" Margin="0,0,10,0"/>
        </ScrollViewer>
      </DockPanel>
    </Border>

    <!-- right: mouse feel -->
    <StackPanel Grid.Row="1" Grid.Column="2" Margin="16,0,0,0">
      <Border Style="{StaticResource Card}">
        <StackPanel>
          <TextBlock Text="MOUSE FEEL" Style="{StaticResource Caption}"/>
          <DockPanel><TextBlock x:Name="SensVal" DockPanel.Dock="Right" FontWeight="SemiBold"/><TextBlock Text="Sensitivity" Foreground="#C9CDD8"/></DockPanel>
          <Slider x:Name="SensSlider" Minimum="0.2" Maximum="5" TickFrequency="0.05"/>
          <DockPanel><TextBlock x:Name="DeadVal" DockPanel.Dock="Right" FontWeight="SemiBold"/><TextBlock Text="Dead zone jump" Foreground="#C9CDD8"/></DockPanel>
          <Slider x:Name="DeadSlider" Minimum="0" Maximum="0.5" TickFrequency="0.01"/>
          <DockPanel><TextBlock x:Name="CurveVal" DockPanel.Dock="Right" FontWeight="SemiBold"/><TextBlock Text="Response curve" Foreground="#C9CDD8"/></DockPanel>
          <Slider x:Name="CurveSlider" Minimum="0.2" Maximum="2" TickFrequency="0.05"/>
          <DockPanel><TextBlock x:Name="SmoothVal" DockPanel.Dock="Right" FontWeight="SemiBold"/><TextBlock Text="Smoothing" Foreground="#C9CDD8"/></DockPanel>
          <Slider x:Name="SmoothSlider" Minimum="0" Maximum="120" TickFrequency="5"/>
          <Border Background="#0D0F15" CornerRadius="10" Padding="10,10,10,6" Margin="0,2,0,12">
            <StackPanel>
              <Canvas x:Name="CurveCanvas" Width="252" Height="110" ClipToBounds="True"/>
              <DockPanel Margin="0,5,0,0">
                <TextBlock Text="mouse speed &#x2192;" DockPanel.Dock="Right" Foreground="#5F6577" FontSize="11"/>
                <TextBlock Text="camera turn speed" Foreground="#5F6577" FontSize="11"/>
              </DockPanel>
            </StackPanel>
          </Border>
          <CheckBox x:Name="InvertY" Content="Invert mouse Y" Style="{StaticResource Switch}"/>
        </StackPanel>
      </Border>
      <Border Style="{StaticResource Card}" Margin="0,14,0,0">
        <StackPanel>
          <TextBlock Text="GOOD TO KNOW" Style="{StaticResource Caption}"/>
          <TextBlock TextWrapping="Wrap" Foreground="#AEB3C0" FontSize="12" LineHeight="18">
            <Run Text="Caps Lock" Foreground="#FFFFFF" FontWeight="SemiBold"/><Run Text=" in game: on = driving keys, off = on foot."/>
            <LineBreak/>
            <Run Text="F1" Foreground="#FFFFFF" FontWeight="SemiBold"/><Run Text=" stays VIctory's menu. New keys apply at the next game start."/>
            <LineBreak/>
            <Run Text="Presets" Foreground="#FFFFFF" FontWeight="SemiBold"/><Run Text=" copy the PC games' key spots; the game only sees a controller."/>
          </TextBlock>
        </StackPanel>
      </Border>
    </StackPanel>

    <!-- bottom bar -->
    <DockPanel Grid.Row="2" Grid.ColumnSpan="3" Margin="0,16,0,0">
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
        <Button x:Name="DefaultsBtn" Content="Built-in defaults" Style="{StaticResource Flat}" Margin="0,0,8,0"/>
        <Button x:Name="UndoBtn" Content="Undo changes" Style="{StaticResource Flat}" Margin="0,0,8,0"/>
        <Button x:Name="OpenBtn" Content="Open file" Style="{StaticResource Flat}" Margin="0,0,8,0"/>
        <Button x:Name="PrintBtn" Content="&#x1F5A8;  Print sheet" Style="{StaticResource Flat}" Margin="0,0,14,0"
                ToolTip="Print an A4 page with every key, its controller button and what it does"/>
        <Button x:Name="SaveBtn" Content="Save &amp; apply" Style="{StaticResource AccentBtn}"/>
      </StackPanel>
      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
        <Ellipse x:Name="StatusDot" Width="8" Height="8" Fill="#5DBB3F" Margin="2,0,10,0"/>
        <TextBlock x:Name="StatusText" Foreground="#AEB3C0" TextTrimming="CharacterEllipsis"/>
      </StackPanel>
    </DockPanel>
  </Grid>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
foreach ($ic in (Join-Path $PSScriptRoot 'icon.ico'), (Join-Path $PSScriptRoot 'victory-controls.ico')) {
    if (Test-Path $ic) { try { $win.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$ic) } catch { }; break }
}
$ui = @{}
foreach ($n in $xaml.SelectNodes('//*[@*[local-name()="Name"]]')) { $nm = $n.GetAttribute('x:Name'); if ($nm) { $ui[$nm] = $win.FindName($nm) } }

$bc = New-Object Windows.Media.BrushConverter
function Get-Brush([string]$hex) { $bc.ConvertFromString($hex) }
function New-Gradient([string]$a, [string]$b, [double]$angle = 90) {
    New-Object Windows.Media.LinearGradientBrush ([Windows.Media.ColorConverter]::ConvertFromString($a)), ([Windows.Media.ColorConverter]::ConvertFromString($b)), $angle
}
function New-Text([string]$text, [double]$size = 13, [string]$color = '#E8EAF0', [switch]$Bold) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $text; $t.FontSize = $size; $t.Foreground = Get-Brush $color
    if ($Bold) { $t.FontWeight = [Windows.FontWeights]::SemiBold }
    $t.VerticalAlignment = 'Center'; $t.TextTrimming = 'CharacterEllipsis'
    $t
}
function New-Thickness($l, $t, $r, $b) { New-Object Windows.Thickness $l, $t, $r, $b }

# ---------------------------------------------------------------- state
$script:Tab = $Tab
$script:State = $null; $script:Tuning = $null
$script:Listen = $null      # @{ T; Old } while waiting for a key
$script:Macros = [ordered]@{}
$script:Dirty = $false; $script:Loading = $false

function Set-Status([string]$text, [string]$color = '#5DBB3F') { $ui.StatusText.Text = $text; $ui.StatusDot.Fill = Get-Brush $color }
function Set-Dirty([bool]$d) {
    $script:Dirty = $d
    $ui.SaveBtn.Content = if ($d) { 'Save & apply  ●' } else { 'Save & apply' }
}
function Import-Layout($r, [string]$what) {
    $script:State = @{ foot = (Copy-Table $r.foot); drive = (Copy-Table $r.drive) }
    if ($r.tuning) { $script:Tuning = $r.tuning.Clone() }
    $script:Macros = [ordered]@{}; if ($r.macros) { foreach ($k in $r.macros.Keys) { $script:Macros[$k] = $r.macros[$k] } }
    Update-Tuning; Update-All
    if ($r.bad -and $r.bad.Count) { Set-Status "$what  ·  $($r.bad.Count) line(s) not understood were skipped: $($r.bad[0])" '#FFB347' }
}
function Get-BoundKeys($tbl, [string]$t) { @($tbl.Keys | Where-Object { $tbl[$_] -contains $t }) }

# Bind $new to target $t in the current table, replacing $old there. A key does one thing per table, so
# it leaves what it did before; returns those row names.
function Set-Bind([string]$t, [string]$old, [string]$new) {
    $tbl = $script:State[$script:Tab]
    $moved = @()
    if ($tbl.Contains($new)) {
        $moved = @($tbl[$new] | Where-Object { $_ -ne $t })
        $tbl[$new].Clear()
    } else { $tbl[$new] = New-List }
    if ($old -and $old -ne $new -and $tbl.Contains($old)) { [void]$tbl[$old].Remove($t); if (-not $tbl[$old].Count) { $tbl.Remove($old) } }
    $tbl[$new].Add($t)
    $names = @{}; foreach ($r in $Rows[$script:Tab]) { $names[$r.T] = $r.Name }
    @($moved | ForEach-Object { $names[$_] })
}
function Remove-Bind([string]$t, [string]$key) {
    $tbl = $script:State[$script:Tab]
    if ($tbl.Contains($key)) { [void]$tbl[$key].Remove($t); if (-not $tbl[$key].Count) { $tbl.Remove($key) } }
}

# ---------------------------------------------------------------- drawing
function New-KeyCap([string]$text, $tag, [string]$kind) {
    $b = New-Object Windows.Controls.Button
    $b.Style = $win.FindResource('KeyCap'); $b.Content = $text; $b.Tag = $tag
    switch ($kind) {
        'empty' { $b.Background = Get-Brush '#181B24'; $b.BorderBrush = Get-Brush '#1E222C'; $b.Foreground = Get-Brush '#5F6577'; $b.MinWidth = 40 }
        'listen' { $b.Background = Get-Brush '#3A1F2C'; $b.BorderBrush = Get-Brush '#FF5E8A'; $b.Foreground = Get-Brush '#FFC2D3' }
        'mouse' { $b.Background = Get-Brush '#22283A'; $b.Foreground = Get-Brush '#BFD4FF' }
    }
    $b.Add_Click({ param($s, $e) Start-Listen $s.Tag })
    $b.Add_MouseRightButtonUp({ param($s, $e)
            if ($script:Listen) { return }
            if ($s.Tag.Key) {
                if ($s.Tag.T -like 'CHEAT:*' -or $s.Tag.T -like 'MACRO:*') { $script:Macros.Remove($s.Tag.Key) } else { Remove-Bind $s.Tag.T $s.Tag.Key }
                Set-Dirty $true; Update-All; Set-Status "Removed $(Get-KeyLabel $s.Tag.Key)" '#FFB347'
            }
            $e.Handled = $true })
    $b
}
function New-RowShell([string]$pillText, [string]$pillBg, [string]$pillFg, [string]$main, [string]$hint) {
    $row = New-Object Windows.Controls.Border
    $row.Background = Get-Brush '#1A1D27'; $row.CornerRadius = New-Object Windows.CornerRadius 10
    $row.Padding = New-Thickness 10 7 10 7; $row.Margin = New-Thickness 0 0 0 5
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 'Auto', '*', 'Auto') {
        $c = New-Object Windows.Controls.ColumnDefinition
        $c.Width = if ($w -eq '*') { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) } else { [Windows.GridLength]::Auto }
        $g.ColumnDefinitions.Add($c)
    }
    $pill = New-Object Windows.Controls.Border
    $pill.Width = 46; $pill.Height = 30; $pill.CornerRadius = New-Object Windows.CornerRadius 15
    $pill.Background = Get-Brush $pillBg; $pill.Margin = New-Thickness 0 0 14 0
    $ct = New-Text $pillText 13.5 $pillFg -Bold; $ct.HorizontalAlignment = 'Center'; $pill.Child = $ct
    [void]$g.Children.Add($pill)
    $sp = New-Object Windows.Controls.StackPanel; $sp.VerticalAlignment = 'Center'
    [void]$sp.Children.Add((New-Text $main 13.5 '#ECEEF3' -Bold))
    [void]$sp.Children.Add((New-Text $hint 11 '#6B7182'))
    [Windows.Controls.Grid]::SetColumn($sp, 1); [void]$g.Children.Add($sp)
    $caps = New-Object Windows.Controls.StackPanel; $caps.Orientation = 'Horizontal'; $caps.VerticalAlignment = 'Center'
    [Windows.Controls.Grid]::SetColumn($caps, 2); [void]$g.Children.Add($caps)
    $row.Child = $g
    @{ Row = $row; Caps = $caps }
}
$GroupPill = @{ Vehicles = '#3DDC84', '#0B1A06'; Weapons = '#E5484D', '#FFFFFF'; Player = '#3D8EF0', '#FFFFFF'; World = '#F5C518', '#1A1400' }
function Update-CheatRows {
    $panel = $ui.RowsPanel; $panel.Children.Clear()
    $note = New-Object Windows.Controls.Border
    $note.Background = Get-Brush '#261F16'; $note.BorderBrush = Get-Brush '#5A4320'; $note.BorderThickness = New-Thickness 1 1 1 1
    $note.CornerRadius = New-Object Windows.CornerRadius 10; $note.Padding = New-Thickness 14 10 14 12; $note.Margin = New-Thickness 0 0 0 12
    $ns = New-Object Windows.Controls.StackPanel
    $nt = New-Text 'A key here opens the phone, holds LB + RB and enters the code for you.' 12.5 '#F2E2C4' -Bold
    $nt.TextWrapping = 'Wrap'; [void]$ns.Children.Add($nt)
    $nt2 = New-Text ('Cheats only work after the story is finished and once each cheat is unlocked (Map > Progress > Cheats). ' +
        'Using one turns off saving until you reload. Codes from Pure Xbox; the ones marked "unconfirmed" come from one site only. ' +
        'Needs a VIctory build with macro keys.') 11.5 '#BFAF90'
    $nt2.TextWrapping = 'Wrap'; $nt2.TextTrimming = 'None'; $nt2.Margin = New-Thickness 0 4 0 8; [void]$ns.Children.Add($nt2)
    $bp = New-Object Windows.Controls.StackPanel; $bp.Orientation = 'Horizontal'
    $sug = New-Object Windows.Controls.Button; $sug.Style = $win.FindResource('Flat'); $sug.Content = 'Suggested keys  (F5 - F12)'; $sug.Padding = New-Thickness 12 6 12 6
    $sug.Add_Click({
            foreach ($k in $SuggestedCheatKeys.Keys) {
                $c = $Cheats | Where-Object Name -eq $SuggestedCheatKeys[$k]
                $spec = Get-CheatSpec $c
                foreach ($old in @($script:Macros.Keys)) { if ($script:Macros[$old] -eq $spec) { $script:Macros.Remove($old) } }
                $script:Macros[$k] = $spec
            }
            Set-Dirty $true; Update-Rows; Set-Status 'F5 - F12 set for 8 cheats  ·  press Save & apply' '#FFB347' })
    $clr = New-Object Windows.Controls.Button; $clr.Style = $win.FindResource('Flat'); $clr.Content = 'Clear all'; $clr.Padding = New-Thickness 12 6 12 6
    $clr.Margin = New-Thickness 8 0 0 0
    $clr.Add_Click({ $script:Macros.Clear(); Set-Dirty $true; Update-Rows; Set-Status 'All cheat keys removed' '#FFB347' })
    [void]$bp.Children.Add($sug); [void]$bp.Children.Add($clr); [void]$ns.Children.Add($bp)
    $note.Child = $ns; [void]$panel.Children.Add($note)

    $group = ''
    for ($i = 0; $i -lt $Cheats.Count; $i++) {
        $c = $Cheats[$i]
        if ($c.Group -ne $group) {
            $group = $c.Group
            $h = New-Text $group.ToUpperInvariant() 11 '#6B7182' -Bold; $h.Margin = New-Thickness 4 8 0 7
            [void]$panel.Children.Add($h)
        }
        $hint = (Get-CheatArrows $c) + '   ·   ' + $c.Unlock + $(if (-not $c.Sure) { '   ·   unconfirmed' } else { '' })
        $gp = $GroupPill[$c.Group]
        $shell = New-RowShell '★' $gp[0] $gp[1] $c.Name $hint
        $spec = Get-CheatSpec $c
        $key = @($script:Macros.Keys | Where-Object { $script:Macros[$_] -eq $spec }) | Select-Object -First 1
        $listening = $script:Listen -and $script:Listen.T -eq "CHEAT:$i"
        $tag = @{ T = "CHEAT:$i"; Key = $key }
        $cap = if ($listening) { New-KeyCap 'press a key…' $tag 'listen' } elseif ($key) { New-KeyCap (Get-KeyLabel $key) $tag 'key' } else { New-KeyCap '+' $tag 'empty' }
        [void]$shell.Caps.Children.Add($cap)
        [void]$panel.Children.Add($shell.Row)
    }
    $custom = @($script:Macros.Keys | Where-Object { (Get-MacroName $script:Macros[$_]) -eq 'Custom macro' })
    if ($custom) {
        $h = New-Text 'OTHER MACROS (FROM THE FILE)' 11 '#6B7182' -Bold; $h.Margin = New-Thickness 4 8 0 7
        [void]$panel.Children.Add($h)
        foreach ($k in $custom) {
            $shell = New-RowShell '⋯' '#2B303C' '#DDE1EA' 'Custom macro' $script:Macros[$k]
            [void]$shell.Caps.Children.Add((New-KeyCap (Get-KeyLabel $k) @{ T = 'MACRO:'; Key = $k } 'key'))
            [void]$panel.Children.Add($shell.Row)
        }
    }
}
function Update-Rows {
    if ($script:Tab -eq 'cheats') { Update-CheatRows; return }
    $panel = $ui.RowsPanel; $panel.Children.Clear()
    $tbl = $script:State[$script:Tab]
    $useGeneric = [bool]$ui.GenericNames.IsChecked
    $group = ''
    foreach ($r in $Rows[$script:Tab]) {
        if ($r.Group -ne $group) {
            $group = $r.Group
            $h = New-Text $group.ToUpperInvariant() 11 '#6B7182' -Bold
            $h.Margin = New-Thickness 4 $(if ($panel.Children.Count) { 16 } else { 0 }) 0 7
            [void]$panel.Children.Add($h)
        }
        $row = New-Object Windows.Controls.Border
        $row.Background = Get-Brush '#1A1D27'; $row.CornerRadius = New-Object Windows.CornerRadius 10
        $row.Padding = New-Thickness 10 7 10 7; $row.Margin = New-Thickness 0 0 0 5
        $g = New-Object Windows.Controls.Grid
        foreach ($w in 'Auto', '*', 'Auto') {
            $c = New-Object Windows.Controls.ColumnDefinition
            $c.Width = if ($w -eq '*') { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) } else { [Windows.GridLength]::Auto }
            $g.ColumnDefinitions.Add($c)
        }
        $ci = $Chip[$r.T]
        $pill = New-Object Windows.Controls.Border
        $pill.Width = 46; $pill.Height = 30; $pill.CornerRadius = New-Object Windows.CornerRadius 15
        $pill.Background = Get-Brush $ci[1]; $pill.Margin = New-Thickness 0 0 14 0
        $ct = New-Text $ci[0] $(if ($ci[0].Length -gt 2) { 12 } else { 13.5 }) $ci[2] -Bold
        $ct.HorizontalAlignment = 'Center'; $pill.Child = $ct
        [Windows.Controls.Grid]::SetColumn($pill, 0); [void]$g.Children.Add($pill)

        $sp = New-Object Windows.Controls.StackPanel; $sp.VerticalAlignment = 'Center'
        $main, $hint = if ($useGeneric) { $Generic[$r.T], $r.Name } else { $r.Name, $Generic[$r.T] }
        [void]$sp.Children.Add((New-Text $main 13.5 '#ECEEF3' -Bold))
        [void]$sp.Children.Add((New-Text $hint 11 '#6B7182'))
        [Windows.Controls.Grid]::SetColumn($sp, 1); [void]$g.Children.Add($sp)

        $caps = New-Object Windows.Controls.StackPanel; $caps.Orientation = 'Horizontal'; $caps.VerticalAlignment = 'Center'
        $keys = Get-BoundKeys $tbl $r.T
        foreach ($k in $keys) {
            $listening = $script:Listen -and $script:Listen.T -eq $r.T -and $script:Listen.Old -eq $k
            $kind = if ($listening) { 'listen' } elseif ($k -in 'LMB', 'RMB', 'MMB', 'MB4', 'MB5') { 'mouse' } else { 'key' }
            $cap = New-KeyCap $(if ($listening) { 'press a key…' } else { Get-KeyLabel $k }) @{ T = $r.T; Key = $k } $kind
            $others = @($tbl[$k] | Where-Object { $_ -ne $r.T })
            if ($others) {
                $cap.ToolTip = 'Also presses: ' + (($others | ForEach-Object { $Generic[$_] }) -join ', ')
                $cap.BorderBrush = Get-Brush '#FFB347'
            }
            [void]$caps.Children.Add($cap)
        }
        if ($keys.Count -lt 4) {
            $listening = $script:Listen -and $script:Listen.T -eq $r.T -and -not $script:Listen.Old
            if ($listening) { [void]$caps.Children.Add((New-KeyCap 'press a key…' @{ T = $r.T; Key = $null } 'listen')) }
            else { [void]$caps.Children.Add((New-KeyCap '+' @{ T = $r.T; Key = $null } 'empty')) }
        }
        [Windows.Controls.Grid]::SetColumn($caps, 2); [void]$g.Children.Add($caps)
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
}
function Update-Tabs {
    $ui.GenericNames.Visibility = if ($script:Tab -eq 'cheats') { 'Collapsed' } else { 'Visible' }
    foreach ($p in @(@($ui.FootTab, 'foot'), @($ui.DriveTab, 'drive'), @($ui.CheatTab, 'cheats'))) {
        if ($script:Tab -eq $p[1]) { $p[0].Background = Get-Brush '#262B38'; $p[0].Foreground = Get-Brush '#FFFFFF' }
        else { $p[0].Background = [Windows.Media.Brushes]::Transparent; $p[0].Foreground = Get-Brush '#8A90A0' }
    }
}
function Update-Presets {
    $panel = $ui.PresetPanel; $panel.Children.Clear()
    $sigF = Get-Signature $script:State.foot; $sigD = Get-Signature $script:State.drive
    foreach ($p in $Presets) {
        $active = ((Get-Signature (New-Table $p.foot)) -eq $sigF) -and ((Get-Signature (New-Table $p.drive)) -eq $sigD)
        $card = New-Object Windows.Controls.Border
        $card.CornerRadius = New-Object Windows.CornerRadius 12; $card.Margin = New-Thickness 0 0 0 9
        $card.Background = Get-Brush $(if ($active) { '#22202B' } else { '#1A1D27' })
        $card.BorderThickness = New-Thickness 1 1 1 1
        $card.BorderBrush = if ($active) { New-Gradient $p.C1 $p.C2 0 } else { Get-Brush '#232733' }
        $card.Cursor = [Windows.Input.Cursors]::Hand; $card.Tag = $p
        $g = New-Object Windows.Controls.Grid
        $c0 = New-Object Windows.Controls.ColumnDefinition; $c0.Width = [Windows.GridLength]::Auto; $g.ColumnDefinitions.Add($c0)
        $g.ColumnDefinitions.Add((New-Object Windows.Controls.ColumnDefinition))
        $strip = New-Object Windows.Controls.Border
        $strip.Width = 52; $strip.Background = New-Gradient $p.C1 $p.C2 45
        $strip.CornerRadius = New-Object Windows.CornerRadius 11, 0, 0, 11
        $initial = ($p.Name -replace ' style', '' -replace 'GTA ', '' -replace 'VIctory default', 'VI') -replace 'Vice City', 'VC'
        $it = New-Text $initial 15 '#14100C' -Bold; $it.HorizontalAlignment = 'Center'; $it.FontWeight = [Windows.FontWeights]::Black
        $strip.Child = $it
        [void]$g.Children.Add($strip)
        $sp = New-Object Windows.Controls.StackPanel; $sp.Margin = New-Thickness 12 10 10 10
        $nm = New-Text $p.Name 14 '#F2F3F7' -Bold
        if ($active) { $nm.Text = $p.Name + '   ✓' }
        [void]$sp.Children.Add($nm)
        $sub = New-Text $p.Sub 11.5 '#8A90A0'; $sub.TextWrapping = 'Wrap'; $sub.TextTrimming = 'None'; $sub.Margin = New-Thickness 0 3 0 0
        [void]$sp.Children.Add($sub)
        [Windows.Controls.Grid]::SetColumn($sp, 1); [void]$g.Children.Add($sp)
        $card.Child = $g
        $card.Add_MouseLeftButtonUp({ param($s, $e)
                $p = $s.Tag
                $script:State = @{ foot = (New-Table $p.foot); drive = (New-Table $p.drive) }
                Set-Dirty $true; Update-All
                Set-Status "$($p.Name) loaded  ·  press Save & apply to use it" '#FFB347' })
        [void]$panel.Children.Add($card)
    }
}
function Update-Profiles {
    $ui.ProfileList.Items.Clear()
    if (Test-Path $ProfileDir) {
        foreach ($f in Get-ChildItem $ProfileDir -Filter *.txt | Sort-Object Name) { [void]$ui.ProfileList.Items.Add($f.BaseName) }
    }
    if (-not $ui.ProfileList.Items.Count) { [void]$ui.ProfileList.Items.Add('(none yet)') }
}
function Update-All { Update-Tabs; Update-Rows; Update-Presets }

function Update-Curve {
    $c = $ui.CurveCanvas; $c.Children.Clear()
    $W = $c.Width; $H = $c.Height; $tu = $script:Tuning
    foreach ($f in 0.25, 0.5, 0.75) {
        $l = New-Object Windows.Shapes.Line
        $l.X1 = 0; $l.X2 = $W; $l.Y1 = $H * $f; $l.Y2 = $H * $f; $l.Stroke = Get-Brush '#1C202A'; $l.StrokeThickness = 1
        [void]$c.Children.Add($l)
    }
    $dz = New-Object Windows.Shapes.Line
    $dz.X1 = 0; $dz.X2 = $W; $dz.Y1 = $H - $tu.deadzone * $H; $dz.Y2 = $dz.Y1
    $dz.Stroke = Get-Brush '#3A3F4D'; $dz.StrokeDashArray = New-Object Windows.Media.DoubleCollection (, [double[]](3, 3))
    [void]$c.Children.Add($dz)
    # x: mouse speed 0..6000 counts a second; y: the stick (kbm.rs axis()).
    $pts = New-Object Windows.Media.PointCollection
    $fill = New-Object Windows.Media.PointCollection
    $fill.Add((New-Object Windows.Point 0, $H))
    for ($i = 0; $i -le 120; $i++) {
        $x = $i / 120; $u = [math]::Min(1.0, $x * 6000 * $tu.sens / 3000)
        $out = if ($u -lt 0.004) { 0 } else { [math]::Min(1.0, $tu.deadzone + (1 - $tu.deadzone) * [math]::Pow($u, $tu.curve)) }
        $pt = New-Object Windows.Point ($x * $W), ($H - $out * ($H - 2) - 1)
        $pts.Add($pt); $fill.Add($pt)
    }
    $fill.Add((New-Object Windows.Point $W, $H))
    $pg = New-Object Windows.Shapes.Polygon; $pg.Points = $fill
    $grad = New-Gradient '#FF5E8A' '#FF9F43' 0; $pg.Fill = $grad.Clone(); $pg.Fill.Opacity = 0.13
    [void]$c.Children.Add($pg)
    $pl = New-Object Windows.Shapes.Polyline; $pl.Points = $pts; $pl.Stroke = $grad; $pl.StrokeThickness = 2.5
    $pl.StrokeLineJoin = 'Round'
    [void]$c.Children.Add($pl)
}
function Update-Tuning {
    $script:Loading = $true
    $ui.SensSlider.Value = $script:Tuning.sens; $ui.DeadSlider.Value = $script:Tuning.deadzone
    $ui.CurveSlider.Value = $script:Tuning.curve; $ui.SmoothSlider.Value = $script:Tuning.smooth_ms
    $ui.InvertY.IsChecked = [bool]$script:Tuning.invert_y
    $script:Loading = $false
    Update-TuningLabels
}
function Update-TuningLabels {
    $tu = $script:Tuning
    $ui.SensVal.Text = $tu.sens.ToString('0.00', $Inv) + '×'
    $ui.DeadVal.Text = [math]::Round($tu.deadzone * 100).ToString($Inv) + ' %'
    $ui.CurveVal.Text = $tu.curve.ToString('0.00', $Inv) + $(if ($tu.curve -lt 0.95) { '  fine aim' } elseif ($tu.curve -gt 1.05) { '  fast flicks' } else { '  straight' })
    $ui.SmoothVal.Text = [math]::Round($tu.smooth_ms).ToString($Inv) + ' ms'
    Update-Curve
}

# ---------------------------------------------------------------- A4 key sheet
$A4 = New-Object Windows.Size 793.7, 1122.5     # 210 x 297 mm at 96 dpi
# The pad column draws each button the way the game's own prompts show it, so an icon on screen can be
# matched to its row by shape: A/B/X/Y in a ring, LB/RB as a tab, LT/RT as a filled trigger, L/R with a
# press arrow for the sticks, a cross for the d-pad.
$Ink = '#16181D'
function New-PadIcon([string]$t) {
    $mkText = { param($s, $size, $fg) $x = New-Text $s $size $fg -Bold; $x.FontWeight = [Windows.FontWeights]::Black; $x.HorizontalAlignment = 'Center'; $x.VerticalAlignment = 'Center'; $x }
    $b = New-Object Windows.Controls.Border
    $b.VerticalAlignment = 'Center'; $b.HorizontalAlignment = 'Left'; $b.Height = 20
    switch -Regex ($t) {
        '^[ABXY]$' {
            $b.Width = 20; $b.CornerRadius = New-Object Windows.CornerRadius 10
            $b.Background = [Windows.Media.Brushes]::White; $b.BorderBrush = Get-Brush $Ink; $b.BorderThickness = New-Thickness 1.6 1.6 1.6 1.6
            $b.Child = & $mkText $t 10.5 $Ink
        }
        '^[LR]B$' {
            $b.Width = 28; $b.CornerRadius = New-Object Windows.CornerRadius 7, 7, 4, 4
            $b.Background = [Windows.Media.Brushes]::White; $b.BorderBrush = Get-Brush $Ink; $b.BorderThickness = New-Thickness 1.6 1.6 1.6 1.6
            $b.Child = & $mkText $t 9 $Ink
        }
        '^[LR]T$' {
            $b.Width = 26
            $b.CornerRadius = if ($t -eq 'RT') { New-Object Windows.CornerRadius 2, 10, 3, 3 } else { New-Object Windows.CornerRadius 10, 2, 3, 3 }
            $b.Background = Get-Brush $Ink; $b.Child = & $mkText $t 9 '#FFFFFF'
        }
        '^[LR]3$' {
            # Stick press: the letter in a ring, a small arrow on top pointing in.
            $g = New-Object Windows.Controls.Grid; $g.Width = 22; $g.Height = 22
            $ring = New-Object Windows.Controls.Border; $ring.Width = 19; $ring.Height = 19; $ring.CornerRadius = New-Object Windows.CornerRadius 9.5
            $ring.VerticalAlignment = 'Bottom'; $ring.Background = [Windows.Media.Brushes]::White; $ring.BorderBrush = Get-Brush $Ink; $ring.BorderThickness = New-Thickness 1.6 1.6 1.6 1.6
            $ring.Child = & $mkText $t.Substring(0, 1) 10 $Ink
            $arrow = New-Object Windows.Shapes.Path; $arrow.Data = [Windows.Media.Geometry]::Parse('M 0,0 L 7,0 L 3.5,4 Z')
            $arrow.Fill = Get-Brush $Ink; $arrow.HorizontalAlignment = 'Center'; $arrow.VerticalAlignment = 'Top'; $arrow.Margin = New-Thickness 0 -2 0 0
            [void]$g.Children.Add($ring); [void]$g.Children.Add($arrow)
            $b.Height = 22; $b.Child = $g
        }
        '^D(UP|DOWN|LEFT|RIGHT)$' {
            # D-pad: the cross, the direction pressed in ink, the rest grey.
            $c = New-Object Windows.Controls.Canvas; $c.Width = 20; $c.Height = 20
            $arms = @{ UP = 'M 7,0 H 13 V 7 H 7 Z'; DOWN = 'M 7,13 H 13 V 20 H 7 Z'; LEFT = 'M 0,7 H 7 V 13 H 0 Z'; RIGHT = 'M 13,7 H 20 V 13 H 13 Z' }
            $hub = New-Object Windows.Shapes.Path; $hub.Data = [Windows.Media.Geometry]::Parse('M 7,7 H 13 V 13 H 7 Z'); $hub.Fill = Get-Brush '#B9BDC7'
            [void]$c.Children.Add($hub)
            foreach ($k in $arms.Keys) {
                $p = New-Object Windows.Shapes.Path; $p.Data = [Windows.Media.Geometry]::Parse($arms[$k])
                $p.Fill = Get-Brush $(if ($t -eq "D$k") { $Ink } else { '#B9BDC7' }); [void]$c.Children.Add($p)
            }
            $b.Width = 20; $b.Child = $c
        }
        '^[LR]S_(UP|DOWN|LEFT|RIGHT)$' {
            # Stick moved: the letter in a ring with the direction beside it.
            $sp = New-Object Windows.Controls.StackPanel; $sp.Orientation = 'Horizontal'
            $ring = New-Object Windows.Controls.Border; $ring.Width = 19; $ring.Height = 19; $ring.CornerRadius = New-Object Windows.CornerRadius 9.5
            $ring.Background = Get-Brush '#E9EBF0'; $ring.BorderBrush = Get-Brush $Ink; $ring.BorderThickness = New-Thickness 1.2 1.2 1.2 1.2
            $ring.Child = & $mkText $t.Substring(0, 1) 9.5 $Ink
            $dir = @{ UP = '↑'; DOWN = '↓'; LEFT = '←'; RIGHT = '→' }[$t.Substring(3)]
            $ar = & $mkText $dir 11 $Ink; $ar.Margin = New-Thickness 2 0 0 0
            [void]$sp.Children.Add($ring); [void]$sp.Children.Add($ar); $b.Child = $sp
        }
        '^(MENU|VIEW)$' {
            $b.Width = 20; $b.CornerRadius = New-Object Windows.CornerRadius 10
            $b.Background = [Windows.Media.Brushes]::White; $b.BorderBrush = Get-Brush $Ink; $b.BorderThickness = New-Thickness 1.4 1.4 1.4 1.4
            $b.Child = & $mkText $(if ($t -eq 'MENU') { '☰' } else { '⧉' }) 9.5 $Ink
        }
        default { return $null }
    }
    $b
}
function New-PrintChip([string]$t) {
    # One icon, or several for a key that presses buttons together ("LB+RB").
    $parts = @($t -split '\s*\+\s*' | Where-Object { $_ })
    $icons = @(foreach ($p in $parts) { New-PadIcon $p })
    if ($parts.Count -and $icons.Count -eq $parts.Count -and -not ($icons -contains $null)) {
        if ($icons.Count -eq 1) { return $icons[0] }
        $sp = New-Object Windows.Controls.StackPanel; $sp.Orientation = 'Horizontal'; $sp.VerticalAlignment = 'Center'
        foreach ($i in $icons) { $i.Margin = New-Thickness 0 0 2 0; [void]$sp.Children.Add($i) }
        return $sp
    }
    $b = New-Object Windows.Controls.Border
    $b.CornerRadius = New-Object Windows.CornerRadius 8; $b.Padding = New-Thickness 6 1 6 1
    $b.MinWidth = 36; $b.HorizontalAlignment = 'Left'; $b.VerticalAlignment = 'Center'
    $b.Background = Get-Brush '#FFE9D6'
    $tx = New-Text $t 9.5 '#7A3A00' -Bold; $tx.HorizontalAlignment = 'Center'; $b.Child = $tx
    $b
}
# items: @{ Keys; Pad; Action }
function New-PrintTable([string]$title, [string]$sub, $items) {
    $sp = New-Object Windows.Controls.StackPanel
    if ($title) {
    [void]$sp.Children.Add((New-Text $title 14 '#111318' -Bold))
    $s = New-Text $sub 9 '#6B7182'; $s.TextWrapping = 'Wrap'; $s.TextTrimming = 'None'; $s.Margin = New-Thickness 0 1 0 6; [void]$sp.Children.Add($s)
    }
    $mk = {
        param($a, $b, $c, [bool]$head, [bool]$zebra)
        $row = New-Object Windows.Controls.Border
        $row.Padding = New-Thickness 6 3 6 3
        if ($zebra) { $row.Background = Get-Brush '#F4F5F8' }
        if ($head) { $row.BorderBrush = Get-Brush '#1C1F26'; $row.BorderThickness = New-Thickness 0 0 0 1.2; $row.Margin = New-Thickness 0 0 0 2 }
        $g = New-Object Windows.Controls.Grid
        foreach ($w in 100, 62, 0) {
            $cd = New-Object Windows.Controls.ColumnDefinition
            $cd.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }
            $g.ColumnDefinitions.Add($cd)
        }
        if ($head) {
            $cells = @((New-Text $a 8 '#6B7182' -Bold), (New-Text $b 8 '#6B7182' -Bold), (New-Text $c 8 '#6B7182' -Bold))
        } else {
            $k = New-Text $a 10 '#111318' -Bold; $k.TextWrapping = 'Wrap'; $k.TextTrimming = 'None'
            $d = New-Text $c 10 '#2A2E38'; $d.TextWrapping = 'Wrap'; $d.TextTrimming = 'None'
            $cells = @($k, (New-PrintChip $b), $d)
        }
        for ($i = 0; $i -lt 3; $i++) { [Windows.Controls.Grid]::SetColumn($cells[$i], $i); [void]$g.Children.Add($cells[$i]) }
        $row.Child = $g; $row
    }
    [void]$sp.Children.Add((& $mk 'KEY' 'PAD' 'WHAT IT DOES' $true $false))
    $z = $false
    foreach ($it in $items) { [void]$sp.Children.Add((& $mk $it.Keys $it.Pad $it.Action $false $z)); $z = -not $z }
    $sp
}
function Get-PrintItems([string]$tab) {
    $tbl = $script:State[$tab]
    foreach ($r in $Rows[$tab]) {
        $keys = Get-BoundKeys $tbl $r.T
        if (-not $keys) { continue }
        @{ Keys = (($keys | ForEach-Object { if ($_ -in 'UP', 'DOWN', 'LEFT', 'RIGHT') { 'Arrow ' + (Get-KeyLabel $_) } else { Get-KeyLabel $_ } }) -join ' / '); Pad = $r.T; Action = ($r.Name -replace '\s+·\s+', ' · ') }
    }
}
function New-TwoColumns {
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 1, 0, 1) {
        $cd = New-Object Windows.Controls.ColumnDefinition
        $cd.Width = if ($w) { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) } else { New-Object Windows.GridLength 22 }
        $g.ColumnDefinitions.Add($cd)
    }
    $g
}
function New-SheetPage {
    $page = New-Object Windows.Documents.FixedPage
    $page.Width = $A4.Width; $page.Height = $A4.Height; $page.Background = [Windows.Media.Brushes]::White
    $root = New-Object Windows.Controls.StackPanel
    $root.Width = $A4.Width - 80; [Windows.Documents.FixedPage]::SetLeft($root, 40); [Windows.Documents.FixedPage]::SetTop($root, 34)

    # Header: accent bar, title, layout name.
    $bar = New-Object Windows.Controls.Border; $bar.Height = 6; $bar.CornerRadius = New-Object Windows.CornerRadius 3
    $bar.Background = New-Gradient '#FF5E8A' '#FF9F43' 0; [void]$root.Children.Add($bar)
    $title = New-Text 'Keyboard & mouse controls' 22 '#111318'; $title.FontWeight = [Windows.FontWeights]::Bold
    $title.Margin = New-Thickness 0 10 0 0; [void]$root.Children.Add($title)
    $sigF = Get-Signature $script:State.foot; $sigD = Get-Signature $script:State.drive
    $layout = ($Presets | Where-Object { (Get-Signature (New-Table $_.foot)) -eq $sigF -and (Get-Signature (New-Table $_.drive)) -eq $sigD } | Select-Object -First 1).Name
    if (-not $layout) { $layout = 'Custom layout' }
    $st = New-Text "$layout  ·  VIctory Controls  ·  $(Get-Date -Format 'd MMMM yyyy')" 10 '#6B7182'
    $st.Margin = New-Thickness 0 2 0 14; [void]$root.Children.Add($st)

    # On foot and driving side by side.
    $two = New-TwoColumns
    $foot = New-PrintTable 'On foot' 'Caps Lock off' @(Get-PrintItems 'foot')
    $drive = New-PrintTable 'Driving' 'Caps Lock on' @(Get-PrintItems 'drive')
    [Windows.Controls.Grid]::SetColumn($foot, 0); [Windows.Controls.Grid]::SetColumn($drive, 2)
    [void]$two.Children.Add($foot); [void]$two.Children.Add($drive)
    [void]$root.Children.Add($two)

    # Cheat keys, in two columns.
    $cheatItems = @(foreach ($k in $script:Macros.Keys) {
            $spec = $script:Macros[$k]; $c = $Cheats | Where-Object { (Get-CheatSpec $_) -eq $spec } | Select-Object -First 1
            if ($c) { @{ Keys = Get-KeyLabel $k; Pad = 'cheat'; Action = "$($c.Name)    " + (Get-CheatArrows $c) } }
            else { @{ Keys = Get-KeyLabel $k; Pad = 'macro'; Action = 'Custom macro' } }
        })
    if ($cheatItems) {
        $half = [math]::Ceiling($cheatItems.Count / 2)
        $ch = New-TwoColumns
        $ct = New-Text 'Cheat keys' 14 '#111318' -Bold; $ct.Margin = New-Thickness 0 18 0 0; [void]$root.Children.Add($ct)
        $cs = New-Text 'Each key opens the phone, holds LB + RB and enters the d-pad code. Cheats work after the story, once unlocked, and turn off saving.' 9 '#6B7182'
        $cs.TextWrapping = 'Wrap'; $cs.TextTrimming = 'None'; $cs.Margin = New-Thickness 0 1 0 6; [void]$root.Children.Add($cs)
        $a = New-PrintTable '' '' @($cheatItems[0..($half - 1)])
        [Windows.Controls.Grid]::SetColumn($a, 0); [void]$ch.Children.Add($a)
        if ($cheatItems.Count -gt 1) {
            $b = New-PrintTable '' '' @($cheatItems[$half..($cheatItems.Count - 1)])
            [Windows.Controls.Grid]::SetColumn($b, 2); [void]$ch.Children.Add($b)
        }
        [void]$root.Children.Add($ch)
    }

    # Footer tips.
    $tip = New-Object Windows.Controls.Border
    $tip.Margin = New-Thickness 0 18 0 0; $tip.Padding = New-Thickness 12 8 12 8; $tip.CornerRadius = New-Object Windows.CornerRadius 8
    $tip.Background = Get-Brush '#F4F5F8'
    $tu = $script:Tuning
    $tt = New-Text ("Mouse moves the camera (sensitivity $($tu.sens.ToString('0.00', $Inv))$(if ($tu.invert_y) { ', Y inverted' })).   " +
        'Caps Lock switches between on-foot and driving keys.   F1 opens the VIctory menu.') 9.5 '#2A2E38'
    $tt.TextWrapping = 'Wrap'; $tt.TextTrimming = 'None'; $tip.Child = $tt
    [void]$root.Children.Add($tip)

    [void]$page.Children.Add($root)
    $page.Measure($A4); $page.Arrange((New-Object Windows.Rect $A4)); $page.UpdateLayout()
    $page
}
function Invoke-PrintSheet {
    try {
        Add-Type -AssemblyName ReachFramework, System.Printing
        $pd = New-Object Windows.Controls.PrintDialog
        try { $pd.PrintTicket.PageMediaSize = New-Object System.Printing.PageMediaSize ([System.Printing.PageMediaSizeName]::ISOA4) } catch { }
        if (-not $pd.ShowDialog()) { Set-Status 'Printing cancelled' '#8A90A0'; return }
        $doc = New-Object Windows.Documents.FixedDocument
        $doc.DocumentPaginator.PageSize = $A4
        $pc = New-Object Windows.Documents.PageContent
        $pc.Child = New-SheetPage
        [void]$doc.Pages.Add($pc)
        $pd.PrintDocument($doc.DocumentPaginator, 'VIctory Controls - key sheet')
        Set-Status 'Key sheet sent to the printer'
    } catch { Set-Status "Could not print: $($_.Exception.Message)" '#E5484D' }
}

# ---------------------------------------------------------------- key capture
$script:ListenTimer = New-Object Windows.Threading.DispatcherTimer
$script:ListenTimer.Interval = [TimeSpan]::FromSeconds(6)
$script:ListenTimer.Add_Tick({ $script:ListenTimer.Stop(); if ($script:Listen) { $script:Listen = $null; Update-Rows; Set-Status 'Cancelled' '#8A90A0' } })
function Start-Listen($tag) {
    if ($script:Listen) { return }
    $script:Listen = @{ T = $tag.T; Old = $tag.Key }
    Update-Rows
    Set-Status 'Press a key or mouse button for it  ·  waits 6 seconds' '#FF5E8A'
    $script:ListenTimer.Stop(); $script:ListenTimer.Start()
}
function Complete-Listen([string]$name) {
    $l = $script:Listen; $script:Listen = $null; $script:ListenTimer.Stop()
    switch ($name) {
        '!F1' { Update-Rows; Set-Status 'F1 stays the VIctory menu; pick another key' '#E5484D'; return }
        '!CAPS' { Update-Rows; Set-Status 'Caps Lock switches between on-foot and driving keys; pick another key' '#E5484D'; return }
        '!WIN' { Update-Rows; Set-Status 'The Windows key cannot be used; pick another key' '#E5484D'; return }
    }
    if (-not $name) { Update-Rows; Set-Status 'That key is not supported (numpad and symbol keys are not yet); pick another' '#E5484D'; return }
    if ($l.T -like 'CHEAT:*' -or $l.T -like 'MACRO:*') {
        $spec = if ($l.T -like 'CHEAT:*') { Get-CheatSpec $Cheats[[int]$l.T.Substring(6)] } else { $script:Macros[$l.Old] }
        $what = Get-MacroName $spec
        $before = if ($script:Macros.Contains($name) -and $script:Macros[$name] -ne $spec) { Get-MacroName $script:Macros[$name] }
        foreach ($k in @($script:Macros.Keys)) { if ($script:Macros[$k] -eq $spec) { $script:Macros.Remove($k) } }
        $script:Macros[$name] = $spec
        $jobs = @('foot', 'drive' | Where-Object { $script:State[$_].Contains($name) -and $script:State[$_][$name].Count })
        Set-Dirty $true; Update-All
        $msg = "$(Get-KeyLabel $name) now enters $what"
        if ($before) { $msg += "  ·  it no longer enters $before" }
        if ($jobs) { $msg += "  ·  it also had a $($jobs -join '/') job, which it now skips" }
        Set-Status $msg $(if ($before -or $jobs) { '#FFB347' } else { '#5DBB3F' })
        return
    }
    $moved = Set-Bind $l.T $l.Old $name
    Set-Dirty $true; Update-All
    $msg = "$(Get-KeyLabel $name) set"
    if ($moved) { $msg += "  ·  it no longer does: $($moved -join ', ')" }
    Set-Status $msg $(if ($moved) { '#FFB347' } else { '#5DBB3F' })
}
$win.Add_PreviewKeyDown({ param($s, $e)
        if (-not $script:Listen) { return }
        if ($ui.ProfileName.IsKeyboardFocusWithin) { $ui.ProfileName.MoveFocus((New-Object Windows.Input.TraversalRequest 'Next')) | Out-Null }
        $k = if ($e.Key -eq 'System') { $e.SystemKey } else { $e.Key }
        if ($k -eq 'ImeProcessed' -or $k -eq 'None') { return }
        Complete-Listen (Get-WpfKeyName $k)
        $e.Handled = $true })
$win.Add_PreviewMouseDown({ param($s, $e)
        if (-not $script:Listen) { return }
        $name = switch ($e.ChangedButton.ToString()) { 'Left' { 'LMB' } 'Right' { 'RMB' } 'Middle' { 'MMB' } 'XButton1' { 'MB4' } 'XButton2' { 'MB5' } }
        Complete-Listen $name
        $e.Handled = $true })

# ---------------------------------------------------------------- wiring
$ui.FootTab.Add_Click({ $script:Tab = 'foot'; Update-All; $ui.RowsScroll.ScrollToTop() })
$ui.DriveTab.Add_Click({ $script:Tab = 'drive'; Update-All; $ui.RowsScroll.ScrollToTop() })
$ui.CheatTab.Add_Click({ $script:Tab = 'cheats'; Update-All; $ui.RowsScroll.ScrollToTop() })
$ui.GenericNames.Add_Click({ Update-Rows })
foreach ($p in @(@('SensSlider', 'sens'), @('DeadSlider', 'deadzone'), @('CurveSlider', 'curve'), @('SmoothSlider', 'smooth_ms'))) {
    $ui[$p[0]].Tag = $p[1]
    $ui[$p[0]].Add_ValueChanged({ param($s, $e)
            if ($script:Loading) { return }
            $script:Tuning[$s.Tag] = [math]::Round($s.Value, 3)
            Set-Dirty $true; Update-TuningLabels })
}
$ui.InvertY.Add_Click({ $script:Tuning.invert_y = [bool]$ui.InvertY.IsChecked; Set-Dirty $true })

$ui.SaveBtn.Add_Click({
        try {
            New-Item -ItemType Directory -Force (Split-Path $BindsFile) | Out-Null
            if (Test-Path $BindsFile) {
                $first = Join-Path (Split-Path $BindsFile) 'keybinds.before-controls-app.txt'
                if (-not (Test-Path $first)) { Copy-Item $BindsFile $first }
                Copy-Item $BindsFile ($BindsFile + '.bak') -Force
            }
            [IO.File]::WriteAllText($BindsFile, (Format-Binds $script:State $script:Tuning $script:Macros), (New-Object Text.UTF8Encoding $false))
            Set-Dirty $false
            $running = Get-Process victory -ErrorAction SilentlyContinue
            Set-Status $(if ($running) { 'Saved. The game is running: restart it to use the new keys.' } else { "Saved to $BindsFile. Used from the next game start." })
        } catch { Set-Status "Could not save: $($_.Exception.Message)" '#E5484D' }
    })
$ui.UndoBtn.Add_Click({ Import-Layout (Read-Binds $BindsFile) 'Back to the saved file'; Set-Dirty $false; if ($ui.StatusDot.Fill.ToString() -ne '#FFFFB347') { Set-Status 'Back to the saved layout' } })
$ui.DefaultsBtn.Add_Click({
        $script:State = @{ foot = (New-Table $Defaults.foot); drive = (New-Table $Defaults.drive) }
        $script:Tuning = New-Tuning; Update-Tuning; Set-Dirty $true; Update-All
        Set-Status 'Built-in layout and mouse feel loaded  ·  press Save & apply to use them' '#FFB347' })
$ui.OpenBtn.Add_Click({ if (Test-Path $BindsFile) { Start-Process notepad.exe -ArgumentList "`"$BindsFile`"" } else { Set-Status 'No file yet: press Save & apply first' '#FFB347' } })
$ui.SaveProfileBtn.Add_Click({
        $name = ($ui.ProfileName.Text.Trim() -replace '[\\/:*?"<>|]', '').Trim()
        if (-not $name) { Set-Status 'Type a name for the profile first' '#FFB347'; return }
        New-Item -ItemType Directory -Force $ProfileDir | Out-Null
        [IO.File]::WriteAllText((Join-Path $ProfileDir "$name.txt"), (Format-Binds $script:State $script:Tuning $script:Macros), (New-Object Text.UTF8Encoding $false))
        Update-Profiles; $ui.ProfileList.SelectedItem = $name
        Set-Status "Profile '$name' saved" })
$loadProfile = {
    $name = [string]$ui.ProfileList.SelectedItem
    $f = Join-Path $ProfileDir "$name.txt"
    if (-not $name -or -not (Test-Path -LiteralPath $f)) { Set-Status 'Pick a profile in the list first' '#FFB347'; return }
    Import-Layout (Read-Binds $f) "Profile '$name'"
    $ui.ProfileName.Text = $name; Set-Dirty $true
    Set-Status "Profile '$name' loaded  ·  press Save & apply to use it" '#FFB347'
}
$ui.LoadProfileBtn.Add_Click($loadProfile)
$ui.ProfileList.Add_MouseDoubleClick($loadProfile)
$ui.DeleteProfileBtn.Add_Click({
        $name = [string]$ui.ProfileList.SelectedItem
        $f = Join-Path $ProfileDir "$name.txt"
        if (-not $name -or -not (Test-Path -LiteralPath $f)) { Set-Status 'Pick a profile in the list first' '#FFB347'; return }
        $ok = [Windows.MessageBox]::Show("Delete the profile '$name'?", 'VIctory Controls', 'YesNo', 'Question')
        if ($ok -eq 'Yes') { Remove-Item -LiteralPath $f; Update-Profiles; Set-Status "Profile '$name' deleted" '#8A90A0' } })

# Caps Lock pill, and the tab follows Caps Lock when it changes.
if (-not ('VictoryControls.Native' -as [type])) {
    Add-Type -Namespace VictoryControls -Name Native -MemberDefinition @'
[DllImport("user32.dll")] public static extern short GetKeyState(int k);
[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int s);
'@
}
$script:LastCaps = $null
$capsTimer = New-Object Windows.Threading.DispatcherTimer
$capsTimer.Interval = [TimeSpan]::FromMilliseconds(250)
$capsTimer.Add_Tick({
        $on = ([VictoryControls.Native]::GetKeyState(0x14) -band 1) -eq 1
        if ($on -eq $script:LastCaps) { return }
        $first = $null -eq $script:LastCaps; $script:LastCaps = $on
        $ui.CapsText.Text = if ($on) { 'Caps Lock on  ·  driving keys' } else { 'Caps Lock off  ·  on-foot keys' }
        $ui.CapsDot.Fill = Get-Brush $(if ($on) { '#FF9F43' } else { '#5A6070' })
        if (-not $first -and -not $script:Listen -and $script:Tab -ne 'cheats') { $script:Tab = if ($on) { 'drive' } else { 'foot' }; Update-All }
    })
$win.Add_SourceInitialized({
        try { $h = (New-Object Windows.Interop.WindowInteropHelper $win).Handle; $v = 1; [void][VictoryControls.Native]::DwmSetWindowAttribute($h, 20, [ref]$v, 4) } catch { }
    })
$win.Add_Closing({ param($s, $e)
        if ($script:Dirty -and -not $Screenshot) {
            $a = [Windows.MessageBox]::Show('Save your changes before closing?', 'VIctory Controls', 'YesNoCancel', 'Question')
            if ($a -eq 'Cancel') { $e.Cancel = $true } elseif ($a -eq 'Yes') { $ui.SaveBtn.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Button]::ClickEvent))) }
        } })

# ---------------------------------------------------------------- start
$script:Tuning = New-Tuning
$start = Read-Binds $BindsFile
Import-Layout $start 'Loaded'
Set-Dirty $false
if (-not ($start.bad -and $start.bad.Count)) {
    Set-Status $(if (Test-Path $BindsFile) { "Editing $BindsFile" } else { 'No keybinds file yet: showing the built-in layout' })
}
Update-Profiles
$ui.PrintBtn.Add_Click({ Invoke-PrintSheet })
if ($PrintPreview) {
    $page = New-SheetPage
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$A4.Width), ([int]$A4.Height), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($page)
    $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $fs = [IO.File]::Create($PrintPreview); $enc.Save($fs); $fs.Close()
    return
}
$capsTimer.Start()
if ($Screenshot) {
    Set-Status 'Ready'
    $shotTimer = New-Object Windows.Threading.DispatcherTimer
    $shotTimer.Interval = [TimeSpan]::FromMilliseconds(1200)
    $shotTimer.Add_Tick({
            $shotTimer.Stop()
            $root = $win.Content
            $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$root.ActualWidth + 44), ([int]$root.ActualHeight + 36), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
            $dv = New-Object Windows.Media.DrawingVisual
            $dc = $dv.RenderOpen(); $dc.DrawRectangle((Get-Brush '#0D0F15'), $null, (New-Object Windows.Rect 0, 0, $bmp.Width, $bmp.Height)); $dc.Close()
            $bmp.Render($dv); $bmp.Render($win)
            $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
            $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
            $fs = [IO.File]::Create($Screenshot); $enc.Save($fs); $fs.Close()
            $win.Close()
        })
    $shotTimer.Start()
}
[void]$win.ShowDialog()
