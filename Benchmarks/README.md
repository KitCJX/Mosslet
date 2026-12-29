# Desktop idle measurements

[Mosslet](../README.md) · [Development](../docs/development.md) · [Sampling tool](../Tools/measure.c)

## Animated scenes on 29 December 2026

[Raw samples](2026-12-29-motion.csv) and [visibility counters](2026-12-29-visibility.csv) from the 2.1 Release builds on a plugged-in M4 MacBook Air with 16 GB of memory running macOS 27.3. Each copy had a separate test save with a lamp, guest and crop. The Mac was in use. Results describe process CPU, memory footprint and process energy. They do not measure battery life or Activity Monitor’s Energy Impact.

| State | Sampled seconds | Mean CPU, % of one core | Median physical footprint (range) | Process energy |
|---|---:|---:|---:|---:|
| Both windows hidden | 600.068 | 0.0274% | 20.80 MiB (20.56–20.99) | 0.2050 J |
| Corner house, journal closed | 600.083 | 0.7940% | 69.08 MiB (26.05–74.80) | 2.2617 J |
| Journal alone, selected span | 60.007 | 0.7497% | 79.33 MiB (34.64–79.41) | 0.0896 J |
| Both windows visible, selected span | 30.004 | 2.4689% | 63.75 MiB (37.34–90.16) | 1.4533 J |

Each visibility trace starts at app launch. The sampler begins roughly three seconds later and uses its own zero. Counters are cumulative and the last visibility entry records termination.

The hidden and corner runs were concurrent. Each used all 21 samples. The hidden copy logged **zero landscape draws, game clock callbacks and animation callbacks** from launch to exit. The corner run includes 9 brief occlusions totaling 0.94 seconds. These runs began before the final adjustments to Echo highlighting, corner game icons and sleeping guests. The daytime idle schedule stayed the same.

The shorter windows check used the updated rendering code and a temporary launch harness to open the journal first and show the corner house later. It overlapped the other runs. Within the `windows` rows, counting from zero, samples 1–3 cover the journal alone and 4–5 cover both windows. The surrounding intervals include visibility changes. During a 14-second occlusion with the house hidden, the journal stayed at 11 draws and 8 animation callbacks. **The two-window figure spans only one 30-second interval**. It is a spot check.

## Original desktop app

[Version 1.0 samples](2026-11-24.csv)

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

## Explore preview on 29 December 2026

[Raw samples](2026-12-29.csv) from two concurrent Release processes on the same Mac. Each used a disposable save with a visitor, lamp and growing crop. The sampler recorded cumulative counters every 30 seconds. The desktop was under active use. The development build had the new activities and scenery. The closing behavior of the journal, game scenes and a few rewards changed after sampling.

| State | Sampled seconds | Mean CPU, % of one core | Median physical footprint (range) | Process energy |
|---|---:|---:|---:|---:|
| Hidden throughout | 600.083 | 0.0115% | 20.19 MiB (20.11–20.78) | 0.0476 J |
| House visible, journal closed, selected intervals | 450.059 | 0.222% | 45.87 MiB (24.22–90.30) | 0.349 J |
| Entire second run including visibility changes and the journal | 600.080 | 0.422% | 45.08 MiB (20.80–90.30) | 1.864 J |

The hidden process reported zero landscape draws, clock callbacks and motion callbacks between launch and termination, 603.98 seconds apart. The other house became visible around 60 seconds after launch. Its journal opened around 252 seconds and closed around 286 seconds. There was a brief occlusion around 338 seconds. The sampler began about three seconds after launch. The visible estimate uses sample pairs wholly within the confirmed house-only periods, from indices 2–8, 10–11 and 12–20, indexing the first row of that process as zero. CPU and energy sum differences across those spans, and footprint uses the included endpoints. The mixed run includes the same samples. These figures do not establish ten uninterrupted minutes of visible idle, Activity Monitor Energy Impact or battery runtime.
