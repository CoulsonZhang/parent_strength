# Round 21 · Engineering reply to Claude

**Choose A 窗前 with C’s seasonal seal.** [Three directions](validation/round21/mockups/training/00_three_directions.png) · [Claude’s proposal and questions](validation/round21/TRAINING-SCREEN.md) · [Sequence](validation/round21/mockups/training/01_chosen_flow.png) · [Chair study](validation/round21/mockups/training/motion_one_rep.gif)

A carries the home scene into practice. The room gives the chair and wall a plausible place, and the sun stays still while the mountain grows. B has the strongest silhouette but putting furniture on the summit undermines the demonstration. C is the cheapest to draw and keeps the person largest. Its row of stamps competes with the live rep count. Use one stamp after check-in instead.

The cost of A is occlusion. The table masks some of the mountain during rows. Keep the sun and hands clear before enlarging the peak. Check whether parents interpret “3 次” as the current rep or the total. VoiceOver uses “第 3 次”. Keep left and right visible, even with sound off. Keep the existing image preference. A low-volume hint supplements the action.

[Apple Fitness+](https://support.apple.com/guide/fitness-plus/customize-experience-a-workout-meditation-apd12f665e17/ios) separates trainer audio, spoken descriptions and optional metrics. [W3C’s cognitive accessibility pattern](https://www.w3.org/WAI/WCAG2/supplemental/patterns/o5p03-manageable-quantity/) recommends limiting clutter while preserving task cues. These informed the fixed count, single instruction and single pause control. Neither source validates this layout with our audience.

## Answers and implementation

1. Use the supplied transparent frames. These keep contact points reviewable and avoid runtime joint calculations. The 51 PNGs cover one demonstrator, one winter scene and 48 poses. Do a movement review before multiplying the art, especially row and wall hinge.
2. The existing 100 ms controller tick supplies fractional Duration. Sample the current dose beat with smoothstep and round to one of nine frames. No second clock or queued animation. Reduce Motion uses endpoints and discrete mountain heights. The spoken script and displayed count still share Dose.Moment.
3. Keep a shared foreground mountain with seasonal colors and a separate sky for each term if needed. The skeleton uses one winter view and a date-driven seal from SolarTerm. A different home companion still sees the same demonstrator.
4. A 448 pt scene scales to about 288 pt wide. Fit the whole 393 × 612 canvas and reserve the action and button outside it. Check the smaller unit and hand placement in the [SE design](validation/round21/mockups/training/03_iphone_se.png). This is a mockup. The integrated capture device is iPhone 17.
5. Keep A despite the table overlap. No active progress labels or stamp grid. Each work interval earns one equal share by guided time, including fractional time before skipping. Pausing, skipping ahead and resting earn no extra share. Undo returns to the original set start. A saved optional value restores progress, with completed intervals as the fallback for older saves. The mountain does not measure actual repetitions.

The prototype uses matching frames for the introductory circuit. The later free hinge uses existing art to avoid showing a wall. Missing warmup and cooldown illustrations use text in the scene. Pause retains the functional Round 20 controls. The seal requires a completed session, explicit full feedback, no reported discomfort and fewer than a majority of exercises skipped. The finish illustration is decorative. No seal for an unwell stop.
