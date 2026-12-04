# Pixel Arcade V7 — Eight games and Morse Lab, no gambling

EC311 digital logic project for **Digilent Nexys 4 DDR / Artix-7 XC7A100T**. Original arcade-style raster graphics (not copied commercial sprites). 640x480 VGA, nominal 60 Hz (59.52 Hz), one 100 MHz clock domain, USB-A HOST keyboard via the board's PS/2 bridge, and a shared 16-bit saturating points counter. No wager, betting, or casino modules remain.

## Quick start
1. Extract this whole folder. In Vivado's Tcl Console run `source {C:/path/Pixel_Arcade_V7/create_project.tcl}` (use your actual path). The script creates a new project targeting `xc7a100tcsg324-1`, with `arcade_top` as synthesis top.
2. Run behavioral simulation on `tb_gameplay`, `tb_keyboard`, `tb_uart`, `tb_points`, and `tb_tanks` individually (change Simulation Sources top). These are directed tests, not complete exhaustive coverage. Use Run All.
3. Synthesize, implement, inspect utilization and timing, and generate bitstream. Do not assume timing is closed until WNS is nonnegative. The renderer is registered but several combinational paths, especially tower targeting, may require pipelining in implementation.
4. Plug a VGA monitor into VGA and a standard wired USB keyboard into **USB-A HOST J5**. Use the programming micro-USB for Vivado and optionally UART to the PC.
5. Set switches SW3 SW2 SW1 SW0, and press Space/Enter to start a game. Board center button resets the entire arcade including accumulated points. R restarts the selected game without resetting points; Esc also restarts most games, but closes the Riverwatch panel; P pauses games (in chat and Morse Lab it is text). Switching starts a fresh game but retains points until global reset or power cycle. Keep SW3 off for the original modes. 0111 selects Pulse Dash and 1000 selects Morse Lab; 1001 through 1111 are reserved.

| SW3:SW0 | Game | Keys | Points |
|---|---|---|---|
| 0000 | Rift Dodge | WASD/arrows move, Space/E dash, avoid lane shots and homing seekers; 3 HP, endless waves | 10/wave |
| 0001 | Elemental Duo | A/D/W blue; arrows or board left/right/up orange; collect all 3 gems and reach door together | 10/gem; 50 early level clear; 100 final level clear |
| 0010 | Riverwatch | WASD/arrows move; Q/E type; Enter build/upgrade; Z/X towers; U inspect; Space wave; Esc close; P pause | 5/kill; 50/wave; 200/map; 500/campaign |
| 0011 | Sky Hop | Space/Up/W flap, Enter/Space start/retry | 10/pipe |
| 0100 | Run from Verity | WASD/arrows; collect five gems, then reach green exit; smiley pursues via shortest-path lookup | 20/gem, 150 clear |
| 0101 | Arcade Chat | Type letters, digits, space, punctuation; Enter sends; Backspace edits; F1 switches backend; Esc clears | 5 on first reply per session |
| 0110 | Tank Duel | P1: W/S drive, A/D turn, Space fire; P2: up/down drive, left/right turn, Enter fire | 100/finished duel |
| 0111 | Pulse Dash | Space/Up/W jump; hold to hop; clear 30 spikes | 10/spike + 100 finish |
| 1000 | Morse Lab | F1 switches text/Space input; Enter translates text; Esc clears | No points |

### Game details
**Rift Dodge**: endless alternating warning lanes and small homing seekers. One extra seeker joins every two waves, up to 16 per wave; firing speed also ramps to a fixed hardware-safe ceiling. Lane shots are 18x8 pixels and seekers are small diamonds. Seekers turn gradually and expire after 100 frames. Three HP, dash invulnerability, and hit grace. Each survived wave earns 10 points; there is no final-wave win. The wave display saturates instead of wrapping.
**Elemental Duo**: three handcrafted levels, one-way platforms, gravity and jump momentum, five shared lives, water/lava affinity, blue-only/orange-only and shared gold gems. Both players must reach the exit after all three gems. The water/lava pools are colored and animated. The board buttons can supplement a keyboard with limited simultaneous key rollover. No separate cooperative pressure-plate mechanic yet.

