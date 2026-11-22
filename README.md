# ClairObscurArchipelagoRandomizer
A Clair Obscur : Expedition 33 mod for the Archipelago multi-game randomizer system

# APWorld

[Here](https://github.com/Demorck/ClairObscur_APWorld/releases)


# Setup Guide

- [English setup guide](https://github.com/Demorck/ClairObscur_APWorld/blob/main/worlds/clair_obscur/docs/setup_en.md)
- [French setup guide](https://github.com/Demorck/ClairObscur_APWorld/blob/main/worlds/clair_obscur/docs/setup_fr.md)

# I found a bug
### Who i need to ping ?
Yes, it's common. The client is currently in alpha. You can ping me (Demorck) in the AP Dark Server in [this channel](https://discord.com/channels/1085716850370957462/1371907053626593301) on [this server](https://discord.gg/Sbhy4ykUKn).
There are also logs here: `\Expedition 33\Sandfall\Content\Paks\LogicMods\ClairObscurRandomizer_data\Logs`

### The game crashes
The game crashes perdiodically for no reasons. I need to understand why it happens but for now, just relaunch the game. **Do not play by moving the error out of the way, you may lose progress**. The rando is in alpha. It's a lot of work to understand how the game handles things, etc. Don't be rude of course ! 


# Contributing

The mod has two parts:
- the Lua scripts (`Scripts/`), loaded by UE4SS ;
- the Blueprints (`Blueprints/`), cooked in a `.pak` and loaded by the BPModLoader of UE4SS.

If you only touch the Lua side, you don't need Unreal Engine at all.

## Blueprints setup

`Blueprints/` is a stripped Unreal project. It contains the mod and some stubs of the game assets the mod use.
A stub is an empty thing with the same path and name than the real asset, so the Blueprints can compile in the
editor. In game, the real asset is loaded instead.

1. Install **Unreal Engine 5.4** from the Epic Games Launcher. Not 5.5 or newer : the game is built with 5.4 and the
   assets won't open
2. Open `Blueprints/Sandfall.uproject`. The project must be named `Sandfall` like the game, don't rename it
3. The first opening is slow, it's normal (it's Unreal Engine after all)

The mod lives in `Content/Mods/ClairObscurRandomizer`. Everything else in `Content/` is stubs.

## Building the pak

1. `Platforms > Windows > Package Project` and pick an output folder (outside the repo is better)
2. In `<output>/Windows/Sandfall/Content/Paks/`, take the 3 files of the chunk 67: `pakchunk67-Windows.pak`,
   `pakchunk67-Windows.ucas` and `pakchunk67-Windows.utoc`
3. Rename them to `ClairObscurRandomizer.pak`, `.ucas` and `.utoc` and copy them in
   `Expedition 33/Sandfall/Content/Paks/LogicMods/`.

**Never copy the chunk 0 in the game.** It contains the stubs and they would replace the real game files.

The chunk 67 comes from `FEUR` (a `PrimaryAssetLabel` at the root of the mod). Don't delete it or the mod goes in
chunk 0 with the stubs.

## Rules

- Never commit an asset extracted from the game (FModel, umodel...). Textures, fonts, sounds etc belong to Sandfall.
  If your Blueprint need one, import a placeholder at the same path (a tiny plain color png is enough)
- Need a new game asset in a Blueprint ? Create a stub at the exact same path (`/Game/...`) with the same name and
  add only the variables/functions you use, with the same names and types than in the game (FModel or the Live
  View of UE4SS show them)
- `.uasset` files are binary and git can't merge them. If you want to modify a Blueprint, explain it in the PR please