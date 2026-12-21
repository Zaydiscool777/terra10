I read through the code ([Types.hs](src/Types.hs), [Lib.hs](src/Lib.hs), [Elm.hs](src/Elm.hs), [Data_.hs](src/Data_.hs)). Here are features that fit how the game is built now. The times are rough guesses for someone still learning Haskell, and together they come to about 10 hours.

## Suggested additions

| # | Feature | Est. | Why it fits |
|---|---------|------|-------------|
| 1 ✅ | **Death when you fall off the map** | 0.5h | Right now, if you fall out of the level you keep falling forever. In `inputted`, check whether `ppos._y` is below `length rows * tilesLen` and send the player back to `_chkpt`, the same way `chkenems` does. |
| 2 ✅ | **HUD** (level number, keys left, death count) | 1h | Draw it after `endMode2D` in `view'` so it stays fixed on screen and doesn't move with the camera. Adding `_deaths :: Int` to `LevelData` is good practice with lenses. |
| 3 ✅ | **Spikes / hazard tile** (e.g. `'9'`) | 1h | Uses the same pattern as `chkpts`: find tiles of one character and test them with `chkpsq`. You'd also need a texture and a number key for it in the editor. |
| 4 ✅ | **Load levels from files** instead of the hardcoded `load` | 2h | This is the biggest quality-of-life change. Put levels in `levels/*.txt`, read them in `init'`, and store them in `Persistent`. The editor could then **save** to a file instead of printing. You'd learn `IO`, `readFile`, and how to pass loaded data through pure code, because `ixtiles` and `tiles` are currently global constants and would need refactoring. |
| 5 | **Moving platforms** | 2h | Your enemies already move and bounce off `'5'` walls. A platform is close to an enemy that moves sideways, ignores gravity and can be stood on, but the player has to move along with it. That last part is the tricky bit. |
| 6 | **Doors that need keys** | 1h | Right now keys only gate the end portal. A door tile (`'0'` or a letter) that acts like a wall until all keys are collected would plug into `move`'s wall list `l'`. |
| 7 | **Level timer + best times** | 1.5h | Use `getFrameTime` or count ticks, show it on the HUD, and save best times per level to a file (this builds on #4's file I/O). |
| 8 | **Sound effects** (jump, key pickup, death, portal) | 1h | h-raylib has `loadSound` and `playSound`. Load the sounds into `Persistent`. The catch is that `upd` and `inputted` are pure, so you'd need to return "events" from the update and play them in `view'` or `tick`. That's a good lesson in keeping side effects out of pure code. |

**Total: about 10h.**

## If you'd rather swap some out
- **Coyote time / jump buffering** (~1h): makes the platforming feel noticeably better.
- **Camera smoothing** (~0.5h): ease the camera toward the player instead of locking onto them.
- **Pause menu** ✅ (~1h): a new `Paused LevelData Persistent` constructor in `Model`.
- **Bouncy / jump-pad tile** (~0.5h).

## Suggested order
Do #1 and #2 first because they're quick. Then do #4, since it simplifies making levels and sets up #7. After that, pick whichever you like from the rest.

I can write a step-by-step plan for any of these or start building one with you.