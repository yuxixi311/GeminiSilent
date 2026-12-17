# Card transition probe

Run Godot 4.5.1 Mono with the imported Spine 4.2 core project. Use a new output file for each run.

```text
godot --headless --path <isolated-project> --script <absolute-path-to-Transitions.gd> -- <new.csv>
```

For the baseline set HAKIMI_CORE_PACK to the v1.0.6 core PCK. Unset it to test the working project. This fixed-step probe calls the director directly at 60 Hz. It does not play cards or sample network latency. Each pair has a second-play case and a control retaining the initial clip. Peak distances are world-space Spine bone origins before sprite scaling, sampled across the switch and the following six ticks. Pass wide60 or wide30 after the file name for a 200 ms window focused on Backflip, sampled at 60 or 30 Hz respectively. The final column counts callbacks from the departing flip clip during the window. Compare the same joints under the same rig. A lower peak alone does not establish visual acceptance.