**Riverwatch**: the supplied three-map tower-defense campaign replaces Balloon Bastion. Four tower types unlock across terrain-based maps, with 20 tower slots, upgrade panels, projectile traces, and a dedicated full-screen HUD. Enter acts/builds/upgrades, Space starts a wave, Escape closes the panel, P pauses, and R restarts the campaign. See [integration details and simulation instructions](docs/RIVERWATCH.md).

**Sky Hop**: 16x fixed-point bird height, gravity and flap velocity, three repeating pipes, increasing scroll speed, scoring once per pipe, original pixel bird and background.

**Run from Verity**: connected 31x17 maze (992x544 world pixels), with a smooth player-following camera clamped at the map edges. The smiley pursues using a generated shortest-path ROM; player movement takes 8 frames per tile and enemy movement takes 16. Collect all five gems, then return to the upper-right exit, which changes from amber to green. Three lives; gems persist after capture. After the first gem, a red enemy spawns at the exit with a 90-frame flashing warning. It follows the right-hand wall at half the smiley's speed, rather than chasing the player. Both enemies can capture you; the red patrol remains unlocked after a capture. Escape loops and respawn grace make recovery possible. Inspired by the user's smiley-chase description; not a commercial game recreation.

**Arcade Chat**: standalone rule-based text assistant recognizes FPGA, Verilog, game/score/help, joke, greeting and identity topics. A local classifier is **not a large language model**. The optional UART bridge lets an actual PC-hosted language model answer. This is the supported genuine LLM mode; transformer inference does not run on the FPGA. Prompts are up to 38 characters; replies display up to 120 characters, three lines. The terminal supports basic ASCII (lowercase letters, digits and some punctuation; no shift/case editing).

**Tank Duel**: local two-player 1v1. W/S and up/down drive forward/reverse; A/D and left/right rotate through eight headings. Hull and gun rotate together, including while stationary. P1 Space and P2 Enter fire, with at least 300 gameplay frames (about five seconds) between shots. Hold fire to shoot when ready; the colored strip under each health bar indicates ready, and dark means reloading. Shells bounce up to four times off cover or arena borders, reflecting their direction, then disappear on the fifth wall impact. Own shells do not damage their owner. Each tank has three health segments and 30-frame hit protection. Knock out the opponent to win; simultaneous final hits produce a draw. Space/Enter rematches, P pauses, and R/Esc restarts. Both players share one keyboard.

**Pulse Dash**: a one-button auto-running cube game. Jump with Space, Up, or W; holding jumps again on landing. Avoid neon spikes, clear 30 to win, and earn 10 points per spike plus a 100-point finish bonus. Speed rises after 10 and 20 spikes. Space/Enter retries after a crash or win.

**Morse Lab**: starts in text-to-Morse mode. Type up to 20 letters/digits/spaces, Backspace edits, and Enter translates onto three output lines. A slash separates words. F1 clears the buffers and switches to Space-key decoding: tap for a dot, hold at least 12 frames (about 0.2 seconds) for a dash. Release for 30 frames (about 0.5 seconds) to finish a letter; a 70-frame pause adds a word space. The current signal and decoded text appear on screen. Invalid/overlong codes produce a question mark. Backspace clears an unfinished letter or deletes the last decoded character. Letters A-Z and digits 0-9 are supported; punctuation is not. Esc clears and returns to text mode. P/R are ordinary text here. Conversion is visual; no audio or external Morse hardware is required.

### Optional PC LLM setup
- Install Python, `pip install pyserial`, and Ollama; install a model suitable for your computer and start Ollama locally. Use the exact installed model name from `ollama list`.
- Identify the board's FTDI serial COM port (not the keyboard USB-A port), then run `python tools/llm_bridge.py COM5 --model YOUR_MODEL_NAME` (replace COM5 and model name). Linux uses the appropriate `/dev/ttyUSB*`.
- On switch 101 press F1; type a message and press Enter. UART is 115200 8N1, C4=FPGA RX, D4=FPGA TX. Prompts start with @ and end in LF. Responses are printable ASCII up to 120 bytes followed by LF. The bridge maintains a short conversation context on the PC. Do not switch games while a reply is pending; wait or use Esc to cancel. If the model or COM port is unavailable, press F1 in idle mode to return to local chat.
- This optional bridge is included but was not tested against a real model or COM port. No real model weights are bundled.

