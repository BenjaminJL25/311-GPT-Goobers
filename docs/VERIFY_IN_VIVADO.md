# Verification checklist — Pixel Arcade V5

1. Verify **Nexys 4 DDR** is connected, part `xc7a100tcsg324-1` is selected, and exactly one XDC is active.
2. `source create_project.tcl` with the correct absolute path. Check `arcade_top` is Design Sources top.
3. Behavioral Simulation, run each testbench top in turn:
   - `tb_keyboard` — PS/2 set-2 parity, make/break, held keys, no extra press when repeated, E0 arrows, P/X.
   - `tb_games` — animated Plinko and slot rounds produce one debit and one award, Crash cash out once, Crossy hop and goal.
   - `tb_sports` — 60-Hz Snake movement cadence and Pong movement plus second-player toggle.
   - `tb_arcade` — wallet debit once and switch selection preserves balance.
4. If a test fails, note the **first** `$fatal` in the Tcl console, not just a generic simulation failure.
5. Run Synthesis and Implementation. Review utilization (LUTs, registers, DSPs), critical warnings, and WNS/TNS. **Do not assume timing passed** merely because a bitstream was produced.
6. Generate bitstream, load it onto board, connect VGA monitor and keyboard to the correct host connector.
7. Switch through all six games. Verify buttons, cash-out, pause, reset, restart, keyboard press/hold behavior and one-time balance transactions.
8. Check for flicker, tearing, misalignment and performance drops. All game updates should occur once per ~16.8 ms video frame.
9. If timing fails, simplify pixel geometry and/or add a pipelined renderer with matching delayed HS/VS and blanking. Do not change pin assignments at random.
10. Record a short demo with at least one active animation per game; for EC311 explain VGA raster generation, keyboard FSM, modular game FSMs, and wallet transaction pulses.

**Important:** There is no simulator installed in the environment used to package this ZIP, so these are included tests, not claimed passing tests.
