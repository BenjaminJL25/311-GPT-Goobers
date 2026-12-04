# Python level designer

From the project folder, run:

```text
python tools/level_designer.py
```

Python 3.10+ with Tkinter is required. Tkinter is included with the standard Windows Python installer; no pip packages are needed. The editor was tested with Python 3.15 and Tk 9 on Windows.

The editor loads the current project layouts, rather than resetting them to bundled examples. Choose a game at the top:

| Game | Editable content |
| --- | --- |
| Run from Verity | Maze walls, player start, chasing enemy, patrol start, five gems and exit |
| Tank Duel | Drag rectangular cover, place both tank starts; right-click removes cover |
| Pulse Dash | Move three spikes on the timeline; change repeat distance, three speeds and finish count |
| Elemental Duo | Paint all eight room maps; place blue, orange and gold gems |

Select a tool and click or drag on the canvas. Right-click erases tiles/cover. Ctrl+Z undoes a stroke. Scrollbars let you move through longer runner timelines. Tank rectangles snap to eight-pixel increments. For Pulse Dash, click **Update settings** after changing the number fields. Bright spikes show the initial pattern; dim spikes show its next repetition.

Elemental Duo retains the existing player starts, exits, pressure plates, gate modes, ownership rules, titles and hints. Editing tiles can change how those puzzles work, so test each edited room. The editor does not edit Dodge waves, Sky Hop pipe generation, tower-defense paths, chat or Morse Lab.

## Save and use a level

### Replace the maze with your Python editor output

Launch the editor, click **Open JSON**, and select your saved maze JSON. Click **Write to Verilog** and confirm the displayed destination files. This directly updates `game_maze.v` and regenerates `maze_routes.v` in `Project.srcs/sources_1/new/games/`. No manual copying is required. If you already used **Export RTL copy**, copy both of those exported files into that directory together instead. Rebuild and program the bitstream in Vivado afterward.

### Edit Elemental Duo

Choose **Elemental Duo** in the game dropdown and select a **Room** from 1 to 8. Paint platforms, hazards, gates and colored tiles, or place the three gems. **Write to Verilog** writes all eight rooms directly into `elemental_rooms.v`, preserving the existing starts, exits and pressure-plate logic. The chat module is unrelated to these level layouts.

1. **Validate** checks the layout and verifies that its source format can still be exported. Fix any reported errors.
2. **Save JSON** writes the selected game's layout as JSON; **Open JSON** loads it again. Elemental Duo documents contain all eight rooms. Invalid layouts must be corrected before saving/exporting.
3. **Export RTL copy** writes replacement Verilog files into a folder you choose. It does not update the project automatically.
4. **Write to Verilog** updates the current game's project sources after confirmation. All affected original files and the level document are saved in a timestamped `level_backups/` folder first. Maze updates include a newly generated shortest-path routing ROM.
5. Rerun relevant simulations and rebuild/program the FPGA bitstream in Vivado. The board does not load JSON files directly.

To restore a previous layout, copy the backed-up Verilog files back into `Project.srcs/sources_1/new/games/` and rebuild. Do not rerun the original maze generator after applying a custom maze unless you intend to restore its generated map. Existing directed gameplay tests may assume original positions or routes and will need updating for custom layouts.

## What validation proves

Maze boundaries stay closed; gems are distinct; all floor cells and objectives connect to the player. Tank starts have clearance from walls, cover and one another. Runner spacing includes the repeat seam and leaves time for a full jump at the fastest configured speed. Elemental room dimensions, floor, spawn/exit clearance and gem positions are checked.

Validation does not prove maze survival, puzzle solvability, tank balance, or FPGA resource/timing feasibility. More maze floor cells increase the routing ROM size. The runner uses the existing three-slot repeating pattern, with speed transitions after 10 and 20 cleared spikes.

## Tests

```text
python -m unittest discover -s tools -p test_level_designer.py -v
```

Tests cover imports from the live project, export/reimport for each game, JSON loading, rejected layouts, maze routing, backups, unsupported source formats, and real Tk canvas rendering/editing/undo. Test exports use temporary copies; they do not modify the game's source files.
