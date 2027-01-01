# Installs (or with -Remove takes out) SuperGTA v1.4.1 by DannyMZ. INSTALL.cmd and REMOVE.cmd start it; you can read here all it does.
# It goes on the internet for nothing, needs no administrator, and changes nothing outside the folder of the program that runs the game.
#   -Folder  that folder, or a program in it (without: it is looked for)     -Yes  ask nothing (for tests)
param([string]$Folder = '', [switch]$Remove, [switch]$Yes)
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'  # (Windows' own bar while unpacking lies over the banner)
$version = 'v1.4.1'
$here = Split-Path -Parent $PSScriptRoot
$needVise = [version]'1.2.5'
$withVise = Test-Path "$PSScriptRoot\VISE-Runner-Bundle-*.zip"
if (-not $withVise) { $needVise = [version]'0.9.10' }  # the download without VISE takes every one the mod works with
# what the mod is made of, and what versions up to 1.1.0 left in other places
$ours = 'packages\superman', 'mods\stream\superman'
$older = 'mods\scripts\superman_pose', 'plugins\scripts\superman_pose'
foreach ($n in 'fov', 'gore', 'guard', 'view') { $older += "mods\superman_$n.asi", "plugins\superman_$n.asi" }
$settings = 'superman_settings.ini'

# ---- how it looks: every line of the picture is half a line of the window (R red, Y yellow)
$picture = @'
........................................................RRRRRRRRRRRRRRRRRRRR
.......................................................RRYYRRRRYYYYYRRRRRRRRR
......YYYY.Y...Y.YYYY..YYYYY.YYYY...YYYY.YYYYY..YYY...RRYYRRRYYYYYYYYRRRRYYRRR
......YYYY.Y...Y.YYYY..YYYYY.YYYY...YYYY.YYYYY..YYY...RYYRRRRYYYYYYYYYRRYYYYRR
.....Y.....Y...Y.Y...Y.Y.....Y...Y.Y.......Y...Y...Y...RYRRRRRRRYYYYYYYYYYYRR
.....Y.....Y...Y.Y...Y.Y.....Y...Y.Y.......Y...Y...Y....RRRRRRRRRRRRRRYYYYRR
......YYY..Y...Y.YYYY..YYYY..YYYY..Y..YY...Y...YYYYY.....RRRRRRRRRRRRRRRRRR
......YYY..Y...Y.YYYY..YYYY..YYYY..Y..YY...Y...YYYYY......RYYYRRRRRRRRRRRR
.........Y.Y...Y.Y.....Y.....Y..Y..Y...Y...Y...Y...Y.......RYYYYYYYYYYYRR
.........Y.Y...Y.Y.....Y.....Y..Y..Y...Y...Y...Y...Y........RRRRRYYYYYYR
.....YYYY...YYY..Y.....YYYYY.Y...Y..YYYY...Y...Y...Y........RRRRRRRRRRRR
.....YYYY...YYY..Y.....YYYYY.Y...Y..YYYY...Y...Y...Y.........RRRYYYYYRR
..............................................................RRRYYYRR
...............................................................RRRYRR
................................................................RRRR
.................................................................RR
'@
$wide = $false  # (a narrow window or none, as in tests: the same words without the picture and the frames)
try { $wide = -not [Console]::IsOutputRedirected -and [Console]::WindowWidth -ge 80 } catch {}
$line = [string][char]0x2500 * 75
function Show-Edge([int]$left, [int]$right) { Write-Host "  $([char]$left)$line$([char]$right)" -ForegroundColor Blue }
function Show-Row([string]$text, [string]$color = 'White') {
    $side = [string][char]0x2502
    Write-Host "  $side" -NoNewline -ForegroundColor Blue
    Write-Host "   $text".PadRight(75) -NoNewline -ForegroundColor $color
    Write-Host $side -ForegroundColor Blue
}
function Show-Picture {
    $names = @{ 'R' = 'Red'; 'Y' = 'Yellow' }
    $rows = @($picture -split "`r?`n" | ForEach-Object { $_.PadRight(79, '.') })
    for ($y = 0; $y -lt $rows.Count; $y += 2) {
        for ($x = 0; $x -lt 79; $x += $n) {
            $top = [string]$rows[$y][$x]; $low = [string]$rows[$y + 1][$x]
            for ($n = 1; $x + $n -lt 79 -and $rows[$y][$x + $n] -ceq $top -and $rows[$y + 1][$x + $n] -ceq $low; $n++) {}
            $look = @{}; $block = 0x20
            if ($top -ceq $low) { if ($top -cne '.') { $block = 0x2588; $look.ForegroundColor = $names[$top] } }
            elseif ($top -ceq '.') { $block = 0x2584; $look.ForegroundColor = $names[$low] }
            else { $block = 0x2580; $look.ForegroundColor = $names[$top]; if ($low -cne '.') { $look.BackgroundColor = $names[$low] } }
            Write-Host ([string][char]$block * $n) -NoNewline @look
        }
        Write-Host ''
    }
}
function Show-Banner([string]$hello) {
    Write-Host ''
    if (-not $wide) { Say "SuperGTA $version by DannyMZ" 'Cyan'; Write-Host ''; return }
    Show-Edge 0x250C 0x2510; Show-Row $hello; Show-Row ''
    Show-Picture
    Show-Row "$(' ' * 18)by: DannyMZ"; Show-Row $version.PadLeft(69); Show-Edge 0x2514 0x2518
    Write-Host ''
}
function Show-End([string]$first, [string[]]$rest) {
    Write-Host ''
    if ($wide) { Show-Edge 0x250C 0x2510; Show-Row $first 'Green'; $rest | ForEach-Object { Show-Row $_ }; Show-Edge 0x2514 0x2518 }
    else { Say $first 'Green'; $rest | ForEach-Object { Say $_ 'White' } }
    Write-Host ''
}
function Say-Done([string]$text) { Say "$(if ($wide) { "$([char]0x221A) " })$text" 'Green' }
function Say([string]$text, [string]$color = 'Gray') { Write-Host "  $text" -ForegroundColor $color }
function Ask([string]$text, [string]$default) { if ($Yes) { return $default }; $a = "$(Read-Host "  $text")".Trim(); if ($a) { $a } else { $default } }
function Stop-Here([string]$text) { Write-Host ''; foreach ($l in $text -split "`n") { Say $l 'Yellow' }; Write-Host ''; exit 1 }
function Test-File([string]$p) { [IO.File]::Exists($p) }
function Test-Dir([string]$p) { [IO.Directory]::Exists($p) }

