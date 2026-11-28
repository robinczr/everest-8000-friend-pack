#!/bin/bash
# Everest 8000 one-step installer for macOS (also updates an existing install).
# Run in Terminal:  curl -fsSL https://raw.githubusercontent.com/robinczr/everest-8000-friend-pack/main/install-mac.sh | bash
# Optional:         curl -fsSL ... | EVEREST_PRESET=lite bash      (full | lite | min; default: picked from your Mac)
set -euo pipefail
PACK_URL="${EVEREST_PACK_URL:-https://github.com/robinczr/everest-8000-friend-pack/releases/latest/download/Everest-8000-friend.mrpack}"
SERVER="stallion-tent.tun.ply.gg:14846"
INST_NAME="Everest 8000 (Robin's server)"
step() { printf '\n\033[36m== %s\033[0m\n' "$1"; }

step "Checking your Mac"
RAM=$(( $(sysctl -n hw.memsize) / 1073741824 ))
ARCH=$(uname -m)
PRESET="${EVEREST_PRESET:-}"
if [ -z "$PRESET" ]; then
  if [ "$ARCH" = arm64 ] && [ "$RAM" -ge 16 ]; then PRESET=full
  elif [ "$RAM" -ge 12 ]; then PRESET=lite
  else PRESET=min; fi
fi
if   [ "$RAM" -ge 32 ]; then MIN=4096; MAX=8192
elif [ "$RAM" -ge 16 ]; then MIN=2048; MAX=6144
elif [ "$RAM" -ge 10 ]; then MIN=2048; MAX=4096
else MIN=1536; MAX=3072; fi
echo "RAM ${RAM} GB, $ARCH. Preset: $PRESET, game memory $MIN-$MAX MB"

step "Installing Prism Launcher"
APP=""
for a in "/Applications/Prism Launcher.app" "$HOME/Applications/Prism Launcher.app"; do [ -d "$a" ] && APP="$a"; done
if [ -z "$APP" ]; then
  if command -v brew >/dev/null 2>&1; then brew install --cask prismlauncher || true; fi
  for a in "/Applications/Prism Launcher.app" "$HOME/Applications/Prism Launcher.app"; do [ -d "$a" ] && APP="$a"; done
fi
if [ -z "$APP" ]; then
  URL=$(curl -fsSL -H "User-Agent: everest-installer" https://api.github.com/repos/PrismLauncher/PrismLauncher/releases/latest \
        | grep -o '"browser_download_url": *"[^"]*macOS[^"]*\.zip"' | grep -v -i legacy | head -1 | sed 's/.*"\(https[^"]*\)"/\1/')
  [ -n "$URL" ] || { echo "Couldn't find Prism Launcher. Install it from https://prismlauncher.org/download and run this again."; exit 1; }
  T=$(mktemp -d); curl -fsSL -o "$T/prism.zip" "$URL"
  DEST=/Applications; [ -w "$DEST" ] || { DEST="$HOME/Applications"; mkdir -p "$DEST"; }
  ditto -x -k "$T/prism.zip" "$DEST"; rm -rf "$T"
  APP="$DEST/Prism Launcher.app"
else echo "Already installed."; fi
DATA="$HOME/Library/Application Support/PrismLauncher"
[ -n "${EVEREST_NO_LAUNCH:-}" ] || osascript -e 'quit app "Prism Launcher"' >/dev/null 2>&1 || true
mkdir -p "$DATA/instances"
CFG="$DATA/prismlauncher.cfg"; [ -f "$CFG" ] || echo "[General]" > "$CFG"
for k in AutomaticJavaDownload AutomaticJavaSwitch; do grep -q "^$k=" "$CFG" || echo "$k=true" >> "$CFG"; done

