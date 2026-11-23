# PIXEL ARCADE V5 — Nexys 4 DDR / Artix-7

Six independent Verilog mini-games with a consistent neon VGA HUD, 60-Hz game-update enable, shared *fictional* credits, slide-switch selection, and USB-A keyboard control. The code uses original procedural pixel-art; there are **no sprites, proprietary casino assets, payments, accounts, networking, or real-money functionality**. The pseudo-random generator is a classroom LFSR, **never appropriate for actual gambling**.

> **Verification:** Packaged after structural and syntax-oriented source checks, but not synthesized or timed in Vivado or simulated with an HDL engine in this environment. Read `docs/VERIFY_IN_VIVADO.md` and run the supplied tests before treating the design as working on hardware. The large parallel raster renderers may require pipelining or simplification if Vivado reports timing/resource issues.

## Board and connections

- Digilent **Nexys 4 DDR**, Artix-7 `xc7a100tcsg324-1` (**not** the Nexys A7 board or a Virtex-7 part).
- `CLK100MHZ` on pin E3; all logic shares this clock. The display uses a 25-MHz pixel strobe and nominal 640×480 at ~59.52 Hz; gameplay advances at the end of each 60-Hz VGA frame.
- VGA monitor into the VGA connector. Some modern monitors need an active VGA adapter.
- **Keyboard** into the board's full-size **USB-A HOST port J5**. The Nexys 4 DDR's embedded HID bridge converts a compatible USB boot keyboard to PS/2 set-2 signals, received at F4 (PS2_CLK) and B2 (PS2_DATA). Do **not** connect the keyboard to the board's micro-USB programming socket.
- SW[2:0] select games. BTNC resets games and refills the wallet to 200 fake credits. 8 LEDs report selection, keyboard data pulse, pause, phase, and sufficient balance.

## The six games

| SW[2:0] | Game | New V5 presentation and play | Fake-credit accounting |
|---|---|---|---|
| `000` | **Crash** | Rising neon graph, moving light orb, color-changing crash/collect effect; cash out before 1-in-8 step hazard | Stake 10; collect current 1.1×+ payout after at least one step, otherwise 0 |
| `001` | **Plinko** | Smoothly interpolated yellow ball over 8 rows, individually lit pegs, 9 colored prize buckets, win flash | Stake 10; prizes 80/25/15/10/0/10/15/25/80 |
| `010` | **Crossy Road** | Animated hopping chicken, alternating traffic lanes, multiple vehicles per lane, grass verge, finish line | Stake 10; reach final row to get 20, collision pays 0 |
| `011` | **Neon Slots** | Decorative cabinet, 4 distinct symbols, staggered reels stopping after 40/60/82 frames, animated light bar and win flash | Stake 10; three matching symbols = 80, exactly two = 8, none = 0 |
| `100` | **Snake** | Interpolated head movement, board tiles, two-tone snake body, pulsing fruit, collision/game-over | No stake; food adds 2 fictional credits |
| `101` | **Pong** | Glowing paddles, ball trails, impact-angle spin, serve countdown, CPU or optional two-player mode, first to 7 | No stake; each player point adds 2 fake credits |
| `110`, `111` | Available slots | Placeholder for future game modules | — |

### Keyboard reference

| Key(s) | Action |
|---|---|
| **SW[2:0]** | Choose game instantly; resets current *round*, preserves wallet |
| **Space / Enter** | Start or replay game; activate a spin, Plinko drop, or Crash bet |
| **P** | Pause/unpause currently selected game (updates and inputs stop) |
| **R / Esc** | Restart the selected game, without resetting the wallet |
| **Down / S / X** | Cash out in Crash (after one multiplier increase) |
| **WASD / Arrow keys** | Move Crossy character or steer Snake |
| **W/S (hold)** | Move Pong's left paddle |
| **C** | Toggle Pong between CPU and two-player mode |
| **Up/Down arrows (hold)** | Move Pong's right paddle in two-player mode |
| **BTNC** | Reset all games + refill 200 fake credits |

