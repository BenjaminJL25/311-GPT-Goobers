# Console Arcade Platform
**Objective:** To create a simulated “jumper” cartridge game selector infrastructure and loader using the FPGA switches as the game controller.
## Team Members
- Benjamin Lin
- Edward Yu
- Coco Chen
- Boran Xiang
- Ally Zhang

## Project Demo Video
- Link: https://drive.google.com/file/d/1ObgWRR93ESfd1SXawr0e3vfrlalaOAk_/view?usp=sharing 
## Project Overview
- All processing of games are done on the FPGA, no rendering/emulation is done on the computer itself.
- All games run simultaneously when the FPGA is powered on. The output of the games' 12-bit RGB profile to the 640x480 VGA output is determined by the 4-bit FPGA input switches. The games' individual RGB profiles are passed through an 8x1 MUX logic gate to an VGA output wire.
- All games share a 100MHz clock cycle to prevent artifacting when switching between games.

## Quick start
1. Extract this whole folder.
2. Create a local Vivado project, pointing and assigning all the folder's constraint, simulation, and Verilog files to the project.
3. Synthesize, implement, inspect utilization and timing, and generate bitstream.
4. Plug a VGA monitor into VGA and a standard wired USB keyboard into **USB-A HOST J5**.
5. Set switches SW[3] SW[2] SW[1] SW[0], and press Space/Enter to start a game. The board's center button resets the entire arcade including accumulated points. R restarts the selected game without resetting points; Esc also restarts most games, but closes the Riverwatch panel; P pauses games (in chat and Morse Lab it is text). Switching starts a fresh game but retains points until global reset or power cycle.

| SW3:SW0 | Game | Keys | Points |
|---|---|---|---|
| 0000 | Rift Dodge | WASD/arrows move, Space/E dash, avoid lane shots and homing seekers; 3 HP, endless waves | 10/wave |
| 0001 | Elemental Duo | A/D/W blue; arrows or board left/right/up orange; collect all 3 gems and reach door together | 10/gem plus 50-110 per room clear, or 200 for the final room |
| 0010 | Riverwatch | WASD/arrows move; Q/E type; Enter build/upgrade; Z/X towers; U inspect; Space wave; Esc close; P pause | 5/kill; 50/wave; 200/map; 500/campaign |
| 0011 | Sky Hop | Space/Up/W flap, Enter/Space start/retry | 10/pipe |
| 0100 | Run from Verity | WASD/arrows; collect five gems, then reach green exit; smiley pursues via shortest-path lookup | 20/gem, 150 clear |
| 0101 | Arcade Chat (Deprecated) | Type letters, digits, space, punctuation; Enter sends; Backspace edits; F1 switches backend; Esc clears | 5 on first reply per session |
| 0110 | Tank Duel | P1: W/S drive, A/D turn, Space fire; P2: up/down drive, left/right turn, Enter fire | 100/finished duel |
| 0111 | Pulse Dash | Space/Up/W jump; hold to hop; clear 30 spikes | 10/spike + 100 finish |
| 1000 | Morse Lab | F1 switches text/Space input; Enter translates text; Esc clears | No points |

### Game details
**Rift Dodge**: endless alternating warning lanes and small homing seekers. One extra seeker joins every two waves, up to 16 per wave; firing speed also ramps to a fixed hardware-safe ceiling. Lane shots are 18x8 pixels and seekers are small diamonds. Seekers turn gradually and expire after 100 frames. Features default HP of three bars, dash invulnerability, and hit grace. Each survived wave earns 10 points; there is no final-wave win. The wave display saturates instead of wrapping.

**Elemental Duo**: eight handcrafted rooms, tile-based platforms, gravity and jump momentum, five shared lives, water/lava affinity, blue-only/orange-only and shared gold gems. Both players must reach the exit after collecting all three gems. The water/lava pools are colored and animated. The board buttons can supplement a keyboard with limited simultaneous key rollover. Pressure plates operate timed or latched gates and can require a specific player.

