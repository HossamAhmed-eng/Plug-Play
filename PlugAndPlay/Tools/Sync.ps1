# PlugAndPlay sync: copies your newest presets to EVERY account folder in WTF,
# keeps backups in "<WoW>\PlugAndPlay_Backups", and refreshes the addon's SavedVariables list.
param([string]$WowRoot, [switch]$Watch)
$ErrorActionPreference = 'Stop'
if (-not $WowRoot) { $WowRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path }
$WowRoot   = (Resolve-Path -LiteralPath $WowRoot).Path
$addons    = Join-Path $WowRoot 'Interface\AddOns'
$acctRoot  = Join-Path $WowRoot 'WTF\Account'
$backupDir = Join-Path $WowRoot 'PlugAndPlay_Backups'
$utf8      = New-Object System.Text.UTF8Encoding($false)
$storeName = 'PlugAndPlay_Store.lua'
$stampCache = @{}

function Update-SVList {
    $out = New-Object System.Collections.Generic.List[string]
    $q = { param($a) (@($a) | Where-Object { $_ } | ForEach-Object { '"' + ($_ -replace '\\','\\' -replace '"','\"') + '"' }) -join ', ' }
    foreach ($dir in (Get-ChildItem -LiteralPath $addons -Directory | Sort-Object Name)) {
        $toc = Join-Path $dir.FullName ($dir.Name + '.toc')
        if (-not (Test-Path -LiteralPath $toc)) { continue }
        $sv = @(); $pc = @()
        foreach ($l in [IO.File]::ReadAllLines($toc)) {
            if ($l -match '^\s*##\s*(SavedVariablesPerCharacter|SavedVariables)\s*:(.*)$') {
                $kind = $matches[1]
                $names = @($matches[2].Trim() -split '[,\s]+' | Where-Object { $_ })
                if ($kind -ieq 'SavedVariablesPerCharacter') { $pc += $names } else { $sv += $names }
            }
        }
        if ($sv.Count -or $pc.Count) {
            $name = $dir.Name -replace '\\','\\' -replace '"','\"'
            $out.Add("`t[""$name""] = { sv = { $(& $q $sv) }, pc = { $(& $q $pc) } },")
        }
    }
    $text = "-- Auto-generated list of every addon's SavedVariables.`r`n-- Re-generated each time you run ""PlugAndPlay Sync.bat"" so new addons are picked up.`r`nPlugAndPlay_SVList = {`r`n" + ($out -join "`r`n") + "`r`n}`r`n"
    $target = Join-Path $addons 'PlugAndPlay\SVList.lua'
    $old = if (Test-Path -LiteralPath $target) { [IO.File]::ReadAllText($target) } else { '' }
    if ($old -ne $text) { [IO.File]::WriteAllText($target, $text, $utf8); Write-Host "Addon list updated ($($out.Count) addons with settings)." }
}

function Get-Stamp($file) {
    $key = "$($file.FullName)|$($file.LastWriteTimeUtc.Ticks)|$($file.Length)"
    if ($stampCache.ContainsKey($key)) { return $stampCache[$key] }
    $m = Select-String -LiteralPath $file.FullName -Pattern '\["pnpStoreStamp"\]\s*=\s*(\d+)' -List
    $s = if ($m) { [int64]$m.Matches[0].Groups[1].Value } else { -1 }
    $stampCache[$key] = $s
    return $s
}

function Sync-Once {
    if (-not (Test-Path -LiteralPath $acctRoot)) { Write-Host "No WTF\Account folder found in $WowRoot"; return }
    $accounts = Get-ChildItem -LiteralPath $acctRoot -Directory
    $files = foreach ($a in $accounts) {
        $p = Join-Path $a.FullName "SavedVariables\$storeName"
        if (Test-Path -LiteralPath $p) { Get-Item -LiteralPath $p }
    }
    $files = @($files | Where-Object { $_ -and $_.LastWriteTime -lt (Get-Date).AddSeconds(-3) })  # skip files WoW is writing right now
    if (-not $files.Count) { Write-Host 'No presets saved yet. In game type: /pnp save <name>'; return }

    $best = $null; $bestStamp = -1
    foreach ($f in $files) {
        $s = Get-Stamp $f
        if ($s -gt $bestStamp -or ($s -eq $bestStamp -and $f.LastWriteTime -gt $best.LastWriteTime)) { $best = $f; $bestStamp = $s }
    }

    # backup (only when something changed), keep newest 15
    New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
    $existing = @(Get-ChildItem -LiteralPath $backupDir -Filter 'Presets_*.lua' | Sort-Object Name -Descending)
    if (-not ($existing | Where-Object { $_.Name -like "Presets_$($bestStamp)_*" })) {
        $bk = Join-Path $backupDir ("Presets_{0}_{1}.lua" -f $bestStamp, (Get-Date -Format 'yyyy-MM-dd_HHmm'))
        Copy-Item -LiteralPath $best.FullName -Destination $bk
        Write-Host "Backup saved: $bk"
        $existing = @(Get-ChildItem -LiteralPath $backupDir -Filter 'Presets_*.lua' | Sort-Object Name -Descending)
        $existing | Select-Object -Skip 15 | Remove-Item -Force
    }

    $copied = 0
    foreach ($a in $accounts) {
        $svDir = Join-Path $a.FullName 'SavedVariables'
        $target = Join-Path $svDir $storeName
        if ($target -eq $best.FullName) { continue }
        if (Test-Path -LiteralPath $target) {
            $t = Get-Item -LiteralPath $target
            if ($t.LastWriteTime -ge (Get-Date).AddSeconds(-3)) { continue }
            if ((Get-Stamp $t) -ge $bestStamp) { continue }
        }
        New-Item -ItemType Directory -Force -Path $svDir | Out-Null
        $tmp = "$target.pnptmp"
        Copy-Item -LiteralPath $best.FullName -Destination $tmp -Force
        Move-Item -LiteralPath $tmp -Destination $target -Force
        $copied++
    }
    if ($copied) { Write-Host ("[{0}] Presets from {1} copied to {2} account(s)." -f (Get-Date -Format 'HH:mm:ss'), $best.Directory.Parent.Name, $copied) }
    elseif (-not $Watch) { Write-Host "All accounts already have the latest presets (from $($best.Directory.Parent.Name))." }
}

Write-Host "WoW folder: $WowRoot"
Update-SVList
Sync-Once
if ($Watch) {
    Write-Host 'Auto-sync running. Leave this window open while you play; close it when done.'
    while ($true) { Start-Sleep -Seconds 5; try { Sync-Once } catch { Write-Host "Retrying: $($_.Exception.Message)" } }
}
