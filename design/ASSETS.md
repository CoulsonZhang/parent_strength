# Round 25 · 窗前

The active target compiles [HardyAssets.xcassets](ParentStrength/Resources/HardyAssets.xcassets) and [WindowMotion.json](ParentStrength/Resources/WindowMotion.json). The [CSV](../validation/round25/ASSETS-FULL.csv) lists every one of the 5,384 PNGs with point and pixel dimensions, scale, state, cropping, render mode and bytes. Resolve each file under the catalog as `<group>/<name>.imageset/`. Read the image filename from its Contents.json.

[Original handoff](../validation/round25/ASSETS.md) · [placements](../validation/round25/placements) · [references](../validation/round25/v22) · [simulator](../validation/round25/sim) · [comparison](../validation/round25/index.html)

Paths in the original handoff refer to the exporting workspace. In this checkout run `python3 tools/v26/windows.py` from the repository root to regenerate Windows.json. The app draws the layers, text, live controls and current state at runtime. Reference screenshots stay outside the target.

The eight character keys are lan, guo, min, qiang, yue, song, zhen and bo. Left-hand tracks have their own artwork. The catalog contains seatedTurn artwork for isolated review. It has no playable slot.

## Round 28

From the repository root run `python3 tools/v26/windows.py` to rebuild Windows.json. It uses the checked-in measurements in tools/v28/pages.json and adjustments in tools/v28/compile.py. The local Claude design workspace is needed only for re-exporting the v27 source art and references with tools/v28/export.py, calm.py and training_refs.py. Use /usr/bin/python3 with Pillow on the validation Mac. The calm window artwork removes the weights from the original eight scenes. AppIcon.appiconset uses the opaque 1024 px red mountain sunrise A.

After a Debug simulator build, boot PS-Pro393 and PS-SE and run `OUT=validation/round28/app bash tools/v26/tour.sh` followed by `/usr/bin/python3 tools/v28/report.py`. Keep OUT set to protect the Round 26 captures.

Round 59: all 103 lines are recorded in ParentStrength/Resources/Voice, Qwen3-TTS preset Serena, 24 kHz mono AAC, -18 LUFS. Xcode copies them to the bundle root. When a line's text changes, its recording must be made again; [tools/v59](../tools/v59) has the scripts and [voice.csv](../validation/round59/voice.csv) the measurements. Round59Tests checks that every line has one recording and that it ends before the next line is due.

For a recorded cue, add the line ID from ParentStrength/Resources/VoiceLines.json as a file in ParentStrength/Resources, for example `ready.1.m4a`. Keep the ID including dots. Check the built app bundle root for the file. Lookup order is m4a, wav, mp3, then system speech. Check timing against the cue interval before approving a recording.
