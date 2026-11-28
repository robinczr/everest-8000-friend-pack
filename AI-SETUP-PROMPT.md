# Prompt to paste into your AI assistant

Copy everything inside the box into the AI on your computer (one that can run commands, e.g. Claude Code, Codex, Cursor).

```text
Set up Minecraft so I can join my friend Robin's modded server. Do every step yourself, but stop and ask me whenever I need
to sign in, approve a prompt, or tell you something. Work in this order and tell me briefly what you did after each step.

GOAL: Prism Launcher with the "Everest 8000 (Robin's server)" modpack installed, enough memory set, and the game launching
straight into Robin's server.

1. Detect my OS, CPU and total RAM.
2. Install Prism Launcher (free, open source, https://prismlauncher.org):
   - Windows: winget install --id PrismLauncher.PrismLauncher -e
   - macOS: brew install --cask prismlauncher   (if Homebrew is missing, download the .dmg from https://prismlauncher.org/download/mac)
   - Linux: flatpak install -y flathub org.prismlauncher.PrismLauncher
3. Download the modpack file (about 36 MB):
   https://github.com/robinczr/everest-8000-friend-pack/releases/latest/download/Everest-8000-friend.mrpack
   Save it somewhere simple (Downloads).
4. Open Prism Launcher once. Ask me to sign in: Accounts (top right) > Manage Accounts > Add Microsoft, using MY
   Minecraft Java account. Wait until I confirm. Never type my password yourself.
5. Import the modpack: in Prism, Add Instance > Import > choose the .mrpack file > OK. (CLI alternative while Prism is
   closed: prismlauncher --import "<path to .mrpack>".) Prism downloads about 20 mods; wait until it finishes.
   The instance is called "Everest 8000 (Robin's server)".
6. Memory: right-click the instance > Edit > Settings > Java > tick Memory and set
   - RAM 32 GB or more: min 4096 MB, max 8192 MB
   - RAM 16 GB: min 2048, max 6144
   - RAM under 16 GB: min 2048, max 4096, and tell me the game may struggle (shaders can be turned off in-game:
     Options > Video Settings > Shader Packs > OFF).
   If Prism asks to download Java 21, say yes (Settings > Java > Auto-detect/Download if needed).
7. Server address: stallion-tent.tun.ply.gg:14846 (from anywhere). Only on Robin's own Wi-Fi: 10.0.0.76
   Then make the instance join it on launch: right-click instance > Edit > Settings > Miscellaneous (or "Launch")
   > "Join server on launch" = ON, address = the server address. (If editing files instead: close Prism completely, then in
   the instance's instance.cfg, under the [General] section, set JoinServerOnLaunch=true and
   JoinServerOnLaunchAddress=<address>. Keys under any other section are ignored.)
8. Tell me my exact Minecraft username (shown in Prism's account list) so I can send it to Robin for the whitelist.
   Joining fails with "You are not whitelisted" until he adds me.
9. Launch the instance. The first start takes a few minutes. If Windows asks whether Java may use the network, allow
   it on private networks (needed for voice chat). On macOS, allow microphone access for voice chat.
10. If it fails, read the latest log (instance folder > minecraft > logs > latest.log, or Prism's log window) and fix
   it. Common fixes: "mod mismatch / incompatible" means re-download the newest .mrpack from the link above and re-import;
   "out of memory" means lower the max memory a step; a black screen with shaders means turning shaders off.
   Do NOT add, remove or update any mods. The server needs exactly these versions.

When done, give me a 5-line summary: installed, memory set, server address, my username, anything that didn't work.
```

## Keys in game
- `V`: voice chat settings (proximity voice is on: people near you hear you), `N` mute
- Expedition Radio (walkie-talkie): hold the radio in your hand and talk to transmit; carry one anywhere in your inventory to hear others
- Hold `R` for the Expedition wheel (route map, trail guide, headlamp, goggles, hood) · `M` route map · `B` backpack · `C` zoom