# ---- the folder of the program that runs the game (VODKA, larp-more-better and the others)
$programs = '^(vodka|larp|cnf-larp|victory|aura|scarlett|thanos|kittygasm|dilih|jaxe|sousa|gimm?zy|minixs|minivi|darner|oceandrive|revictory|nvictory|pengvin|vesper|flint-vi|leonida|sixmoon|xmem|vice|vice-tay|whiskey|foxhound|ditto|kovak|clancy|port|vivid|ravana|leila|xcl|tequila|ririn|hustler|macko|coroq|kelvaroq|cointosser|americas)[\w.-]*\.exe$'
$notThem = 'launcher|setup|install|unins|crash|updat|helper'
function Test-Runner([string]$dir) {
    if (-not (Test-Dir $dir)) { return $false }
    if (Test-File "$dir\vise_core.dll") { return $true }
    [bool](Get-ChildItem -LiteralPath $dir -Filter *.exe -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $programs -and $_.Name -notmatch $notThem } | Select-Object -First 1)
}
$notThere = '^(Windows|ProgramData|Recovery|PerfLogs|\$.*|System Volume Information|Microsoft|Packages|Temp|node_modules|\.git|superman_old)$'
function Get-Runner([string]$dir, [int]$deep = 0) {  # DIR itself, or the folder in it that has the program (DEEP: so many folders further down too); '' when there is none
    if (-not $dir) { return '' }
    foreach ($d in $dir, "$dir\bin", "$dir\engine", "$dir\runtime") { if (Test-Runner $d) { return [IO.Path]::GetFullPath($d).TrimEnd('\') } }
    if ($deep -gt 0) {
        foreach ($c in Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue) {
            if ($script:clock.Elapsed.TotalSeconds -gt 25) { return '' }
            if ($c.Name -match $notThere) { continue }
            $r = Get-Runner $c.FullName ($deep - 1)
            if ($r) { return $r }
        }
    }
    ''
}
function Find-Runners {
    $found = New-Object Collections.Generic.List[string]
    $script:clock = [Diagnostics.Stopwatch]::StartNew()
    $add = { param($d, $deep = 0) $r = Get-Runner $d $deep; if ($r -and -not ($found -contains $r)) { $found.Add($r) } }
    # this download was unpacked beside or into it
    $d = $here
    for ($i = 0; $i -lt 3 -and $d; $i++) { & $add $d; $d = Split-Path -Parent $d }
    # VODKA's launcher knows where its program is
    try { & $add (Split-Path -Parent ((Get-Content -LiteralPath "$env:APPDATA\app.skuza.vodka\launcher-config.json" -Raw | ConvertFrom-Json).paths.larpExe)) } catch {}
    # what runs now, and what the shortcuts on the desktop and in the start menu open: the program itself, or a launcher that keeps it further down
    $told = 'gta|vodka|americas|larp|tequila|vice.?city|victory|leonida|pengvin'
    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        $f = $null; try { $f = $p.Path } catch {}
        if ($f -and (Split-Path -Leaf $f) -match "$programs|($told).*launcher|launcher.*($told)") { & $add (Split-Path -Parent $f) 3 }
    }
    try {
        $shell = New-Object -ComObject WScript.Shell
        foreach ($place in 'Desktop', 'CommonDesktopDirectory', 'StartMenu', 'CommonStartMenu') {
            $m = [Environment]::GetFolderPath($place)
            if (-not $m) { continue }
            foreach ($l in Get-ChildItem -LiteralPath $m -Filter *.lnk -File -Recurse -ErrorAction SilentlyContinue) {
                $f = $shell.CreateShortcut($l.FullName).TargetPath
                if ($f -and $f -match '\.exe$' -and ((Split-Path -Leaf $f) -match $programs -or "$($l.BaseName) $(Split-Path -Leaf $f)" -match $told)) { & $add (Split-Path -Parent $f) 3 }
            }
        }
    } catch {}
    # the usual places, two folders deep (further where the name tells of it), some seconds at most
    $roots = @($env:LOCALAPPDATA, "$env:LOCALAPPDATA\Programs", $env:APPDATA, [Environment]::GetFolderPath('Desktop'), "$env:USERPROFILE\Downloads", [Environment]::GetFolderPath('MyDocuments'))
    $roots += @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { $_.RootDirectory.FullName })
    foreach ($root in $roots) {
        if (-not $root -or -not (Test-Dir $root)) { continue }
        foreach ($a in Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue) {
            if ($script:clock.Elapsed.TotalSeconds -gt 15) { return $found }
            if ($a.Name -match $notThere) { continue }
            & $add $a.FullName $(if ($a.Name -match $told) { 3 } else { 0 })
            foreach ($b in Get-ChildItem -LiteralPath $a.FullName -Directory -ErrorAction SilentlyContinue) { & $add $b.FullName $(if ($b.Name -match $told) { 3 } else { 0 }) }
        }
    }
    $found
}
function Select-ByHand {
    Say 'Choose the folder with the program that runs the game (vodka.exe, larp.exe ...). The folder of its launcher will do too.' 'White'
    Add-Type -AssemblyName System.Windows.Forms
    $w = New-Object Windows.Forms.FolderBrowserDialog
    $w.Description = 'The folder with the program that runs the game (vodka.exe, larp.exe ...), or the folder of its launcher'
    $w.ShowNewFolderButton = $false
    $top = New-Object Windows.Forms.Form -Property @{ TopMost = $true }
    if ($w.ShowDialog($top) -ne 'OK') { Stop-Here 'Nothing was changed.' }
    if ($w.SelectedPath -match '\.zip(\\|$)' -and -not (Test-Dir $w.SelectedPath)) { Stop-Here "That folder is still inside a zip. Unpack the program that runs your game first, then start this again. Nothing was changed." }
    $script:clock = [Diagnostics.Stopwatch]::StartNew()
    $r = Get-Runner $w.SelectedPath 4
    # (one this does not know by name: the player does)
    if (-not $r -and (Get-ChildItem -LiteralPath $w.SelectedPath -Filter *.exe -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch $notThem })) { $r = $w.SelectedPath.TrimEnd('\') }
    if (-not $r) { Stop-Here "No program that runs the game is in $($w.SelectedPath).`nStart this again and choose the folder with vodka.exe, larp.exe or the one you use. Nothing was changed." }
    $r
}
function Select-Runner {
    if ($Folder) {
        $f = $Folder.Trim('"').TrimEnd('\')
        if (Test-File $f) { $f = Split-Path -Parent $f }
        $script:clock = [Diagnostics.Stopwatch]::StartNew()
        $r = Get-Runner $f 4
        if (-not $r) { Stop-Here "No program that runs the game is in $f. Nothing was changed." }
        return $r
    }
    Say 'Looking for the program that runs your game ...'
    $all = @(Find-Runners)
    if (-not $all.Count) { Say 'It was not found by itself.' 'Yellow'; return Select-ByHand }
    if ($all.Count -eq 1) {
        Say "Found: $($all[0])" 'White'
        if ((Ask 'Is this the right folder? Enter = yes, N = choose another' 'y') -match '^n') { return Select-ByHand }
        return $all[0]
    }
    Say 'More than one was found:' 'White'
    for ($i = 0; $i -lt $all.Count; $i++) { Say "  $($i + 1)  $($all[$i])" 'White' }
    while ($true) {
        $a = Ask "Which one do you play with? 1 to $($all.Count), or N = choose another" '1'
        if ($a -match '^n') { return Select-ByHand }
        if ($a -match '^\d{1,3}$' -and [int]$a -ge 1 -and [int]$a -le $all.Count) { return $all[[int]$a - 1] }
    }
}
function Wait-Closed([string]$dir) {
    while ($true) {
        $run = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $p = $null; try { $p = $_.Path } catch {}; $p -and (Split-Path -Parent $p) -ieq $dir -and (Split-Path -Leaf $p) -notmatch $notThem })
        if (-not $run.Count) { return }
        if ($Yes) { Stop-Here "The game is running ($($run[0].ProcessName)). Close it first. Nothing was changed." }
        Say "The game is running ($($run[0].ProcessName)). Close it, then press Enter." 'Yellow'
        $null = Read-Host
    }
}

# ---- VISE, which runs the mod
function Test-Vise([string]$dir) {  # '' when it is there and new enough, else what is wrong
    foreach ($f in 'xinput1_4.dll', 'vise_core.dll', 'ViceHook.dll', 'plugins\vise-luau.asi', 'plugins\vise-vfs.asi') { if (-not (Test-File "$dir\$f")) { return "VISE is not installed (no $f)" } }
    $v = $null
    try { $v = [version](Get-Content -LiteralPath "$dir\vise-bundle.json" -Raw | ConvertFrom-Json).version } catch {}
    if (-not $v) { return 'your VISE is an old one' }
    if ($v -lt $needVise) { return "your VISE is version $v, the mod needs $needVise" }
    ''
}
function Test-SwitchedOff([string]$dir) {  # by the launcher's switches: a file has its name with .disabled, or is in plugins\.disabled
    foreach ($f in 'xinput1_4.dll', 'vise_core.dll', 'ViceHook.dll', 'plugins\vise-luau.asi', 'plugins\vise-vfs.asi') {
        if (-not (Test-File "$dir\$f") -and ((Test-File "$dir\$f.disabled") -or (Test-File "$dir\plugins\.disabled\$(Split-Path -Leaf $f)"))) { return $f }
    }
    ''
}
function Install-Vise([string]$dir) {  # by its own installer, which keeps the player's mods and settings and takes everything back when it fails
    $zip = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter 'VISE-Runner-Bundle-*.zip' -ErrorAction SilentlyContinue)
    if (-not $zip.Count) { Stop-Here "The file with VISE is missing in the folder setup. Unpack the whole download again." }
    $t = Join-Path ([IO.Path]::GetTempPath()) "superman-vise-$PID"
    try {
        Expand-Archive -LiteralPath $zip[0].FullName -DestinationPath $t -Force
        $cmd = @(Get-ChildItem -LiteralPath $t -Recurse -Filter 'Install-VISE.cmd')[0].FullName
        # VISE's own trainer menu only for those who have it: SuperGTA does not need it, and its F4 is Kerosene's and ViceMenu's key too
        $menu = if (Test-File "$dir\plugins\vise-menu.asi") { 'vise' } else { 'none' }
        $log = & $cmd /install $dir -Menu $menu 2>&1 | ForEach-Object { "$_" }
        $code = $LASTEXITCODE
    } finally {
        Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue
        try { [Console]::Title = "SuperGTA $version by DannyMZ" } catch {}  # (VISE's installer puts its own name there)
    }
    $bad = Test-Vise $dir
    if ($code -or $bad) { $log | Select-Object -Last 12 | ForEach-Object { Say $_ }; Stop-Here "VISE could not be installed: $bad`nGet it from https://github.com/letilav0/VISE/releases, install it, then start this again." }
}
function Set-ViseIni([string]$dir) {  # the two lines of vise.ini with which nothing of the mod could be drawn
    $p = "$dir\vise.ini"
    if (-not (Test-File $p)) { return }
    $old = [IO.File]::ReadAllText($p)
    $new = $old -replace '(?im)^([ \t]*enable_overlay[ \t]*=[ \t]*)(false|0|no|off)\b', '${1}true' -replace '(?im)^([ \t]*frame_gen_compat[ \t]*=[ \t]*)safe\b', '${1}auto'
    if ($new -ceq $old) { return }
    Copy-Item -LiteralPath $p "$p.before-superman" -Force
    [IO.File]::WriteAllText($p, $new)
    Say 'Turned VISE''s overlay on in vise.ini (the old file is vise.ini.before-superman).'
}