step "Downloading the Everest modpack"
INST=""
for d in "$DATA"/instances/*/; do grep -q "^name=Everest 8000 (Robin" "$d/instance.cfg" 2>/dev/null && INST="${d%/}" && break; done
UPDATE=1; [ -n "$INST" ] || { INST="$DATA/instances/Everest8000"; UPDATE=0; }
MC="$INST/minecraft"; mkdir -p "$MC/mods"
T=$(mktemp -d)
curl -fSL --progress-bar -o "$T/pack.mrpack" "$PACK_URL"
mkdir "$T/x"; ditto -x -k "$T/pack.mrpack" "$T/x"
osascript -l JavaScript -e 'function run(a){var j=JSON.parse($.NSString.stringWithContentsOfFileEncodingError(a[0],4,null).js);
  return j.files.map(function(f){return [f.hashes.sha1,f.downloads[0],f.path].join("\t")}).join("\n")+"\nDEP\t"+j.dependencies.minecraft+"\t"+j.dependencies["fabric-loader"]}' \
  "$T/x/modrinth.index.json" > "$T/files.tsv"
rm -f "$MC"/mods/*.jar
TOTAL=$(grep -vc '^DEP' "$T/files.tsv"); N=0
while IFS=$'\t' read -r SHA URL P; do
  [ "$SHA" = DEP ] && { MCV="$URL"; FLV="$P"; continue; }
  N=$((N+1)); OUT="$MC/$P"; mkdir -p "$(dirname "$OUT")"
  if [ ! -f "$OUT" ] || [ "$(shasum "$OUT" | cut -d' ' -f1)" != "$SHA" ]; then
    echo "  [$N/$TOTAL] $(basename "$P")"
    curl -fsSL -o "$OUT" "$URL"
    [ "$(shasum "$OUT" | cut -d' ' -f1)" = "$SHA" ] || { echo "Download check failed for $P"; exit 1; }
  fi
done < "$T/files.tsv"

# our own files (mods, configs, resource pack, shader settings)
KEEP=0; [ "$UPDATE" = 1 ] && [ -f "$MC/options.txt" ] && { cp "$MC/options.txt" "$T/options.mine"; KEEP=1; }
ditto "$T/x/overrides" "$MC"
if [ "$KEEP" = 1 ]; then  # keep your own settings, take only the pack's key bindings
  awk -F: 'NR==FNR { if ($1 ~ /^key_/) k[$1]=$0; next } { s[$1]=1; print (($1 in k) ? k[$1] : $0) } END { for (x in k) if (!(x in s)) print k[x] }' "$MC/options.txt" "$T/options.mine" > "$T/options.new"
  cp "$T/options.new" "$MC/options.txt"
fi

setline() { [ -f "$1" ] || return 0; awk -v pat="$2" -v val="$3" '{ if ($0 ~ pat) print val; else print }' "$1" > "$1.tmp" && mv "$1.tmp" "$1"; }
DH="$MC/config/DistantHorizons.toml"; IRIS="$MC/config/iris.properties"; OPT="$MC/options.txt"
case "$PRESET" in
  lite) setline "$DH" '^[ \t]*lodChunkRenderDistanceRadius[ \t]*=' '				lodChunkRenderDistanceRadius = 768'
        setline "$DH" '^[ \t]*horizontalQuality[ \t]*=' '				horizontalQuality = "MEDIUM"'
        setline "$DH" '^[ \t]*numberOfThreads[ \t]*=' '		numberOfThreads = 4'
        setline "$IRIS" '^maxShadowRenderDistance=' 'maxShadowRenderDistance=12'
        [ -f "$MC/shaderpacks/Everest-Summit-Shaders.zip.lite.txt" ] && cp "$MC/shaderpacks/Everest-Summit-Shaders.zip.lite.txt" "$MC/shaderpacks/Everest-Summit-Shaders.zip.txt"
        setline "$OPT" '^renderDistance:' 'renderDistance:8' ;;
  min)  setline "$DH" '^[ \t]*lodChunkRenderDistanceRadius[ \t]*=' '				lodChunkRenderDistanceRadius = 384'
        setline "$DH" '^[ \t]*horizontalQuality[ \t]*=' '				horizontalQuality = "LOW"'
        setline "$DH" '^[ \t]*numberOfThreads[ \t]*=' '		numberOfThreads = 2'
        setline "$IRIS" '^enableShaders=' 'enableShaders=false'
        setline "$OPT" '^renderDistance:' 'renderDistance:6'
        setline "$OPT" '^simulationDistance:' 'simulationDistance:5' ;;
esac

cat > "$INST/mmc-pack.json" <<EOF
{
  "components": [
    { "uid": "org.lwjgl3", "version": "3.3.3", "dependencyOnly": true },
    { "uid": "net.minecraft", "version": "$MCV", "important": true },
    { "uid": "net.fabricmc.intermediary", "version": "$MCV", "dependencyOnly": true },
    { "uid": "net.fabricmc.fabric-loader", "version": "$FLV" }
  ],
  "formatVersion": 1
}
EOF
{
  printf '%s\n' "[General]" "ConfigVersion=1.3" "InstanceType=OneSix" "name=$INST_NAME" "iconKey=default" \
    "OverrideMemory=true" "MinMemAlloc=$MIN" "MaxMemAlloc=$MAX" \
    "OverrideJavaArgs=true" 'JvmArgs="-XX:+UseG1GC -Dsun.nio.PageAlignDirectMemory=true"' \
    "OverrideMiscellaneous=true" "JoinServerOnLaunch=true" "JoinServerOnLaunchAddress=$SERVER" \
    "OverrideWindow=true" "LaunchMaximized=true"
  [ "$UPDATE" = 1 ] && [ -f "$INST/instance.cfg" ] && grep -E '^(lastLaunchTime|lastTimePlayed|totalTimePlayed|JavaPath|JavaVersion|JavaArchitecture|JavaRealArchitecture|JavaVendor|JavaSignature|OverrideJavaLocation)=' "$INST/instance.cfg" || true
} > "$T/instance.cfg"
mv "$T/instance.cfg" "$INST/instance.cfg"
rm -rf "$T"

step "Done"
echo "Installed: $INST"
echo "Preset $PRESET, memory $MIN-$MAX MB, joins $SERVER on launch."
echo
printf '\033[33mPrism Launcher opens now. If it is your first time:\033[0m\n'
echo "  1. Accounts (top right) > Manage Accounts > Add Microsoft, sign in with YOUR Minecraft account."
echo "  2. Double-click '$INST_NAME'. The first start takes a few minutes (Java and mods download)."
echo "  3. Allow microphone access when macOS asks (voice chat)."
echo "  4. Send Robin your Minecraft username for the whitelist."
echo "Run this again any time Robin says there's an update."
[ -n "${EVEREST_NO_LAUNCH:-}" ] || open "$APP"
