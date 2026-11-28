# Everest 8000: client pack for Robin's server

A Minecraft 1.21.1 (Fabric) modpack for climbing Everest on Robin's server: a real-terrain Everest map, route map, altitude
body system (stamina, warmth, oxygen), weather forecasts, ice climbing, natural disasters, altitude illusions, proximity voice
chat and expedition radios.

## Quick start (one step, no AI needed)
- **Windows:** download [Install-Everest-Windows.bat](../../releases/latest/download/Install-Everest-Windows.bat) and
  double-click it (if Windows warns, More info > Run anyway). Or paste into PowerShell:
  `irm https://raw.githubusercontent.com/robinczr/everest-8000-friend-pack/main/install-windows.ps1 | iex`
- **Mac:** paste into Terminal:
  `curl -fsSL https://raw.githubusercontent.com/robinczr/everest-8000-friend-pack/main/install-mac.sh | bash`

The installer sets up Prism Launcher, downloads the pack, picks settings that fit your computer (full, lite or min:
weaker PCs get lighter far-view and shadows, or no shaders), sets the memory and makes the game join Robin's server.
You only sign in with your Microsoft account in Prism and press Launch. **Run it again whenever Robin says there's an
update**: it keeps your worlds and settings.

To force a preset: Windows `$env:EVEREST_PRESET="lite"` before the command; Mac `... | EVEREST_PRESET=lite bash`.

## Other ways
- **With an AI assistant:** paste the prompt from [AI-SETUP-PROMPT.md](AI-SETUP-PROMPT.md) into it.
- **By hand:** install [Prism Launcher](https://prismlauncher.org), sign in with your Minecraft Java account, then
  Add Instance > Import > the `.mrpack` from the [latest release](../../releases/latest). Join the address Robin gives you.
  Send Robin your Minecraft username for the whitelist.

## Keys
Vanilla keys, plus: hold **R** for the Expedition wheel (map, trail guide, headlamp, goggles, hood), **M** route map,
**B** backpack, **V** voice chat (**N** mute), **C** zoom. New players start at the outfitter by the Lukla airstrip:
take a kit from a locker and read the guide book inside.

## What's inside the .mrpack
- 18 public mods and the shader pack are **downloaded from Modrinth** by the launcher (not re-hosted here).
- Our own files: the Everest Expedition and Everest Radio mods, the EverestCold resource pack, configs and shader settings.

## Credits and licences
- Based on the [Everest 8000](https://github.com/nyaaarc/everest-8000) pack by nyaaarc. Everest Radio and Everest
  Expedition are GPL-3.0; this build of Everest Expedition adds Robin's server features (source available on request).
- Shaders: [Complementary Reimagined](https://www.complementary.dev/) by Complementary Development. The original pack is
  downloaded unmodified from Modrinth. Our small Everest Shader Kit mod contains only our own edits (sky, stars, clouds,
  altitude colour) and applies them on your computer when the game starts, creating "Everest-Summit-Shaders.zip".
  This repository does not host Complementary's files.
- All other mods belong to their authors and are fetched from their Modrinth pages.