# ---- ViceHook itself, which versions up to 1.1.0 asked for. The mod's plugins then run on that one instead of VISE's: slower, and the menu is in a window over the game
function Set-OldViceHook([string]$dir) {
    $m = "$dir\mods"
    if (-not (Test-File "$m\ViceHook.dll")) { return }
    # (does anything there still need it? Other plugins, and mods written in Lua)
    $others = @(Get-ChildItem -LiteralPath $m -File | Where-Object { $_.Name -match '\.(asi|dll|lua|js|luau)$' -and $_.Name -notmatch '^(ViceHook\.dll|ViceLua\.asi)$' }) + @(Get-ChildItem -LiteralPath "$m\scripts" -ErrorAction SilentlyContinue)
    if (-not $others.Count) {
        Say 'ViceHook is still in the folder mods, and no mod there uses it any more. SuperGTA does not need it: with it the game runs slower' 'White'
        Say 'and the menu can stay invisible.' 'White'
        if ((Ask 'Switch ViceHook off? (it only gets another name) Enter = yes, N = no' 'y') -match '^n') { return }
        foreach ($f in 'ViceHook.dll', 'ViceLua.asi') { if (Test-File "$m\$f") { Move-Item -LiteralPath "$m\$f" "$m\$f.off" -Force } }
        Say-Done 'ViceHook is off (mods\ViceHook.dll.off).'
        return
    }
    Say 'ViceHook is in the folder mods for your other mods, so it stays. If you do not see the menu of SuperGTA, write these two lines into' 'Yellow'
    Say 'mods\ViceHook.ini:  [overlay]  and below it  in_frame=1' 'Yellow'
}

