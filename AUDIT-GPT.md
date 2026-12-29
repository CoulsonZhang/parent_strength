# Round 9 · Independent evidence audit for 硬朗

**Keep two spaced sessions. Treat 18 minutes as a practice circuit. Remove loaded walking from consideration and stop asking learners to beat the timer.** The largest mismatch is #5. Even the low target of ten heel raises would take at least 100 seconds at the illustrative pace below. The current window is 45 seconds.

This is a comparison with one manual, not clinical clearance or validation of the proposed doses. No plan, guidance, screening, or app behavior changes in this round.

## What was compared

- Book citations are **LF line numbers** in [growing-stronger.txt](growing-stronger.txt), Seguin et al., *Growing Stronger* (Tufts/CDC). Use e.g. `sed -n '1843,1848p' growing-stronger.txt`. E1–E12 mean book exercise numbers. **N** means no matching prescription in the program inventory (2689–2700, 2971–3010) or detailed instructions (1344–2156). A nearby citation names a comparator or general rule only. Absence leaves an evidence gap.
- Product baseline is [PROJECT.md](PROJECT.md), MVP and owner decisions, plus Round 6 `EXERCISE-LIBRARY.md` §§2–6, read from `../cz-parent-strength-claude/` because this workspace lacks that file. Source fingerprints are in [the review diff](library-v2.diff.json). Decisions below are independent of the earlier verdicts. Art comments are specifications, not a visual inspection.
- [ExerciseLibrary.swift](ParentStrength/Engine/ExerciseLibrary.swift) has six current entries and 18 unschedulable drafts. Use Swift IDs, not array offsets. PROJECT originally specified #3 at 8–12/side and #6 at 20–30 s/side. Round 6 suggests 5–6 and 20 s. Current overrides are 4–5 and at most 20 s. #5's name says chair but equipment and coaching use a table. #2's name includes table but its guide uses wall. Reconcile all labels before release.

## Exercise decisions

**Keep** preserves the movement. **Change** revises dose, role or execution. **Replace** removes that variant from consideration in favor of the named alternative. **Flag** withholds it pending evidence and professional review. All are review proposals. Even a keep inherits the timing and safety changes below. The second column gives today's or proposed library target per round, twice per full session. A slash with “side” means each side. Doses without s are reps.

**Shared rules for every row.** Use controlled motion, breathe continuously, never speed up to finish (1273–1282, 1307–1309, 1612–1617). Respect the existing exclusions and stable supports in §§2–4. Stop for symptoms as below. Freeze progression for all timed practice and all N entries. Book progression applies only to a matching, observed full prescription. No automatic swaps or upgrades.

