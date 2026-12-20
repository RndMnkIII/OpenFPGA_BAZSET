# P007 FIT planning comparator evidence (read-only)

No FIT authorization, new measurement, ledger insertion or qualification upgrade. P007 does not have a successful matching MAP or mapped timing proof at this checkpoint. P006 estimate 13,448 ALMs / 18,480; rectangular 220 M10K estimate / 308; actual packed count not yet known. For later independent FIT admission planning only, use same-device same-Quartus prior actual fit measurement rather than MAP peak or virtual memory.

## Upper comparator: Primal Rage II P055
All paths below relative to Desktop/MisterCores/BAZSET.

| Field | Actual prior record |
|---|---|
| Project | Primal_Rage_II_Pocket/P055/build-project |
| Tool/target | Quartus Prime Lite 17.0.2 Build 602, Cyclone V 5CEBA4F23C8 |
| QSF worker setting | NUM_PARALLEL_PROCESSORS 2 (matches P006/P007 planned MAP worker setting) |
| Fitter | Successful RC0 independently reconciled after original heartbeat issue |
| Actual fitted ALM | 17,138 / 18,480, 93% |
| Actual M10K | 223 / 308 |
| Actual memory bits | 998,712 / 3,153,920 |
| Actual logic registers | 20,874 |
| Actual DSP / PLL | 45 / 66, 3 / 4 |
| Actual fitter sample count, span | 4256 samples, 1101.2176s, zero reported sample races, max gap 0.60899s |
| Measured process tree RSS | 3,404,894,208 bytes = 3.17105484 GiB |
| Measured process tree private | 3,363,835,904 bytes = 3.13281631 GiB |
| Earlier project recommendation | PASS_MEASURED_COMPLETED_FIT_PROFILE suggests 4 GiB next comparable, prior actual fit booked 4 GiB |
| Source hash | ac7ae9b5854d33c4462a75eef0b901adf845ee09cb03fbe43d9fcad9233bcabc |

Exact paths and independently recomputed SHA256:
* Primal_Rage_II_Pocket/P055/physical_build/fit_memory_qualified_001.json = 745683dcc9e2db7d0f8da86dd8cd6eaf4af5beee816352cac8add6f7ef30f65f (prior project-specific qualification receipt, not ledger v4).
* Primal_Rage_II_Pocket/P055/physical_build/resource_profile_retry_001/FIT_18500/RESULT.json = 87172870abb7be035aa414eb3fe0451128076402e66d3ad180caa3e6549557ef.
* Primal_Rage_II_Pocket/P055/physical_build/resource_profile_retry_001/FIT_18500/memory.jsonl = fdac656686ab00381d8e85f174ea81711db298cb098d92eafd34bf1dec3703fa.
* Primal_Rage_II_Pocket/P055/physical_build/fit_terminal_reconciliation_001/fit_status.original.json = 8f899fb5c44443316c7d769f159c2f60f0698e9cce9fc2da24fc0a3024301342.
* Primal_Rage_II_Pocket/P055/physical_build/fit_terminal_reconciliation_001/fit_status.reconciled.json and fit_status.json = d161a7df1f0248f9ad8247aa413ef9ba79260330922a18c714b2321102a6f78d.
* Primal_Rage_II_Pocket/P055/physical_build/fit_review.json = f32497754ff739baa410b145d7a3e46c66b1265b4198aff93c3e5498b8eff40d.
* Primal_Rage_II_Pocket/P055/physical_build/fit.log = 2c0cc179f5ae800b0aeffc968c4a7a31c0663127363d06959da4baf5ffde808c.
* Primal_Rage_II_Pocket/P055/build-project/output_files/ap_core.fit.rpt = ebf6ebc2c031f7a1bbb1e10541a2744d0bdae8cebfd769a855dce33234fcccae.
* Primal_Rage_II_Pocket/P055/build-project/output_files/ap_core.fit.summary = 40abe30adc00041f93ddbb9129c8e8cd4244344603a41a1d403264ce85bb2776.

Read-only checks independently compared full trace SHA, row counts, raw maxima with profile summary, prior project receipt's linked profile and trace SHA, original/reconciled terminal hashes, source identity, vendor PID 18500 matching profile, observed vendor RC0, source after verified and report/log hash commitments. Raw observer status is OBSERVED_PROCESS_ENDED_NOT_EXIT_PROOF; separate terminal and report prove fit success. Trace first observed 20:22:05.366933Z, last observed 20:40:26.326787Z, terminal 20:40:26.645404Z; complete sampled lifecycle is near actual terminal but Windows sampling and after-launch capture are not perfect exhaustive peak measurement. Prior fit had requirement 12 GiB = 8 reserve +4 workload at admission. PR2 fitted ALM/DSP greater than P006 estimate, similar memory blocks; architecture differs and final Fantasia source/timing constraints change physical workload. Tool version/target/worker count verified by prior QSF and native summary, not a newly cryptographically bound historical executable identity. No automatic ledger promotion.

## Lower contextual comparator: Zero Team USA P011Z
Actual successful fit 17.0.2 Build 602 same Cyclone V 5CEBA4F23C8, QSF 4 workers, fitted 11,403 ALM / 247 M10K /1,854,395 logical memory bits /13,258 registers /24 DSP /2 PLL. 2109 samples, zero races, max gap .2654s, peak RSS 2,358,284,288 bytes = 2.1963234 GiB, private 2,308,096,000 bytes = 2.1495819 GiB; elapsed observer approx 9min. Source manifest a8d077acc5fde6c808c6826ace47c71f6ed21e41148ca277e55379406c728658. Guard exit0 and exact manifest/unchanged source, lease release confirmed, but historical heartbeat_ok=false in guard receipt so contextual only.

* Zero_Team_USA_Pocket/project_candidate_p011z/fit_run_20261215_170651/process_tree_resources/RESULT.json SHA 90d37872b078d4b4f8933e213bcc59f3899892c57d9d1181ea18cea4c5a95c5f.
* same run process_tree_resources/memory.jsonl SHA bb42b9cd502db795b49fc4c1a362851d717c91774bf5ca56afafe09e2114318c.
* same run guard_receipt.json SHA e4f9c65a88f862c94c00e4e056e0ba0dd6575877880f759667c733bb96490844.
* project_candidate_p011z/output_files/ap_core.fit.summary successful, same tool/device above (native receipt/summary reviewed).
Raw trace hash/row count/maxima independently recomputed; guard manifest matches profile, source unchanged and RC0; do not claim universal heartbeat qualification.

Seta P058 and P069R fitted logs also found; only host-free physical/commit telemetry (and concurrent foreign processes in P069R), no per-process RSS/private. Not used as peak comparators. Quartus peak virtual memory footer deliberately not used. Ledger v4 stage query returned no FIT records at time of read; no shared database mutation.

## Provisional changed-workload planning
Largest verified preceding same-device same-tool-version 2-worker fit tree observed RSS/private = max(3.17105, 3.13282) GiB. Apply changed-workload 35% margin = 4.2809 GiB, round upward to next 0.25 GiB = 4.50 GiB provisional FIT job budget. This is an explicit cautious comparative assumption, not measured Fantasia peak or an arbitrary 8/12/15 GiB fitter requirement. Retain existing 8 GiB shared host reserve plus pending reservations, meaning 12.5 GiB before pending in a later admitted job. No FIT admission/launch or resource policy modification; P007 physical constraint gates and another active job remain independent blockers. Profile actual successful FIT from vendor start through exit, correlate exact source/tool/stage, and qualify next estimate only after source-bound terminal evidence. No timing or hardware claim from fit resource evidence.