# ---- the mod's files
function Get-Parts([string]$dir) {  # everything of any version of the mod that is in DIR
    $all = @($ours + $older | ForEach-Object { "$dir\$_" })
    if ((Split-Path -Leaf $dir) -ieq 'bin') { $up = Split-Path -Parent $dir; $all += @($older | Where-Object { $_ -like 'mods\*' } | ForEach-Object { "$up\$_" }) + "$up\mods\stream\superman" }
    @($all | Where-Object { Test-Path -LiteralPath $_ })
}
function Test-Copy([string]$from, [string]$to) {  # the first file that is missing or different, or ''
    foreach ($f in Get-ChildItem -LiteralPath $from -Recurse -File) {
        $t = $to + $f.FullName.Substring($from.Length)
        if (-not (Test-File $t) -or (Get-FileHash -LiteralPath $t).Hash -ne (Get-FileHash -LiteralPath $f.FullName).Hash) { return $t }
    }
    ''
}
function Move-Whole([string]$from, [string]$to) { if (Test-Dir $from) { [IO.Directory]::Move($from, $to) } else { [IO.File]::Move($from, $to) } }  # all of it or, when a file is in use, nothing
function Install-Mod([string]$dir) {
    $keep = "$dir\superman_old"  # (the version before, until this one is in: back it goes when something fails)
    $back = New-Object Collections.Generic.List[object]
    $copying = $false  # (before that, what is in the mod's places is still the version before)
    if (Test-Dir $keep) { Remove-Item -LiteralPath $keep -Recurse -Force }
    try {
        $i = 0
        foreach ($p in Get-Parts $dir) {
            $null = New-Item -ItemType Directory -Force $keep
            $to = "$keep\$((++$i))_$(Split-Path -Leaf $p)"
            Move-Whole $p $to
            $back.Add(@($p, $to))
        }
        $copying = $true
        foreach ($p in $ours) {
            $null = New-Item -ItemType Directory -Force (Split-Path -Parent "$dir\$p")
            Copy-Item -LiteralPath "$here\$p" "$dir\$p" -Recurse
        }
        Start-Sleep -Milliseconds 1500  # (a virus scanner that takes a file away has done it by then)
        foreach ($p in $ours) {
            $bad = Test-Copy "$here\$p" "$dir\$p"
            if ($bad) { throw "$bad is not as it should be. Did Windows Defender or another virus scanner take it away? Its history says so." }
        }
    } catch {
        $why = "$($_.Exception.Message)"
        try {
            foreach ($p in $ours) { if ($copying -and (Test-Path -LiteralPath "$dir\$p")) { Remove-Item -LiteralPath "$dir\$p" -Recurse -Force } }
            foreach ($b in $back) { Move-Whole $b[1] $b[0] }
            if (Test-Dir $keep) { Remove-Item -LiteralPath $keep -Recurse -Force }
        } catch { $why += "`nWhat you had before is in $keep." }
        Stop-Here "The mod is NOT installed: $why"
    }
    # 1.1.0 with larp-more-better kept the settings beside "bin" (those in "mods" the mod takes over by itself)
    $was = Join-Path (Split-Path -Parent $dir) "mods\$settings"
    if ((Split-Path -Leaf $dir) -ieq 'bin' -and (Test-File $was) -and -not (Test-File "$dir\$settings")) { Copy-Item -LiteralPath $was "$dir\$settings" }
    if ($back.Count) { Remove-Item -LiteralPath $keep -Recurse -Force }
}