| # and ID | Library dose | Decision | Evidence and proposed action |
|---|---|---|---|
| 01 chairStand 椅子起立 | 8–12 | Keep | E1 starts standing toward a chair, 4 down, pause, 2 up, 2×10. Seated start is a variant. Control contact, avoid pitching onto toes, allow hands or reduced depth before any loading. No automatic split squat (1376–1425). |
| 02 wallPush 推墙 | 8–12 | Change | E2 wall only, 4 in, pause, 4 out, 2×10. Clear wall, hands at shoulder height, feet planted, elbows soft. Scale distance individually. Neither fixed centimeters nor table progression follows (1450–1465). |
| 03 row 单手划船 | 4–5/side live | Flag | N. Even four at a generic 2+4 count exceed 20 s at the example pace. Retain supported neutral trunk, no twist, set weight down before switching. Review separately, no load increase (1273–1282, 2285–2287). |
| 04 hinge 弯髋 | 8–12 | Flag | N. E12 is floor back extension, no RDL instruction (1965–1977). Remove first-session dumbbell cue in any revision. Review unloaded #9 and trunk control first, no angle or weight unlocked by week. |
| 05 heelRaise 踮脚 | 10–15 | Change | E3 “toe stand” raises heels, 4 up, hold 2–4 s, 4 down, 2×10. Show forefoot contact, stable counter for balance, no leaning. Hold belongs at baseline. Exclude stair progression (1480–1503). |
| 06 suitcase 提重站立 | ≤20 s/side | Flag | N. Static hold differs from walking. Keep support available, level shoulders and breathing, stop if grip fails. No automatic heavier hold or #15 (1307–1309, 1843–1848). |
| 07 supportedSquat 扶桌浅蹲 | 8–12 | Change | E1 permits hand assistance or 4–6 inches of descent. Table-only setup is adapted. Use a stable chair target, controlled descent, no deeper squat on pain (1382–1425). |
| 08 splitSquat 前后蹲 | 4–6/side | Flag | N. E6 uses stairs and rail (1688–1717). Eight weeks and 12 chair rises do not establish split-stance readiness. Keep #1, require balance and knee review. |
| 09 wallHinge 碰墙弯髋 | 8–12 | Flag | N. Wall contact is a local unloaded teaching aid. Review clearance, back position and symptoms before considering #4. E12 gives no such ladder (1965–1977). |
| 10 kickback 后抬腿 | 5–6/side | Change | N. Hip extension differs from E8 lateral raise and E10 knee flexion (1784–1793, 1893–1902). Relabel as accessory, no hinge credit. Keep support and avoid arching, remove quota. |
| 11 counterPush 推桌 | 5–10 | Replace | Use #2 wall version. E2 prescribes a clear wall (1450–1465). A wedged table and 12 wall reps do not validate furniture or readiness. |
| 12 seatedPress 坐推 | 8–10 | Flag | E7 allows sitting but presses overhead from shoulder level, 2 up, pause, 4 down, 2×10, no elbow lock (1749–1760). Local diagonal partial press needs separate shoulder review. Do not silently extend range. |
| 13 seatedRow 坐姿划船 | 8–12 | Flag | N. Seated forward lean still needs trunk control. Stage weights within reach, no floor pickup or automatic back-pain substitution. E5 trains elbow flexion (1643–1669). |
| 14 seatedCurl 坐姿弯举 | 8–12 | Keep | E5 permits seated curls, elbows close, rotate forearms, 2 up, 4 down, 2×10. Part II onward. Arm accessory only, preserve back work separately (1630–1670). |
| 15 suitcaseWalk 提重慢走 | 20 s/side | Replace | **Direct conflict** with categorical warning against dumbbells while walking (1843–1848). Retire this ID from selection. Use unloaded walking only for warm-up (1344–1352), no carry credit. |
| 16 seatedHeel 坐姿踮脚 | 12–15 | Change | N seated. E3 is standing (1480–1492). Keep unloaded seated practice distinct, forefoot down. Remove thigh dumbbell progression and quota. |
| 17 toeRaise 勾脚尖 | 10–15 | Change | N. Heels stay down, opposite E3 (1480–1487). Separate ankle accessory, supported or seated, no heel-raise credit or longer hold by default. |
| 18 tandem 前后脚站 | 20 s/side | Flag | N. E3 counter support does not prescribe tandem stance (1480–1492). Keep both hands supported, widen stance if unstable, no fingertip progression. No calf credit. |
| 19 singleLeg 单脚站 | 10–20 s/side | Flag | N. E8 moves one leg with support, no timed balance test (1784–1793, 1808–1812). Keep two hands, toe contact option. No automatic move from #18. |
| 20 sideRaise 侧抬腿 | 5–6/side | Change | E8 Part II, 2 up, pause, 4 down, 2×10/side. Stable table adapts chair support. Toes forward, supporting knee unlocked. Classify as hip abduction, no hinge credit or ankle weights (1784–1816). |
| 21 seatedMarch 坐姿抬膝 | 10–16 total | Flag | N. E11–12 are paired floor work (1834–1839, 1929–1977). Count alternating total separately, seated upright, no added pause or carry credit. |
| 22 wallPlank 扶墙撑 | 2–3 × 10 s, 5 s breaks | Flag | N. Static forearm support differs from E2 (1450–1465). Keep breathing cues, no distance increase. Needs discrete rest events. Three holds plus two breaks take 40 s. |
| 23 wallReach 扶墙抬手 | 6–10 | Replace | Prefer seated finger march #25 for mobility review. E4 uses an imaginary wall and three movements, not wall-contact slides or a pain workaround (1520–1552). No push credit. |
| 24 kneeExtension 坐姿伸腿 | 5–6/side | Change | E9 Part III requires ankle weights and E10 pairing, 2×10/side with 1–2 min rest. Keep only an unloaded adaptation with #26, supported seat, flexed foot, controlled return. No squat credit (1834–1841, 1862–1874). |