The keyboard receiver tracks key-down and release independently. Press pulses are generated only for the initial key make; held signals enable continuous paddle motion. Holding a direction in Crossy/Snake requires tapping for each Crossy move, but Snake maintains direction between presses. Ordinary USB gaming keyboards with unusual HID/anti-ghosting behavior may not work with the onboard host controller; start with a plain USB keyboard.

### Expected RTP (fake credits only)

Assuming ideal independent uniform random bits, Plinko's distribution is the 8-step binomial `(1,8,28,56,70,56,28,8,1)/256` and the weighted stake-return rate is **98.4375%**. Slots' exact 4-symbol uniform model yields **95%** return. Crash's first-step cashout has a model return of `7/8 × 1.1 = 96.25%` (later-step returns depend on strategy). Crossy, Snake and Pong are skill-based, so no fixed house edge is claimed. The implementation uses a 16-bit LFSR, not independent certified random draws. These figures are *idealized models*, not measured empirical results or a guarantee of the actual long-run returns of the bitstream.

## Folder layout

```
rtl/
  arcade_top.v          # switch routing, keyboard, shared wallet, framebuffer-free RGB MUX
  vga_timing.v          # pixel coordinates, hsync/vsync, 60 Hz game-update enable
  ps2_keyboard.v        # USB bridge PS/2 set-2 receiver, press and hold controls
  ui_text.v             # generated neon title, wallet, metric, instructions, messages
  binary_bcd.v          # 5-digit decimal conversion
  font8.v               # small raster font
  games/
    game_crash.v
    game_plinko.v
    game_crossy.v
    game_slots.v
    game_snake.v
    game_pong.v
constraints/nexys4_ddr_arcade.xdc
sim/tb_games.v
sim/tb_sports.v
sim/tb_keyboard.v
sim/tb_arcade.v
create_project.tcl
tools/generate_ui.py
docs/GAME_MODULE_TEMPLATE.v.txt
docs/VERIFY_IN_VIVADO.md
```

Each game is an independently editable game engine with inputs `clk`, `rst`, `tick`, controls, and pixel coordinates, plus outputs `rgb`, `phase`, `metric`, `debit`, `award`. The common top module instantiates them simultaneously, resets inactive engines, and multiplexes the active game's color, financial transaction, and text metrics. To add game #7 use switch setting `3'd6`: copy the template, instantiate it in `arcade_top`, extend the game mux, add its name/controls in `tools/generate_ui.py` and regenerate `ui_text.v`, and extend the tests.

### Vivado

```
source /full/path/to/nexys4_pixel_arcade_v5/create_project.tcl
```

Or manually create an RTL project targeting `xc7a100tcsg324-1`, add all `.v` under `rtl/` and `rtl/games/` as **Design Sources**, the included XDC as **Constraints**, and `sim/*.v` as **Simulation Sources**. Set `arcade_top` as synthesis top. Run behavioral simulation with `tb_keyboard`, `tb_games`, `tb_sports`, and `tb_arcade` before attempting bitstream generation. Do **not** add the prior project's `casino_top` or Basys3 constraints. See `docs/VERIFY_IN_VIVADO.md`.

### Performance notes

- All game logic uses **one** 100-MHz clock and one-cycle 60-Hz `tick` enable; do not derive ad hoc fabric clocks for game motion.
- VGA scanline graphics are produced directly in parallel using comparators and geometric shapes, with no external memory. This means good visual effects without video RAM, but **combinational path depth can be high**; verify Vivado's resource and timing reports before using the design for class. If timing is negative, the next engineering step is pixel pipeline/ROM-based sprites and properly delaying sync signals, not blindly relaxing timing constraints.
- `P` pauses animation updates, not the monitor refresh. `R` resets only the active game. Credits persist until BTNC resets the system.
- `ui_text.v` is generated. Regenerate it after editing strings: `python tools/generate_ui.py`.
