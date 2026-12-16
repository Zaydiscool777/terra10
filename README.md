how's it going?
> a platformer in haskell. learning that language rn
--------------------------------------------------------------
...

Controls (main):
- arrow keys to move
- q to go to level menu
- esc or use OS method to exit
- r to reset (this was removed but is now added back!)

Controls (editor):
- arrow keys to move
- 0 or space to delete a tile
- 1-7 to place a tile of that character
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

things i have added since the beginning:
- player
- tilemap
- wall collision
- end portal
- levels
- level menu
- main menu
- start portal
- enemies
- enemy walls (walls only enemies use)
- flipped enemies
- keys
- checkpoints

...
