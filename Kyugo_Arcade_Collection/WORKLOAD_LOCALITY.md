# Kyugo Pocket resource locality — P001
The six games share one native board, dual Z80s, dual AY8910s and a single pool of ROM and RAM blocks rather than duplicate circuits. No external memory arbitration or cache is used; the whole active set fits in local FPGA RAM by design (subject to actual fit).
- 2 x 32 KiB CPU ROM, 4 KiB FG, 3 x 16 KiB BG and 3 x 32 KiB sprites; 3 x 256-byte RGB PROM and 32-byte FG LUT. Total 217888 stored ROM bytes (217920 transferred including 32-byte timing PROM).
- Work RAM: eight 2 KiB banks for shared CPU, video/attribute, sprite copies and subcpu; two 512-byte scanline sprite banks. Total 17408 bytes. Clear-on-reload uses the existing port A, no duplicate RAM.
- Nominal local payload+RAM = 235296 bytes = 1,882,368 bits, excluding APF datatable, RAM block rounding and logic. Concurrent ports preserve existing pipeline latency and avoid bandwidth competition. Original 49.152 MHz board clock with fractional clock enables preserved.
- First fit is the real proof of ALM/M10K use. Do not pre-emptively change cache or memory layouts that already avoid external traffic. If resource/timing fail, inspect fitter hierarchy and failing paths before modifying only a successor candidate.

Synthesis results: 4,330 estimated ALMs (23.43% of 18,480 Pocket logic capacity), 1,682,592 embedded memory bits, 3,112 registers, 2 DSP, 2 PLL. This is a synthesis estimate rather than actual fit. No extra cache or external memory added. Core constraints resolved all listed mailbox endpoints in fitter pre-placement; formal timing pending.
