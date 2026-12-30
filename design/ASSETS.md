# Round 25 · 窗前

The active target compiles [HardyAssets.xcassets](ParentStrength/Resources/HardyAssets.xcassets) and [WindowMotion.json](ParentStrength/Resources/WindowMotion.json). The [CSV](../validation/round25/ASSETS-FULL.csv) lists every one of the 5,384 PNGs with point and pixel dimensions, scale, state, cropping, render mode and bytes. Resolve each file under the catalog as `<group>/<name>.imageset/`. Read the image filename from its Contents.json.

[Original handoff](../validation/round25/ASSETS.md) · [placements](../validation/round25/placements) · [references](../validation/round25/v22) · [simulator](../validation/round25/sim) · [comparison](../validation/round25/index.html)

Paths in the original handoff refer to the exporting workspace. In this checkout run `python3 tools/v26/windows.py` from the repository root to regenerate Windows.json. The app draws the layers, text, live controls and current state at runtime. Reference screenshots stay outside the target.

The eight character keys are lan, guo, min, qiang, yue, song, zhen and bo. Left-hand tracks have their own artwork. The catalog contains seatedTurn artwork for isolated review. It has no playable slot.
