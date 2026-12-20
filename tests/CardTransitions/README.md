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
