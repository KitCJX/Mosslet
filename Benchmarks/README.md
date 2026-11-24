# Desktop idle measurements

[Project overview](../README.en.md) · [Raw samples](2026-11-24.csv) · [Sampling tool](../Tools/measure.c)

On 24 November 2026, the **v1.0 desktop app** was measured on a plugged-in MacBook Air M4 with 16 GB of memory running macOS 27.2.1. Two Release copies ran at the same time during the pet’s daytime. One showed only the small house. The other had its house tucked into the menu bar.

| State | Mean CPU, % of one core | Median physical footprint (sample range) | Observed Energy Impact | Process energy over 10 min |
|---|---:|---:|---:|---:|
| House visible | 0.211% | 24.8 MiB (23.4–74.0) | 0.0–1.7 | 0.242 J |
| House hidden | 0.0044% | 23.8 MiB (23.77–23.80) | 0.0 | 0.00372 J |

The sampler read cumulative CPU time, physical footprint and cumulative process energy using `proc_pid_rusage`. Each run had 21 samples at 30-second intervals, spanning 600.075 seconds visible and 600.087 seconds hidden. Mean CPU is 100 times the change in CPU seconds divided by elapsed seconds. Process energy is the difference between the final and initial energy readings. Activity Monitor supplied the separate, relative Energy Impact readings at eight points during the run.

App-side counters recorded zero additional habitat drawings and zero game timer callbacks during 617.7 continuous seconds hidden, covering the sampling interval. These figures describe the desktop process under those conditions. Battery runtime and the v1.1 CLI and HTTP server have not been benchmarked here.

## Collect another trace

On a Mac with the required SDK, compile the sampler and supply the PID of the running Mosslet process. Obtain the PID from Activity Monitor or `pgrep -x Mosslet`. This command collects a single ten-minute series.

```sh
clang -O2 Tools/measure.c -o /tmp/mosslet-measure
/tmp/mosslet-measure "$pid" > /tmp/mosslet-visible.csv
```

Set `pid` to the chosen process ID first. Repeat with the house hidden and a different output filename. The published CSV combines the two runs and includes a `state` column.
