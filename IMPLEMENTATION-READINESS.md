# Round 8 | SwiftUI implementation readiness

Scope is Claude's BRIEF8.txt screen list, counting the three questions
separately. DESIGN-V3.md sections 8-12 in that workspace supply interaction
details. This maps the requested set, pending comparison with final PNGs.
Claude owns the effects and visual assets. The enamel theme and mug stay.
Mountain and light are illustrations inside content areas.

## Screen map

14 existing states need adaptation. Seven screens have no production UI.
Paths below are relative to ParentStrength/Views unless qualified. Numbers
are engineer-days for one iOS developer with approved art and Chinese copy,
including wiring, basic accessibility and focused tests. Family estimates
use fixtures behind an interface. Shared work is budgeted separately.

| # | Screen | Current SwiftUI entry | Remaining work | Days |
| --- | --- | --- | --- | ---: |
| 01 | Elder home | RootView.Screen.home -> HomeView | Replace two role buttons with one active elder, greeting, selected companion, weekly count, Start, calendar and settings. | 1-2 |
| 02 | Safety, place | SafetyViews.swift / PlaceCheckView | Restyle equipment rows and back/next. Preserve spoken prompts. | 0.5-1 |
| 03 | Safety, body | SafetyViews.swift / BodyCheckView | Restyle both choices. Keep unwell exit and prior symptom review. | 0.5-1 |
| 04 | Rest / 120 | SafetyViews.swift / StopAndRestView | Cover before/during variants and unavailable-call message. Keep call action clear. | 0.5-1 |
| 05 | Prepare | WorkoutView.swift / PlayerView.preparation | Fit preparation copy and countdown on SE. | 0.5-1 |
| 06 | Warmup | PlayerScene / PlayerView | Style timed cues and next preview without requiring exercise art. | 0.5-1 |
| 07 | Exercise | PlayerView / ExerciseImages | Resolve selected pair, validate both images, preserve side, audio, hide-images and missing-art states. | 1-2 |
| 08 | Transition | PlayerScene handling .transition in PlayerView | Use upcoming move's pair and setup cue. Keep timer stable. | 0.5-1 |
| 09 | Pause | WorkoutView.paused | Style resume/end, interruption reason and return to count-in. | 0.5-1 |
| 10 | Difficulty | CheckInViews.swift / CheckInView step 1 | Restyle four options and unanswered state. | 0.5-1 |
| 11 | Discomfort | CheckInView step 2 | Preserve exclusive none, multi-select, save before advancing and dizziness branch. | 0.5-1 |
| 12 | Completion amount | CheckInView step 3 | Preserve suggested answer, edits and save failure recovery. | 0.5-1 |
| 13 | Check-in done | CompletionView / CompletionMark | Compose mountain, light, mark and live monthly count. Include static finish and early stop. | 1-2 |
| 14 | Calendar | CalendarView | Replace role legends and TrainingLog filtering with one profile. Keep month controls and video route. | 1-2 |
| 15 | Character pick | Missing. Models/WorkoutModels.swift has Person.characterID | Eight choices, empty/selected states, explicit confirm, persistence, reselect and interrupted first run. | 1-2 |
| 16 | Settings | Missing. RootView.Screen.askReminder and Workout/Reminders.swift cover opt-in | Build hub, address editing, character and family routes, permission state and reminder disable. | 2-3 |
| 17 | Elder consent | Missing. FamilySharing.approve handles a session | Show named requester, fields, period and decline. Wire pending, grant, failure and withdrawal states. | 2-3 |
| 18 | Family overview | RootView.Screen.family is a placeholder outside physical-device DEBUG FamilyLab | Build read-only list from FamilyCache and ProfileStats.dashboard, local labels, weekly days, freshness, empty/stale/revoked states. | 2-3 |
| 19 | Elder detail | Missing. Reuse CalendarView grid geometry | Filter full cache by FamilyProfile for month, deduplicate dates. The five recent rows cannot populate a calendar. | 1-2 |
| 20 | Invite QR | Missing. FamilySharing.invitation presents system sharing | Render live code, link and numeric fallback, expiration, rescan after install, cancel/reissue and connected state. | 2-3 |
| 21 | Child setup | Missing. App opens on elder home | Add child entry, requester name and local elder label, optional address preference, validation and return to pending invite. | 1-2 |

Screen subtotal is 9-18 days existing plus 11-18 days new. Allow another
1-2 days for shared Theme.swift components and asset import, 2-4 for active
profile routing and history migration, and 2-3 for integrated device checks.
**25-45 engineer-days to a fixture-backed build.** No art production, new
exercise releases, backend deployment or external review in this figure.

### Delivery order and dependencies

1. Establish active profile identity first. RootView.Screen, Person.find,
   TrainingLog and CalendarView still use Person.Role. Preserve both histories
   on shared devices. Ask which profile to open if ambiguous. Test restart,
   interrupted sessions and counts with two existing profiles. Never merge by
   name. Then implement 01-16 with the shared theme and local assets.
2. First launch without an invite goes to pick. With an invite, show consent
   first, then pick even after decline. Keep training usable offline. On
   interrupted selection resolve "default" to min on next Home per design.
   Keep the choice local pending reconciliation with the optional owner-only
   CloudFamilyStore.syncCharacter path. Never use it as a family identifier.