**Riverwatch**: three-map tower-defense campaign. Four tower types unlock across terrain-based maps, with 20 tower slots, upgrade panels, projectile traces, and a dedicated full-screen HUD. Enter acts/builds/upgrades, Space starts a wave, Escape closes the panel, P pauses, and R restarts the campaign.

**Sky Hop**: 16x fixed-point bird height, gravity and flap velocity, three repeating pipes, increasing scroll speed, scoring once per pipe, original pixel bird and background.

**Run from Verity**: connected 31x17 maze (992x544 world pixels), with a player-following camera clamped at the map edges. The smiley pursues using a generated shortest-path ROM; player movement takes 8 frames per tile and enemy movement takes 16. Collect all five gems, then return to the upper-right exit, which changes from amber to green. Three lives; gems persist after capture. After the first gem, a red enemy spawns at the exit with a 90-frame flashing warning. It follows the right-hand wall at half the smiley's speed, rather than chasing the player. Both enemies can capture the player.

**Arcade Chat**: *This program does not work as intended and should not be used.* standalone rule-based text assistant recognizes FPGA, Verilog, game/score/help, joke, greeting and identity topics. The UART bridge lets an actual PC-hosted language model answer. Prompts are up to 38 characters; replies display up to 120 characters, three lines. The terminal supports basic ASCII (lowercase letters, digits and some punctuation; no shift/case editing).

**Tank Duel**: local two-player 1v1. W/S and up/down drive forward/reverse; A/D and left/right rotate through eight headings. Hull and gun rotate together, including while stationary. P1 Space and P2 Enter fire, with at least 300 gameplay frames (about five seconds) between shots. Hold fire to shoot when ready; the colored strip under each health bar indicates ready, and dark means reloading. Shells bounce up to four times off cover or arena borders, reflecting their direction, then disappear on the fifth wall impact. Own shells do not damage their respective player. Each tank has three health segments and 30-frame hit protection. Knock out the opponent to win; simultaneous final hits produce a draw. Space/Enter rematches, P pauses, and R/Esc restarts. Both players share one keyboard.

**Pulse Dash**: a one-button auto-running cube game. Jump with Space, Up, or W; holding jumps again on landing. Avoid neon spikes, clear 30 to win, and earn 10 points per spike plus a 100-point finish bonus. Speed rises after 10 and 20 spikes. Space/Enter retries after a crash or win.

**Morse Lab**: starts in text-to-Morse mode. Type up to 20 letters/digits/spaces, Backspace edits, and Enter translates onto three output lines. A slash separates words. F1 clears the buffers and switches to Space-key decoding: tap for a dot, hold at least 12 frames (about 0.2 seconds) for a dash. Release for 30 frames (about 0.5 seconds) to finish a letter; a 70-frame pause adds a word space. The current signal and decoded text appear on screen. Invalid/overlong codes produce a question mark. Backspace clears an unfinished letter or deletes the last decoded character. Letters A-Z and digits 0-9 are supported; punctuation is not. Esc clears and returns to text mode.

# AI Attribution
- AI was primarily used in the generation of the games' code and graphics and implementation. Concepts of games and their intended functionality were prompted to AI. While AI was primarily used in the development phase, there was limited use of it creating the deliverables besides the code for this project. Limited AI assistance was used in the creation of the state diagrams, core concept of games, and overall testing and functionality of the game. Despite heavy AI assistance in the generation of the games' code, we attempted to understand all parts of the codes structure through inspecting and creating state diagrams for each game and the overall functionality and logic of switching between games and outputting the frames through the VGA output.
- Expected responses were verified by going through each game and testing each intended function/action through playing through the games completely.
- Implemented: Various different types of games. All games implemented were not original and we did not "create" any new games, we simply implemented them and added our own twist to already existing games.
- Created: a system designed to process and handle multiple games at once to a single video output incorporating the use of FPGA input switches to select and switch between games with limited disruption.
