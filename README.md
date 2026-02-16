# TransmuteTimer

Turtle WoW (1.12) addon for tracking elemental transmutes. Shows a compact timer box, optional screen flash, and optional big ready text when the cooldown completes.

## Features
- Tracks: Transmute: Elemental Fire / Water / Earth
- Starts timer on successful "You create Elemental X." chat message
- Countdown display with customizable alpha and scale
- Optional screen flash and big ready text
- Movable timer box with lock/unlock and saved position
- Lightweight in-game settings panel (`/ttconfig`)

## Install
1. Download or clone this repo.
2. Copy the `TransmuteTimer` folder into:
   `TurtleWoW/Interface/AddOns/`
3. Launch the game and enable the addon.

## Commands
- `/ttconfig` Open settings panel
- `/ttboxalpha 0-100` Set box transparency
- `/ttboxscale 50-200` Set box scale
- `/ttboxon` Enable box
- `/ttboxoff` Disable box
- `/ttboxlock` Lock box position
- `/ttboxunlock` Unlock box position
- `/ttbigwarning` Toggle big ready text
- `/ttflash` Trigger flash test

## Notes
- This addon targets Turtle WoW (WoW 1.12). It avoids modern Lua features that are unreliable in 1.12.
- The timer starts when the client prints "You create Elemental X.".

## Credits
Created by Motguts.
