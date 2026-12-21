look at this!
> a platformer in haskell. learning that language rn
--------------------------------------------------------------
in this update, i have made it so that you die when you fall too much.
this makes it so you don't have to restart from this unsavable position.
there is also a counter for how many keys you need to collect to
be able to enter the exit portal.
in addition, i have added a spike tile that can also kill you like the enemies.
however, unlike them, it is stationairy, so it is useful as a boundary.
it is also a lot bigger than enemies.
there is also a pause menu now, so you can take a break
in the middle of a long level (although the levels provided aren't that long!).

it seems i haven't added checkpoints yet, so now i have added those.
when you die, the game now uses an extra item in LevelData, chkpt.
this allows the use of checkpoints in the game, rather than just the start position.

finally, there has also been an update to the level editor.
now, instead of printing the load data, it saves it to a file.
this also allows it to read from files, allowing levels to be saved and loaded.
in the future, this could bring up the oppurtunity
to save other data to a level, like best times.

Controls (main):
- arrow keys to move
- q to go to level menu
- esc or use OS method to exit
- r to reset
- p to pause

Controls (editor):
- on start, type the name of the file in `levels/`.
- arrow keys to move
- 0 or space to delete a tile
- 1-9 to place a tile of that character
  - it makes more sense to those who know what they map to
- esc or use OS method (like gui, not `kill`) to exit and print data

How to run (main): it's an elf executable, so on linux:
- go to releases
- download file
- decompress using `unzip`
- `chmod +x` the executable
- `./[file]` the executable

note: that is a dash not a dot

for the editor, I insist that you build from source.
it is not quite made for all users yet.
- use `stack build edit-exe` when you have the source.
- the executable may show somewhere around
  `.stack-work/dist/.../.../build/edit-exe/edit-exe`
- it would probably already have the `+x` flag on!

---
the checkpoint image is used from Scratch under: Creative Commons Attribution-Share Alike 2.0 Generic

the whole image is the hitbox for these spikes!
and yes, the level is possible.

![hard level](image.png)

![pause menu](image-1.png)