## Program decision

**Schedule.** Keep Tuesday and Friday. The scheduling chapter favors three nonconsecutive days (1183–1188), but the program accepts 2–3/week (1297–1301). The library's ≥48 h is a local rule. [Reminders](ParentStrength/Workout/Reminders.swift) suggest dates. [Person.nextProgram](ParentStrength/Engine/WorkoutPlan.swift) does not enforce recovery. Check actual last effort including partial sessions before offering another. Never double up to catch up.

**Duration.** The book gives a 45-minute scheduling example (993–994), not a mandatory duration. Current math is 60 + 165 + 2 × (6 × 45 + 5 × 15) + 45 + 120 = 1,080 s. Only 540 s are work windows, including switches. E1–3 rest about a minute between consecutive sets, glossary 1–2 minutes (1392–1393, 1460–1461, 1486–1487, 3250–3255). Our same exercise returns after 345 + 45 − 45 = 345 s from its end, mostly other activity. The 15 s transitions and 45 s round break do not implement straight-set rest.

The manual warms up with five minutes of walking or aerobic equipment (1344–1361) and finishes with four stretches held 20–30 s and repeated or switched (2005–2011, 2021–2036, 2057–2059, 2092–2106, 2137–2155). Even eight 20 s holds exceed 120 s. Six bilateral 2×10 exercises at six seconds per rep already need 720 s. Add 360 s rest and 300 s walking and that is 23 minutes before setup, pauses, side work or stretching.

**Two product choices.** For the 18-minute pilot, use optional slow practice with no rep minimum, stop early and rest. To fit a full walk, one budget is 60 setup + 300 walk + 2 × (4 × 45 + 3 × 15) + 90 break + 180 cooldown = 1,080 s. This requires a new four-slot plan, a reviewed subset of stretches and a coverage review. It sacrifices two slots per round. If six slots and current timing are fixed, disclose the shorter warm-up and cooldown. For fidelity, offer a separate flexible-length consecutive-set program with actual rests and exercise-specific targets. Neither option is enabled.

### What 45 seconds buys

Counts are not defined as seconds. For planning only, assume one second per count, omit unspecified pauses and allow no setup loss. These are optimistic capacities, never coaching targets.

| Movement | Seconds for ten | Whole reps in 45 s | Whole reps in 20 s |
|---|---:|---:|---:|
| E1, E5 or E8 at 2+4 | 60 | 7 | 3 |
| E2 at 4+4 | 80 | 5 | 2 |
| E3 at 4+2–4+4 | 100–120 | 3–4 | 1–2 |

A two-sided E8 set needs at least 125 s including the app's 5 s switch. The same calculation for #3 is illustrative only. Current 4–5/side allows 4–5 s per rep. A timer ending early says nothing about whether the weight was excessive. Give the learner time to return safely, pause for setup, and never transfer unused time into a faster second side.

### Rotation and progression

The 12 weeks are log sheets, not a fourth stage or a week-12 graduation (1283–1306, 2324–2331, 2971–3010). The sheets accumulate exercises (2350–2361, 2460–2479, 2680–2709). At twice weekly, eight weeks give 16 scheduled visits versus 24 over twelve.

