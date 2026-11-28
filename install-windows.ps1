# Everest 8000 one-step installer for Windows (also updates an existing install).
# Run in PowerShell:  irm https://raw.githubusercontent.com/robinczr/everest-8000-friend-pack/main/install-windows.ps1 | iex
# Optional before running:  $env:EVEREST_PRESET = "full" | "lite" | "min"   (default: picked from your PC)
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = "SilentlyContinue"

$PackUrl  = "https://github.com/robinczr/everest-8000-friend-pack/releases/latest/download/Everest-8000-friend.mrpack"
$Server   = "stallion-tent.tun.ply.gg:14846"
$InstName = "Everest 8000 (Robin's server)"
$InstDir  = "Everest8000"

function Write-Lines($path, $lines) { [IO.File]::WriteAllLines($path, [string[]]$lines) }  # UTF-8, no BOM
function Step($t) { Write-Host ""; Write-Host "== $t" -ForegroundColor Cyan }

# 1. This PC
Step "Checking your PC"
$ramGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
$gpus  = (Get-CimInstance Win32_VideoController | ForEach-Object { $_.Name }) -join ", "
$dedicated = $gpus -match "NVIDIA|GeForce|RTX|GTX|Radeon RX|Radeon Pro|Arc A"
$preset = $env:EVEREST_PRESET
if (-not $preset) {
  if ($ramGB -ge 24 -and $dedicated) { $preset = "full" } elseif ($ramGB -ge 12) { $preset = "lite" } else { $preset = "min" }
}
if     ($ramGB -ge 32) { $min = 4096; $max = 8192 }
elseif ($ramGB -ge 16) { $min = 2048; $max = 6144 }
elseif ($ramGB -ge 10) { $min = 2048; $max = 4096 }
else                   { $min = 1536; $max = 3072 }
Write-Host "RAM $ramGB GB, graphics: $gpus"
Write-Host "Preset: $preset, game memory $min-$max MB"

# 2. Prism Launcher
Step "Installing Prism Launcher"
$prismExe = @("$env:LOCALAPPDATA\Programs\PrismLauncher\prismlauncher.exe", "$env:ProgramFiles\PrismLauncher\prismlauncher.exe") |
  Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $prismExe) {
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    winget install --id PrismLauncher.PrismLauncher -e --accept-source-agreements --accept-package-agreements --silent | Out-Host
    $prismExe = @("$env:LOCALAPPDATA\Programs\PrismLauncher\prismlauncher.exe", "$env:ProgramFiles\PrismLauncher\prismlauncher.exe") |
      Where-Object { Test-Path $_ } | Select-Object -First 1
  }
  if (-not $prismExe) {
    $rel = Invoke-RestMethod "https://api.github.com/repos/PrismLauncher/PrismLauncher/releases/latest" -Headers @{ "User-Agent" = "everest-installer" }
    $asset = $rel.assets | Where-Object { $_.name -match "Windows-MSVC-Portable.*\.zip$" -and $_.name -notmatch "arm64" } | Select-Object -First 1
    $dest = "$env:LOCALAPPDATA\Programs\PrismLauncher"
    New-Item -ItemType Directory -Force $dest | Out-Null
    Invoke-WebRequest $asset.browser_download_url -OutFile "$env:TEMP\prism.zip" -UseBasicParsing
    Expand-Archive "$env:TEMP\prism.zip" $dest -Force
    $prismExe = Get-ChildItem $dest -Recurse -Filter prismlauncher.exe | Select-Object -First 1 -ExpandProperty FullName
  }
} else { Write-Host "Already installed." }
if (-not $prismExe) { throw "Couldn't install Prism Launcher. Install it from https://prismlauncher.org/download and run this again." }
$portable = Test-Path (Join-Path (Split-Path $prismExe) "portable.txt")
$data = if ($portable) { Split-Path $prismExe } else { "$env:APPDATA\PrismLauncher" }
Get-Process prismlauncher -ErrorAction SilentlyContinue | Stop-Process -Force
New-Item -ItemType Directory -Force "$data\instances" | Out-Null

