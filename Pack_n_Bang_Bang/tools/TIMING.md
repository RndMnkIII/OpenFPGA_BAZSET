# Timing path dump for Pack 'n Bang Bang

`report_failing_paths.tcl` lists the failing timing paths of a finished Quartus compile. The exported `ap_core.sta.rpt` only has per-clock summaries, so it cannot show which registers fail; this script produces that detail. It does not recompile and does not change the project.

It was written for the first Analogizer build (Quartus Prime Lite 17.1.0), which met fitting but not timing (setup `clk_74a` −10.363 ns, game clock −3.543 ns, hold −0.172 ns, recovery −4.484 ns). See [Analogizer.md](../../Analogizer.md#quartus-results).

## Before you start

1. Compile the project completely (**Processing → Start Compilation**), so that `Pack_n_Bang_Bang/source/db/` and `output_files/` exist. Use the same Quartus version as for the build you want to analyse.

## Run it

### From the Quartus GUI (no command prompt)

1. With `ap_core.qpf` open and the compile finished, choose **Tools → Timing Analyzer**. That window has its own Tcl console (the **Console** pane).
2. In that console type, with forward slashes (the path is the one of your checkout):

```
source C:/githubrepos/OpenFPGA_BAZSET/Pack_n_Bang_Bang/tools/report_failing_paths.tcl
```

3. Wait for the final line `Done. Zip and send this folder: ...`. It gives the full path of `timing_dump/`, which is created in the console's current directory.

The script drops the timing netlist that the window may have created, so recreate it from the Tasks pane if you want to keep browsing timing there.

### From a command line

Open a terminal **in `Pack_n_Bang_Bang/source`** (the folder with `ap_core.qpf`) and run:

```
quartus_sta -t ../tools/report_failing_paths.tcl
```

If `quartus_sta` is not on the `PATH`, use its full path (for 17.1 Lite normally `C:\intelFPGA_lite\17.1\quartus\bin64\quartus_sta.exe`). An optional argument selects another revision name (the default is `ap_core`).

Either way it takes one to two minutes and does not change the project.

## What it writes

A `timing_dump/` folder next to `ap_core.qpf`, with two sets of files:

| Prefix | Timing model | Used for |
| --- | --- | --- |
| `slow85_` | Slow, 1100 mV, 85 °C | setup, recovery |
| `fast0_` | Fast, 1100 mV, 0 °C | hold, removal |

| File ending | Contents |
| --- | --- |
| `_setup_to_clk74a_summary.txt`, `_setup_to_sys_summary.txt` | 80 worst setup paths into `clk_74a` / into the 49.22 MHz game clock: from node, to node, slack |
| `_setup_to_clk74a_full.txt`, `_setup_to_sys_full.txt` | the 8 worst, with every cell and net delay and the clock arrival times |
| `_setup_74a_to_sys_full.txt`, `_setup_sys_to_74a_full.txt` | the 20 worst for each crossing direction between the two clocks |
| `_recovery_full.txt`, `_removal_full.txt` | the worst asynchronous-reset paths |
| `_hold_to_clk74a_full.txt`, `_hold_to_sys_full.txt` | the 10 worst hold paths |
| `_unconstrained.txt` | paths that have no timing constraint |

## Reading the result

- Look at the **From Node** and **To Node** columns first. A path that starts in one clock domain and ends in another one is a clock-domain crossing. The core's own constraints (`core/core_constraints.sdc`) and `common/analogizer/analogizer.sdc` have to cut it or give it a `set_max_delay`; a crossing that has neither will fail by roughly its data delay.
- In the `_full` files, compare the launch clock and the latch clock. If they differ and the required time is only a few tenths of a nanosecond after the launch, the path is a crossing with no constraint.
- A failing path that stays inside one clock is a real logic-depth or fan-out problem and needs a different fix.
- Hold paths with a negative slack of a few tenths of a nanosecond between two clock domains are normally unconstrained crossings too.

## Sending it back for analysis

Zip the whole `timing_dump/` folder (a few hundred kilobytes) and share it. **Do not commit it**: it describes one particular build and the file paths inside it are those of the machine that ran it.

## Limits

The command-line route produced the complete set of files on the first Pack 'n Bang Bang compile (Quartus 17.1.0). The GUI route has not been confirmed by the author. The clock names are the ones printed in the first report (`clk_74a` and `ic|clocks|game_pll|general[1].gpll~PLL_OUTPUT_COUNTER|divclk`). If the core's PLL hierarchy changes, edit `N74` and `NSYS` at the top of the script; if a clock is not found it stops with an error message that says so.