| Weeks | Book | Round 6 and decision |
|---|---|---|
| 1–2 | I, bodyweight E1–4 for at least two weeks | A/A already includes loaded #3 and #6, #4 unloaded only initially. Prefer a separate bodyweight introduction. Keep optional reduced second round as practice, never count it as two full sets. |
| 3–4 | Retain I, add II E5–8 | Proposed A/B introduces six new tasks at once, even with family present. Retain common anchors, introduce at most one reviewed change per visit. Do not unlock on date alone. |
| 5–6 | Continue I+II for at least four weeks (1818–1820) | Week 5 deload and week 6 increase are local choices. Allow recovery, no scheduled increase. Count actual exposures per movement. |
| 7–8 | III adds E9+10 and E11+12 in pairs | Keep week 8 review as a retention checkpoint. No forced progression, floor work or ankle weights. Week 7 limit of two upgrades is local. |
| 9–12+ | Continue recording and reassessing | Extend follow-up through week 12, repeat tolerated stage after interruptions, consider lower loads (2303–2310). Library §5.5 exact reset weeks are unverified. |

Live A v2 and B v1 exchange only #3/#4 order, alternating after a completed session from the start. No two-week gate. Both give each movement four planned sets/week. Draft B v2 (#7,10,18,13,12,21) is unavailable. Under §5.2 rotation each exact movement gets two sets/week from week 3, A ten visits and B six over eight weeks. Tandem does not repeat calf work, kickback does not rehearse the hinge, marching does not repeat a carry. Do not claim four equivalent sets. Keep draft B blocked.

**Load review.** Part II suggests 2–3 lb (about 0.9–1.36 kg) initially, not a blanket 1–2 kg. It describes a challenging ten and reassessment after a week or three sessions (1605–1617, 1630–1634). Chapter 6 describes moderate difficulty, fewer than eight as a warning, and review after two weeks (2180–2191). Use the explicit decision tree for human review (2217–2223, 2238–2287).

1. Illness, injury, marked soreness, unknown form or incomplete observation block increases. If load prevents two clean tens, reduce. A time cap is missing evidence.
2. If ten requires rest to preserve form, maintain. A few more possible suggests a slightly heavier second set next visit. Capacity for twenty continuously suggests both sets heavier. Ask about capacity, never require a twenty-rep test.
3. The project's 4–6/10 talk cue, two upper-limit sessions, three spare reps, next-day check and slow-three-before-load ladder are local. Keep symptom checks, avoid using effort alone to infer capacity. A three-count descent can actually shorten a prescribed four-count return.

