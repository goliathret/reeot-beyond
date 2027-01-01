# Beyond

A mod for EdgeOfTimeRecomp's 2.0 update. Two suits with comic shaders and shadows, with adjustable framerates (default 18 steps).

Both are in the **Bonus Gallery**, at the end of **Amazing's Suits** and **2099's Suits**. Their settings are in
**Options > Mods**.

## Install

Put the folder `reeot_beyond` from the [latest release](../../releases/latest) into the folder `mods` of the game. The
release has nothing of the game in it. PBP has a model of its own, and MBO is made from your own copy.

## Build

This mod accesses content from the original game, hence the build process requires you to extract the necessary content before building.

```powershell
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DREEOT_DIR=<source of the game> -DREEOT_GAME_DATA=<folder of your game>
cmake --build build --target extract
cmake --build build
```

The mod is then in `build/mods/reeot_beyond`. [extract/main.cpp](extract/main.cpp) puts the models, textures and surfaces
into [assets](assets), and [src/main.cpp](src/main.cpp) makes the pak from there. A file that you changed stays. Delete it
to get the original back.

PBP has a model and textures of its own in [content/models](content/models), also for the first two torn states. Change them
there, as the build puts them over those in `assets`.

Without `-DREEOT_GAME_DATA` the build needs no files of the game and makes the mod of the release.

What is in `assets` belongs to the owner of the game. Keep it, and the mod that you build with it, to yourself.

## Change the suits

Build the mod yourself and open its `reeot_beyond.pkz` in [PKZ GUI](https://github.com/Graine25/pkzgui). The textures, models and the shader are in the
same libraries as in the packages of the game. Put your own in place of one and save. The game shows it right away.
