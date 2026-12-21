FissOS for CC:Tweaked
===

*(not really an OS, though)*

![Screenshot 1: FissOS running normally](normal.png)

![Screenshot 2: FissOS scrams the reactor when it gets dangerous](halted.png)

This is a Lua script for CC:Tweaked computer. It allows you to display the status of a Mekanism fission reactor,
and controls its limits so it can automatically stop without having to design redstone circuits.

## Environment requirements

This script is tested and able to run on the following game and mod versions. Older versions might not work.

|                Game / Mod                 |  Version   |
| :---------------------------------------: | :--------: |
|                 Minecraft                 |   1.20.1   |
|                 NeoForge                  |  21.1.264  |
| Mekanism (including Generators extension) | 10.7.19.85 |
|                CC: Tweaked                |  1.120.2   |

## Usage

To use this script you can follow the steps below.

1. Enter a world, place a computer and start it at least once. You can run command `id` to get the computer's id value.
2. Connect this computer to a **screen** (at least 3 * 2 blocks large. I recommend **advanced monitor** as it supports colors)
   and a Mekanism **fission reactor** (to be specific, a **Fission reactor logic adapter** block inside the multiblock structure).
   Optionally, you can connect an extra **Redstone relay**, so when the reactor fails it can output a redstone signal as an alert.
3. Place this script under the folder of this computer, namely `saves/<save folder>/computercraft/computer/<id>`. Let's say you
   have placed it under the root folder of this computer and kept its file name `fissos.lua`.
4. Return to the game, click the computer and run `fissos.lua`. If it isn't able to start, check the terminal or the connected screen for reason
   (screen too small, reactor not formed, etc.), terminate the program with `Ctrl + T` and start again.

You can quickly start / stop the reactor and set multiple limits via touching the screen. Click the **ACTIVATED** / **STOPPED** label on top to
turn on / off the reactor. Click the left / right end of progress bars with `-/+` sign to tweak its limit, so when any of the values reaches
the limit, the reactor is scrammed.