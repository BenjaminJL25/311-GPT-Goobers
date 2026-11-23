# EC311 demonstration checklist — V5

- Show all six games with SW[2:0] (000 Crash, 001 Plinko, 010 Crossy, 011 Slots, 100 Snake, 101 Pong).
- Show a basic wired keyboard attached to USB-A HOST J5, not the programming USB.
- Demonstrate Space/Enter start, P pause, R/Esc restart, and game-specific controls.
- Demonstrate an animated reel stopping and win flash, a full Plinko fall and bucket payout, and Crash cash-out.
- Show the Crossy character hopping past moving vehicles, the snake food pulse and collision, and Pong's light trail and 2-player toggle (C).
- Explain that credits are fictional and that mathematical expected returns assume ideal randomness; no real-money or network functionality is included.
- Present the switch multiplexer in `arcade_top.v`, the shared game API, PS/2 keyboard receiver, VGA timing enable, and one-clock debit/award pulses.
- Record testbench results and a Vivado utilization/timing report; a static source audit is not proof of hardware performance.
- Explain the rendering tradeoff: no framebuffer, procedural pixel geometry; extra pipelining may be necessary to close a 100-MHz timing requirement.