# Let Prism fetch the right Java by itself on first launch
$cfg = "$data\prismlauncher.cfg"
$lines = if (Test-Path $cfg) { @(Get-Content $cfg) } else { @("[General]") }
foreach ($k in "AutomaticJavaDownload", "AutomaticJavaSwitch") {
  if (-not ($lines -match "^$k=")) { $lines += "$k=true" }
}
Write-Lines $cfg $lines

# 3. The modpack
Step "Downloading the Everest modpack"
$existing = Get-ChildItem "$data\instances" -Directory | Where-Object {
  (Test-Path "$($_.FullName)\instance.cfg") -and (Select-String -Path "$($_.FullName)\instance.cfg" -Pattern "^name=Everest 8000 \(Robin" -Quiet) }
$inst = if ($existing) { ($existing | Select-Object -First 1).FullName } else { "$data\instances\$InstDir" }
$update = [bool]$existing
$mc = "$inst\minecraft"
New-Item -ItemType Directory -Force $mc | Out-Null
$tmp = Join-Path $env:TEMP "everest-pack"
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $tmp | Out-Null
Invoke-WebRequest $PackUrl -OutFile "$tmp\pack.zip" -UseBasicParsing   # .zip name: Expand-Archive refuses other extensions
Expand-Archive "$tmp\pack.zip" "$tmp\x" -Force
$index = Get-Content "$tmp\x\modrinth.index.json" -Raw | ConvertFrom-Json