3. Build 21 -> 20 -> 17 -> 18 -> 19 across two simulated users. A scan
   opens a request. Only the elder can grant access. Decline or timeout must
   publish nothing. Keep shared dates distinct from last successful receipt
   time. FamilyCache has no receipt timestamp. A stale feed cannot establish
   that an elder skipped training.
4. Regression coverage beyond the board includes trained-today, symptom
   review, round rest, cooldown, resume after background, count-in, end
   confirmation, video, reminder and error screens. Check SE and large
   phone, large text, VoiceOver order, Reduce Motion, audio interruption
   and missing assets. Verify 120 failure with a test double.

### Additional work before live sharing

Rough incremental engineering ranges assuming an approved service and
existing account infrastructure. Re-estimate after choosing the provider.
See [ARCHITECTURE.md](ARCHITECTURE.md) for unresolved release gates.

| Gap | Required outcome | Days |
| --- | --- | ---: |
| Child-originated requests | FamilySharing currently creates an elder-owned share. Add request service, expiring single-use links/codes, routing, recipient binding and redemption without transferring ownership. | 4-8 |
| Consent lifecycle | Persist per-recipient scope and decisions, enforce before publication and retry, handle withdrawal, deletion and account changes. Session approval alone is insufficient. | 4-7 |
| Family data contract | DESIGN-V3 section 11 shows dates only. SessionSummary v2 also transmits status and durationSeconds. Resolve scope before promising privacy. For dates only, version the payload, retire old rows/queue entries and test strict decoding. | 2-4 |
| Live integration | Test separate accounts on signed devices, offline retry, stale cache, revocation and re-invite using synthetic data. | 2-4 |

Additional estimate is 12-23 days under those assumptions. Keep real data
out of the prototype while provider and privacy reviews remain open.

## Design handoff checklist

Deliver editable masters and separate, unframed assets. Phone PNGs are
references. Supply dimensions in points, crop bounds, export scale, layer
order, palette values, Chinese copy and accessibility descriptions. Keep
text, timers, counts, selection outlines and QR payloads in SwiftUI.

### Character matrix

Use stable IDs from DESIGN-V3 section 9 unless design supplies a mapping.
Each exercise cell means two separate images, start and effort. Home is a
relaxed scene pose. Pick is a portrait. Both are independent of training.

| ID | Pick | Home | 01 | 02 | 03 | 04 | 05 | 06 | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| lan | 1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 14 |
| guo | 1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 14 |
| min | 1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 14 |
| qiang | 1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 14 |
| yue | 1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 14 |
| song | 1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 14 |
| zhen | 1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 14 |
| bo | 1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 14 |
| Total | 8 | 8 | 16 | 16 | 16 | 16 | 16 | 16 | 112 |

| Existing image stem | Start | Effort | Registration check |
| --- | --- | --- | --- |
| 01_chair_stand | Seated | Standing | Seat and shoes stay aligned |
| 02_wall_pushup | Arms extended | Near wall | Palms and wall fixed |
| 03_dumbbell_row | Weight down | Elbow drawn back | Support hand and table visible |
| 04_hip_hinge | Upright | Hips back | Both weights clear of legs |
| 05_heel_raise | Heels down | Heels up | Table edge and toes fixed |
| 06_weighted_stand | Set for hold | Steady hold | Show loaded side clearly, no invented repetition |

- Proposed keys are v3_min_pick, v3_min_home and e.g.
  v3_min_01_chair_stand_start / v3_min_01_chair_stand_effort. Export
  transparent squares on identical bounds per pair. Supply vector masters,
  PDF or scale-specific PNGs plus a manifest of IDs, revision and anchors.
  Check all 96 keys. Fall back as a pair to the existing 12 generic assets,
  then to the text layout. PlayerView currently checks only the start file.
- ExerciseLibrary.current disables mirroring for row. Use a side-neutral
  drawing there or add 16 left-side exports and explicit lookup. Weighted
  stand mirrors on switch. Check equipment, hair and any asymmetric details
  under reflection. Keep lettering out of art. Transition reuses the pair.
  Future moves add 16 base images each. Draft moves are excluded.

### Environment, icon and controls

- Home needs the empty room, window mask, floor, chair/contact anchors,
  foreground props and separate light overlay. Provide the selected
  character's insertion point so the seat meets the body at every crop.
- Mountain needs sky, sun/glow, distant ridge, middle ridge, near slope
  and light wash in one coordinate space. Supply Home window and completion
  crops, clear areas for live text, and a flattened still for Reduce Motion.
  Provide the completion stroke path and timing if replacing CompletionMark.
- Mug needs three enamel color studies and one selected square 1024 px
  opaque master with editable layers, no rounded mask. Supply small-size
  proofs. Add an AppIcon set and verify target wiring at integration.
  The current catalog contains only the 12 exercise imagesets.
- Supply custom profile markers, safety/equipment symbols and calendar
  marks or exact system symbol names. Include selected, disabled and
  pressed examples, plus final individual frames and the overview board.