## Modular design
- `rtl/arcade_top.v`: shared score, switch selector, clock/reset, keyboard routing, HUD and RGB multiplexer.
- `rtl/vga_timing.v`: 640x480 scan counters, 100 MHz/4 pixel timing, frame clock enable.
- `rtl/ps2_keyboard.v`: synchronized PS/2 receiver, parity validation, make/break, held keys and ASCII.
- `rtl/text_line.v`, `font8.v`, `binary_bcd.v`: common font/HUD.
- `rtl/games/game_*.v`: independent engines, each returns RGB, phase, local metric and one-clock award.
- `rtl/games/maze_routes.v`: precomputed next-hop ROM.
- `rtl/uart.v`: optional UART; `tools/llm_bridge.py`: optional PC model bridge.
- `sim/`: behavioral directed testbenches; `tools/check_sources.py`: lightweight offline structure check.

The existing shared platformer uses dedicated P1/P2 inputs; most engines share the same clock, reset, tick, go, held/press, x/y and output ports. Selector codes 1001 through 1111 are available for more modes. To add a module, instantiate it in top, wire its award into the score sum, and add the selector case and HUD strings. See docs/GAME_TEMPLATE.v.txt.

## Verification status
Source-level structural and pin checks are included and executed; Python bridge syntax and BFS routes can be checked without Vivado. No HDL compiler/simulator or physical board was available during this revision. The RTL testbenches have **not been run**, and resource use, timing closure, game balance, animations, and keyboard rollover need real Vivado/board verification. Do not describe this as a proven bitstream until those checks pass. The graphics are original procedural pixel art, not screenshots from the board. The design is a substantially expanded prototype.

Board pin reference: bundled original user-supplied master XDC (reference only; import only constraints/nexys4_ddr_arcade.xdc).

### Dodge and scrolling-maze verification
Run `node tools/generate_maze.cjs` to regenerate the maze map, route ROM, and input-driven `Project.sim/tb_maze_playthrough.v`. The generator checks all floor-to-floor routes and models a full winning run with the chaser and pickup-triggered patrol active (904 frames, two lives remaining). Run `tb_maze_playthrough` and `tb_dodge_tracking` in an HDL simulator for RTL validation. These new testbenches have not been executed here because no HDL simulator is installed. The larger routing ROM also needs Vivado utilization and timing checks. The older Python maze-reference script describes the original small map; use the Node generator for the current game.

### Tank Duel verification
`Project.sim/tb_tanks.v` covers rotation, forward driving, a full firing-to-victory sequence, five-second reload spacing, four-bounce limits and diagonal ricochets, cover, tank collisions, queued fire, rematches, both winners, draws, and one-shot scoring. The shared-score regression also covers selector 110. The project and creation script include the new game. Structural checks passed; these HDL tests and FPGA synthesis/timing still need to be run in Vivado (no HDL simulator is installed in this environment).

The updated Dodge regression also checks play beyond wave 15, the 16-seeker ramp, and counter saturation. `tb_maze_patrol` checks pickup-triggered spawning, warning delay, patrol movement, capture, and reset. These RTL tests are included in the Vivado project but have not been run here; the JavaScript maze model and structural checks pass.

### New-mode verification
Run `node tools/check_new_modes.cjs` for all 36 Morse mappings, an input-driven runner model (30 spikes, 400 points), and HDL structural checks. `tb_new_modes` adds RTL checks for typed SOS/digits, timed Space SOS, editing, a full runner clear, and crash detection. `tb_tanks` checks four ricochets and removal on the fifth impact. The shared-score test covers both new selector codes and protects Morse P/R input from pause/restart handling. Source checks and the runner model passed; RTL simulation, synthesis, timing, and board testing remain unverified because no HDL simulator is installed here.

## Python level designer
Run `python tools/level_designer.py` to edit Maze, Tank Duel, Pulse Dash, and all eight Elemental Duo rooms in a Tkinter desktop window. Paint maps, place objects, undo edits, save/load JSON, validate layouts, and export Verilog. Apply creates backups before updating the project; rebuild in Vivado to use the layout on the board. See [the level designer guide](docs/LEVEL_DESIGNER.md) for controls, supported features, and validation limits.