# ---- start
Show-Banner $(if ($Remove) { 'Removing' } else { 'Welcome to' })
try {
    if (-not $Remove -and -not ((Test-Dir "$here\packages\superman") -and (Test-Dir "$here\mods\stream\superman"))) { Stop-Here "The mod's folders are not beside INSTALL.cmd. Unpack the whole download (right click on it, Extract all), then start INSTALL.cmd in the new folder." }
    $dir = Select-Runner
    if ($here -ieq $dir) { Stop-Here "This download is unpacked right into the game's folder. Unpack it into a folder of its own, for example in Downloads, and start INSTALL.cmd there.`nNothing was changed." }
    Wait-Closed $dir
    if ($Remove) {
        $parts = @(Get-Parts $dir)
        if (-not $parts.Count) { Stop-Here "The mod is not in $dir." }
        if ((Ask "Take SuperGTA out of $dir ? Enter = yes, N = no" 'y') -match '^n') { Stop-Here 'Nothing was changed.' }
        $parts | ForEach-Object { Remove-Item -LiteralPath $_ -Recurse -Force }
        if (Test-File "$dir\$settings") {
            if ((Ask 'Keep your settings for next time? Enter = yes, N = no' 'y') -match '^n') { Remove-Item -LiteralPath "$dir\$settings" }
        }
        Show-End 'SuperGTA is out.' 'VISE and your other mods are still there.'
        exit 0
    }
    $off = Test-SwitchedOff $dir
    if ($off) { Stop-Here "VISE is there but switched off ($off). Switch it on in your launcher (VODKA: Mods, VISE), then start this again.`nNothing was changed." }
    $why = Test-Vise $dir
    if ($why) {
        if (-not $withVise) { Stop-Here "$($why.Substring(0, 1).ToUpper() + $why.Substring(1)). This download comes without it.`nGet the newest VISE-Runner-Bundle (windows-x64) from https://github.com/letilav0/VISE/releases, unpack it`nand start its Install-VISE.cmd. Then start this again. Nothing was changed." }
        Say "$($why.Substring(0, 1).ToUpper() + $why.Substring(1)). Installing VISE $needVise ..."
        Install-Vise $dir
        Say-Done 'VISE is in.'
    } else { Say-Done 'VISE is there.' }
    Say 'Copying the mod ...'
    Install-Mod $dir
    Say-Done 'The mod is in.'
    Set-ViseIni $dir
    Set-OldViceHook $dir
    Show-End 'DONE. SuperGTA is installed.' 'Start the game as always. The menu opens by itself the first time,', 'later with M. Choose "Powers" in it.', '', 'If you like the mod you can tip DannyMZ: https://ko-fi.com/dannymz'
    exit 0
} catch [UnauthorizedAccessException] {
    Stop-Here "Windows does not let this write there: $($_.Exception.Message)`nClose the game and its launcher and try again. If it still happens: right click INSTALL.cmd, Run as administrator."
} catch { Stop-Here "Something went wrong: $($_.Exception.Message)" }
