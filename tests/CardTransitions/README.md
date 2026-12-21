# Card transition probe

Run Godot 4.5.1 Mono with the imported Spine 4.2 core project. Use a new output file for each run.

```text
godot --headless --path <isolated-project> --script <absolute-path-to-Transitions.gd> -- <new.csv>
```

For the baseline set HAKIMI_CORE_PACK to the v1.0.6 core PCK. Unset it to test the working project. This fixed-step probe calls the director directly at 60 Hz. It does not play cards or sample network latency. Each pair has a second-play case and a control retaining the initial clip. Peak distances are world-space Spine bone origins before sprite scaling, sampled across the switch and the following six ticks. Pass wide60 or wide30 after the file name for a 200 ms window focused on Backflip, sampled at 60 or 30 Hz respectively. The final column counts callbacks from the departing flip clip during the window. Compare the same joints under the same rig. A lower peak alone does not establish visual acceptance.

## Full card pool

Set `HAKIMI_CORE_PACK` to the candidate core PCK. Use an isolated Godot 4.5.1 Mono project with Spine initialized.

```text
godot --headless --path <isolated-project> --script <absolute-path-to-PoolCoverage.gd> --quit-after 1800
```

Require a zero exit code, the final check count with an empty failure list, and no engine script errors. The test calls the director directly at all three quality settings. It exercises nominal and missing anchors, aliases, deduplication and cleanup. Native card selection, real poison attribution, network ownership and visual acceptance require separate client runs.

## Repeated gesture regression

Use the same isolated Godot host, Spine extension and candidate core pack as for
the arm probe. Record the process exit code and the final status line.

```text
godot --headless --path <isolated-project> --script <absolute-path-to-GestureCadence.gd> --quit-after 350
```

Require exit code zero, two clip reports and `CADENCE failures=0`. The probe
samples a single cast of Bubble Bubble and Ricochet at roughly 60 Hz. It measures
total vertical hip travel, total variation of the torso and head rotation sum,
and the path of the left hand relative to the hip. Thresholds are local to the
current rig. A deliberate change of scale calls for a new visual review.
Confirm two casts of Bubble Bubble and four hits of Ricochet in the client.
Camera motion, hit timing and interruptions need those separate recordings.