if (Test-Path "$mc\mods") { Get-ChildItem "$mc\mods" -Filter *.jar | Remove-Item -Force }
$n = 0
foreach ($f in $index.files) {
  $n++
  $out = Join-Path $mc ($f.path -replace "/", "\")
  New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
  $ok = (Test-Path $out) -and ((Get-FileHash $out -Algorithm SHA1).Hash.ToLower() -eq $f.hashes.sha1)
  if (-not $ok) {
    Write-Host ("  [{0}/{1}] {2}" -f $n, $index.files.Count, (Split-Path $f.path -Leaf))
    Invoke-WebRequest $f.downloads[0] -OutFile $out -UseBasicParsing
    if ((Get-FileHash $out -Algorithm SHA1).Hash.ToLower() -ne $f.hashes.sha1) { throw "Download check failed for $($f.path)" }
  }
}
# our own files (mods, configs, resource pack, shader settings)
$ov = "$tmp\x\overrides"
$keepOptions = $update -and (Test-Path "$mc\options.txt")
if ($keepOptions) { Copy-Item "$mc\options.txt" "$tmp\options.mine" }
robocopy "$ov" "$mc" /E /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Copying the pack files failed (robocopy $LASTEXITCODE)" }
if ($keepOptions) {
  # keep your own settings, take only the pack's key bindings
  $packKeys = @{}; Get-Content "$ov\options.txt" | Where-Object { $_ -match "^key_" } | ForEach-Object { $packKeys[$_.Split(":")[0]] = $_ }
  $merged = Get-Content "$tmp\options.mine" | ForEach-Object { $k = $_.Split(":")[0]; if ($packKeys.ContainsKey($k)) { $packKeys[$k] } else { $_ } }
  Write-Lines "$mc\options.txt" $merged
}

# 4. Preset for this PC
function Set-Line($file, $pattern, $value) {
  if (-not (Test-Path $file)) { return }
  $c = Get-Content $file
  $c = $c | ForEach-Object { if ($_ -match $pattern) { $value } else { $_ } }
  Write-Lines $file $c
}
$dh = "$mc\config\DistantHorizons.toml"; $iris = "$mc\config\iris.properties"; $opt = "$mc\options.txt"
switch ($preset) {
  "lite" {
    Set-Line $dh '^\s*lodChunkRenderDistanceRadius\s*=' '				lodChunkRenderDistanceRadius = 768'
    Set-Line $dh '^\s*horizontalQuality\s*=' '				horizontalQuality = "MEDIUM"'
    Set-Line $dh '^\s*numberOfThreads\s*=' '		numberOfThreads = 4'
    Set-Line $iris '^maxShadowRenderDistance=' 'maxShadowRenderDistance=12'
    $lt = "$mc\shaderpacks\Everest-Summit-Shaders.zip.lite.txt"
    if (Test-Path $lt) { Copy-Item $lt "$mc\shaderpacks\Everest-Summit-Shaders.zip.txt" -Force }
    Set-Line $opt '^renderDistance:' 'renderDistance:8'
  }
  "min" {
    Set-Line $dh '^\s*lodChunkRenderDistanceRadius\s*=' '				lodChunkRenderDistanceRadius = 384'
    Set-Line $dh '^\s*horizontalQuality\s*=' '				horizontalQuality = "LOW"'
    Set-Line $dh '^\s*numberOfThreads\s*=' '		numberOfThreads = 2'
    Set-Line $iris '^enableShaders=' 'enableShaders=false'
    Set-Line $opt '^renderDistance:' 'renderDistance:6'
    Set-Line $opt '^simulationDistance:' 'simulationDistance:5'
  }
}

# 5. Instance settings: memory, Java, join Robin's server on launch
$mcv = $index.dependencies.minecraft; $flv = $index.dependencies.'fabric-loader'
$pack = @"
{
  "components": [
    { "uid": "org.lwjgl3", "version": "3.3.3", "dependencyOnly": true },
    { "uid": "net.minecraft", "version": "$mcv", "important": true },
    { "uid": "net.fabricmc.intermediary", "version": "$mcv", "dependencyOnly": true },
    { "uid": "net.fabricmc.fabric-loader", "version": "$flv" }
  ],
  "formatVersion": 1
}
"@
[IO.File]::WriteAllText("$inst\mmc-pack.json", $pack)
$cfgLines = @(
  "[General]", "ConfigVersion=1.3", "InstanceType=OneSix", "name=$InstName", "iconKey=default",
  "OverrideMemory=true", "MinMemAlloc=$min", "MaxMemAlloc=$max",
  "OverrideJavaArgs=true", 'JvmArgs="-XX:+UseG1GC -Dsun.nio.PageAlignDirectMemory=true"',
  "OverrideMiscellaneous=true", "JoinServerOnLaunch=true", "JoinServerOnLaunchAddress=$Server",
  "OverrideWindow=true", "LaunchMaximized=true"
)
if ($update -and (Test-Path "$inst\instance.cfg")) {
  # keep play time and anything else Prism stored, replace our keys
  $old = Get-Content "$inst\instance.cfg" | Where-Object { $_ -match "^(lastLaunchTime|lastTimePlayed|totalTimePlayed|JavaPath|JavaVersion|JavaArchitecture|JavaRealArchitecture|JavaVendor|JavaSignature|OverrideJavaLocation)=" }
  $cfgLines = $cfgLines + $old
}
Write-Lines "$inst\instance.cfg" $cfgLines
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue

# 6. Hand over
Step "Done"
Write-Host "Installed: $inst"
Write-Host "Preset $preset, memory $min-$max MB, joins $Server on launch."
Write-Host ""
Write-Host "Prism Launcher opens now. If it's your first time:" -ForegroundColor Yellow
Write-Host "  1. Click Accounts (top right) > Manage Accounts > Add Microsoft and sign in with YOUR Minecraft account."
Write-Host "  2. Double-click '$InstName'. The first start takes a few minutes (Java and mods download)."
Write-Host "  3. If Windows asks whether Java may use the network, allow it on private networks (voice chat)."
Write-Host "  4. Send Robin your Minecraft username for the whitelist."
Write-Host "Run this installer again any time Robin says there's an update."
Start-Process $prismExe