**Safety before substitutions.** The book's questionnaire specifically addresses inactive people over 69, then p.16 broadens physician approval to anyone over 69 or any positive answer and recommends consultation for chronic disease (668–671, 787–799). Document this as the manual's rule, not a universal modern age cutoff. [CDC guidance for chronic conditions](https://www.cdc.gov/physical-activity-basics/guidelines/chronic-health-conditions-and-disabilities.html) also advises professional input on appropriate activity. An owner report of no known injuries does not answer screening questions.

Prefer the explicit day-off guidance (1211–1247) over the fallback wording at 1326–1328 or §5.6's 0–3 pain permission. Defer with illness, unusual fatigue, pain/swelling, new symptoms, symptomatic hernia or clinician restrictions. Preserve urgent stop guidance for chest symptoms, breathing difficulty and neurological signs, end the day for dizziness. No automatic pain substitutions, including §5.2's #12→#2 which contradicts §5.6. Have a qualified reviewer reconcile the questionnaire, emergency localization and return rules before use. The book does not validate the app's numerical pain thresholds or emergency script.

## Proposed additions and diff semantics

[library-v2.diff.json](library-v2.diff.json) is an offline overlay by stable ID against the fingerprinted library and Swift catalog. Apply changes conceptually to existing records, append additions, preserve exclusions and historical IDs. Defaults cover every row. No decision grants approval. Replacement links are review alternatives in their own roles. Keep the review file outside the synchronized app folder. Library version 2 is independent of exercise, plan and snapshot versions.

- **25 fingerMarch** uses a chair. E4 sequences an imaginary climb, behind-back reach and forward palms-out reach, about 10 s each, three cycles (1520–1552). Review one seated cycle for practice, omit if shoulder range is unsuitable. Allow transitions or stop early. Full holds alone take 90 s.
- **26 supportedKneeCurl** pairs with #24 only after Part III review. Keep thigh aligned, foot flexed, heel toward buttock, table support (1834–1841, 1893–1916). The unloaded pair changes equipment and dose. Neither is the book's weighted 2×10/side. Keep both outside the six-slot plan unless redesigned.
- **27 unloadedWalk** uses a clear indoor route for the full five-minute warm-up (1344–1361), never while carrying weights. **28 neckBackStretch** uses a chair, palms away at chest height, back neutral, breathe, release and repeat (2137–2155). Two 20 s holds with a local 5 s release fit 45 s of cooldown.
- Defer E6 stairs/rail, E11–12 floor pair and ball squeezes (1688–1717, 1929–1977, 1582–1594) given §4.1, equipment and grip requirements. E5 and E8 already have candidates. Avoid duplicate IDs.

Each practice dose replaces the old displayed quota. Counts are first and return movement counts, not timer seconds. Preserve the pauses described above. Side caps and switch share one window. Holds are ceilings, early finish leaves recovery time. #22 uses two cycles for review. Earliest part is a minimum, never authorization. Before promotion, regenerate copy, TTS and art together, verify equipment and review each exclusion.

## Engine options and acceptance criteria

| Mode | Required behavior | Cost |
|---|---|---|
| Timed | Fixed windows, no promised count. Preserve pause, skip and early rest. | Minimal change to timing. No rep or capacity inference. |
| Rep-led | End each set or side by explicit Done or Stop. Rest starts after confirmation. Use timed holds and rests where prescribed. | Variable duration, more taps. Show estimates, no forced advance. |
| Hybrid, preferred pilot | Fixed budget with optional Done, optional actual count and guided tempo. At cap cue safe finish, leave actuals unknown unless supplied. | Keeps simple countdown and permits early rest. Still cannot prove full dose. |

1. **Prescription.** [WorkoutPlan.swift](ParentStrength/Engine/WorkoutPlan.swift) stores a string target, guide, slot pattern and one load category per ID. Add typed dose variants matching the diff plus reps with target, set count, side order, tempo counts, explicit hold seconds, switch and inter-set rest, load value/unit per set, completion policy and optional cap. Separate training role from slot eligibility. Validate review, equipment, pair requirements and stage before composing. Remove the six-slot invariant only for a new plan version.
2. **Execution.** [WorkoutTimer](ParentStrength/Engine/WorkoutTimer.swift) requires positive seconds and can advance across intervals. Represent open work as waiting for input with elapsed time, never zero or a fake long interval. Consume no elapsed overshoot across a confirmation. Drive [CoachScript](ParentStrength/Workout/CoachScript.swift) and [WorkoutView](ParentStrength/Views/WorkoutView.swift) from the same set, side and subphase events instead of hardcoded 20/25 and a universal dumbbell switch cue. Distinguish alternating totals, repeated holds and side-specific skips.
3. **Evidence.** Keep immutable prescription and separate local results keyed by session, exercise ID/version, set and side. Store nullable actual reps, active hold seconds, load and unit, form, reserve category, symptoms, next-day response and outcome (done, capped, skipped, stopped). [WorkoutModels](ParentStrength/Models/WorkoutModels.swift) currently stores session check-in and skips. Progression.update derives ID-specific levels from global feedback, two qualifying easy sessions per step, up to reviewIncrease. That is no measurement of a particular set. Missing data never implies success. Keep details off the family payload.
4. **Compatibility.** Version SessionProgram and timer snapshots together. [WorkoutController.restore](ParentStrength/Workout/WorkoutController.swift) accepts format 1 only and falls back to BeginnerV1 for missing programs. Preserve legacy replay without remapping. Persist new cursor, open/paused state, elapsed or remaining, recorded sides and event IDs atomically. Resume paused without duplicate speech, results or progression. Reject unknown formats.
5. **Before enabling**, test legacy 1,080 s playback and nil snapshots, invalid plans, blocked drafts, missed weeks, partial rounds, different loads by set, early Done, cap without count, side switch pause/restore, #21 totals, #22 breaks, symptom stop, large time jumps, silent family fields and no progression on unknowns. Observe real setup and switch times with learners before fixing caps.
