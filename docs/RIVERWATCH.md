# Riverwatch integration

Riverwatch replaces Balloon Bastion on selector **SW3–SW0 = 0010**. It opens in planning mode, with three campaign maps, four progressively unlocked tower types, up to 20 towers, terrain restrictions, upgrades and a full-screen HUD.

| Controls | Action |
| --- | --- |
| WASD / arrows | Move the tile cursor; hold to repeat |
| Q / E | Select tower blueprint |
| Enter | Build, inspect, upgrade, retry, or advance the campaign |
| U | Inspect the selected tower |
| Z / X | Cycle deployed towers |
| Space | Start a wave |
| Escape | Close the inspection panel |
| P | Pause/resume Riverwatch |
| R | Restart the campaign |

Gold belongs to the campaign; the shared arcade score earns 5 per defeated enemy, 50 per ordinary wave clear, 200 per map clear, and 500 for the campaign victory.

## Supplied files

The supplied filenames did not match their contents. The source was integrated under its actual module/package names:

| Original upload | Contents now used in the project |
| --- | --- |
| `vga_timing.v` | `td_pkg.sv`: game types, campaign maps and stats |
| `td_pkg.sv` | `td_art.sv`: sprite artwork |
| `td_scene.sv` | `td_game.sv`: campaign engine, with shared-score pulses added |
| `tower_defense_top.dcp` | `td_scene.sv`: scene renderer and trace RAM; the upload was text source, not a compiled checkpoint |
| `tower_defense_top.sv` | `td_hud.sv`: full-screen HUD |
| `td_game.sv` | `td_font.sv`: its font, renamed to avoid the arcade font module |
| `td_hud.sv` | Standalone keyboard decoder; replaced by the arcade keyboard adapter |
| `tb_campaign.sv` | Standalone VGA timing, not a testbench; its early-blank frame event was added to the arcade timing module |
| `run_all.tcl` | Standalone top-level Verilog, not Tcl; replaced by the arcade adapter |

Integrated sources live in `Project.srcs/sources_1/new/games/`. The former tower-defense implementation and loose uploaded copies have been removed. The existing shared VGA and keyboard modules remain in use for the other games.

Riverwatch bypasses the generic arcade HUD. Its scene and HUD both have two pipeline stages, so sync and blanking are delayed to match. Trace-RAM updates begin at the start of vertical blanking, while other games retain their existing frame enables. Riverwatch owns P/Escape handling; global reset and R still work through the arcade.

## Validation

The project and project-creation script include the SystemVerilog packages, modules and new tests. In Vivado, run:

```tcl
source tools/run_riverwatch.tcl
```

The script runs `tb_riverwatch`, `tb_riverwatch_integration`, `tb_gameplay` and `tb_points`. Tests cover build/inspect/upgrade, controls, pause, directed campaign transitions, scoring pulses, full-screen HUD selection, and pipeline alignment. They are not an exhaustive campaign playthrough.

No Vivado/HDL simulator was available during integration. Source checks do not prove simulation correctness, synthesis resource fit, timing closure or board behavior; run the tests and rebuild the complete arcade bitstream before programming.
