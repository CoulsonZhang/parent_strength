# Parent Strength scaffold · 2026-12-28

## Setup and run

Read PROJECT.md and checked the installed toolchain. XcodeGen was not installed. Created ParentStrength.xcodeproj and a shared ParentStrength scheme manually using Xcode 16 folder synchronization. No packages or tools were installed. The system selects Command Line Tools, so the commands below select Xcode 26.2 (17C52) for one invocation each.

Open ParentStrength.xcodeproj in Xcode 16 or later. Choose ParentStrength and an iPhone simulator running iOS 17 or later. Press Command-R, then tap 爸爸 or 妈妈 to start. Use 暂停, 继续 and 跳过 to exercise the timer. Press Command-U to run XCTest. Device signing and the provisional com.coulsonz.ParentStrength bundle ID need review before TestFlight.

## Implementation

- ParentStrengthApp registers the local SwiftData schema. Models contains one Person per role, many sessions per person and an optional CheckIn per session. Starting a workout creates a session. Reaching the end records the finish time and skipped interval count. Leaving early leaves the finish time unset.
- Engine stores the six exercises and targets in order. Preparation (60 s), warmup (165 s), round one (345 s), rest (45 s), round two (345 s) and cooldown (120 s) total 1,080 s. Each round has six 45 s efforts and five 15 s transitions. Rest and cooldown follow the last effort directly.
- WorkoutTimer accepts elapsed Duration values. Views supply monotonic time, pause on inactivity and require manual resume. Skip advances one interval and preserves pause. The countdown rounds fractional seconds up.
- Views contains Chinese PLACEHOLDER screens. Resources is reserved for future assets. Check-in entry, safety guidance, speech, reminders, calendar and sync are outside this scaffold. The prototype is for engineering review.

## Simulator verification

From the project directory, run

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -configuration Debug -destination 'generic/platform=iOS Simulator' build
```

**BUILD SUCCEEDED** (exit 0, Debug, iOS Simulator SDK 26.2, deployment target 17.0). Xcode skipped App Intents metadata extraction because this app has no App Intents dependency.

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test
```

**TEST SUCCEEDED** twice on iPhone 17, iOS 26.2 (exit 0, 6 tests, 0 failures per run). Five engine tests cover timing, order, pause/resume, skipping and terminal behavior. One SwiftData test reads a saved check-in from a fresh context in memory. The host app logged a successful Core Data store recovery on first launch only. Simulator plugin messages appeared on both runs. No manual UI walkthrough or iOS 17 runtime test was performed.

## Open questions

- Should unilateral exercises cue a side change halfway through the shared 45 seconds? The prescribed upper bound of 30 seconds per side exceeds that window.
- Should completion use full, partial and stopped as modeled, or a percentage? Should discomfort allow multiple selections?
- Should unfinished sessions be resumable after leaving the workout screen?

The supplied directory has no Git metadata. No repository was initialized and no commit was made.

# Round 2 · 2026-12-28

This section supersedes the local-only setup and unfinished-session behavior above. No dependencies, account changes, signing team, or Git commits were added.

## Implementation and decisions

1. Linked Config/ParentStrength.entitlements and Config/Info.plist in both app configurations. Device builds request the private database explicitly. Simulator builds keep the same local store with CloudKit disabled so unsigned development and XCTest work offline. A store initialization error displays a Chinese message and leaves the store intact.
2. Removed role uniqueness, made both ends of relationships optional with inverses, and used optional attributes or defaults for mirroring. A disk migration test builds the original schema and reopens it with the new models. New profiles and sessions have UUIDs. Legacy IDs can be nil. Opening a role assigns missing profile IDs. If devices independently create the same role, new sessions use the lowest available UUID for that role after sync. Existing histories remain separate pending explicit reconciliation.
3. WorkoutSession stores person, start/end, endReason, total skipped intervals and skipped work by round and exercise name. Skips save immediately. Reaching the end even via skip marks completed, the stop button marks stopped, and navigating back marks left. Backgrounding pauses. Crashes can leave an open session. CheckIn separately holds recordedAt, difficulty, completion (full/partial/stopped) and discomforts. The old single value remains readable. Multiple symptoms exclude none, and an empty selection normalizes to none. A missing check-in means no feedback. Entry UI remains for the design pass.
4. CuePlanner uses elapsed whole seconds per interval. All phases speak on entry. Additional cues fire at preparation 30, warmup 90, exercise 20 and rest 35. Delayed ticks use only the latest due cue in the current interval. Pause, resume, skip, stop and finish are events. A paused skip leaves the timer paused. Stop interrupts safety, safety interrupts normal speech, and only the latest normal entry/control waits behind safety. Inactivity silences speech. No separate UX script was present, so Chinese wording and offsets are provisional.
5. WorkoutSpeech requests zh-CN at 84% of the default rate. Playback mode supports the silent switch, ducking is released after speech or cancellation, and stale callbacks are ignored. 显示动作示意图 persists on Person, defaults on, and controls the SF Symbol placeholder during work. Final artwork is pending.

## Family sharing design

Recommend one invitation-only [CKShare](https://developer.apple.com/documentation/cloudkit/ckshare) per consenting parent, with public access disabled and read-only permission for named children or coaches. Each owner keeps their own Apple Account. A parent device with both profiles must share each independently.

- [SwiftData private mirroring](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices) handles the same account across devices. Family Sharing or a family iCloud+ storage plan does not give children access to a parent's private database. Sharing account credentials would expose unrelated private information and prevent selective revocation.
- The shared database is the recipient's view of accepted shares. CKShare grants access. Simply opening the shared database grants nothing.
- Next phase should publish only approved session summaries into a separate custom CloudKit zone per profile in the owner's private database. Keep SwiftData-managed records untouched. Backfill missing stable session IDs before export. Use session IDs for idempotent updates and deletions, retry offline writes, and omit personal preferences. Add CKSharingSupported, system invitation UI and scene acceptance handling. Read accepted zones via sharedCloudDatabase, refresh changes, and clear cached summaries on revocation or account changes. Test isolation with two parents and a third account. Cross-account publishing, invitations and dashboard UI are design only this round.

## Owner setup before device testing and TestFlight

1. With an authorized paid developer team, open Apple Developer → Certificates, Identifiers & Profiles → Identifiers. Register or select the explicit App ID `com.coulsonz.ParentStrength`. Register an iCloud Container with identifier `iCloud.com.coulsonz.ParentStrength`. On the App ID enable iCloud with CloudKit support, configure and assign that container, enable Push Notifications and save. If identifiers are unavailable, update the bundle ID in both project configurations and the container in both the entitlements and ParentStrengthApp.swift.
2. Open ParentStrength.xcodeproj → ParentStrength app target → Signing & Capabilities → All. Select the same Team and automatic signing. Confirm iCloud → CloudKit with the exact container checked, Push Notifications, and Background Modes → Remote notifications. Add any missing capability with + Capability. Keep Config/ParentStrength.entitlements as Code Signing Entitlements for Debug and Release. With manual signing, regenerate development and distribution profiles after enabling services. Verify the exported distribution entitlements use production APNs and CloudKit.
3. Sign in to iCloud on two physical devices with the same test account, enable iCloud Drive and app access, and run signed Debug builds. Create a workout, change one image preference, skip a work interval and stop. Verify import on the other device, including offline changes after reconnecting, using the debugger for fields without UI. Check CloudKit Console → Development and device logs for schema or export errors. Exercise check-in writes with a development fixture before release. Check Mandarin speech, silent switch, music ducking and recovery, pause, skip and stop on hardware.
4. Before TestFlight, confirm all three record types and fields exist in Development, then use CloudKit Console → container → Schema → Deploy Schema Changes to deploy to Production. Review the diff first. Development data stays separate. Repeat the two-device test with TestFlight and fresh records.

## Open questions

- Should children and coaches see discomfort details by default, or only when separately authorized? Recommend explicit opt-in.
- How should duplicate profiles be reconciled before sharing? Should abandoned sessions support resume?
- Confirm unilateral side-change timing within 45 seconds, final cue copy and whether completion also needs a percentage.

## Verification

The initial sandboxed build could not write Xcode DerivedData or reach CoreSimulator. Reran with those permissions. Final commands from the project root follow.

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -configuration Debug -destination 'generic/platform=iOS Simulator' build > /private/tmp/ps-build.log 2>&1
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -configuration Debug -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build > /private/tmp/ps-device.log 2>&1
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test > /private/tmp/ps-test.log 2>&1
```

- Generic iOS Simulator Debug build **BUILD SUCCEEDED**, exit 0.
- Generic iOS Debug build with signing disabled **BUILD SUCCEEDED**, exit 0. This compiles the private database path.
- iPhone 17 simulator, iOS 26.2 **TEST SUCCEEDED**, exit 0. XCTest ran 12 tests with 0 failures, including the six original tests, disk migration, phase schedule, control cues, priority ordering, skip/stop behavior and persistence of the new fields and preferences.
- Both configuration files passed `plutil -lint Config/*`. The built simulator Info.plist contains remote-notification. App Intents metadata extraction was skipped. No signed device, live CloudKit exchange, listening test, manual UI walkthrough or iOS 17 runtime test was performed.

# Round 3 - Family sharing and dashboard data

Each parent uses a separate iPhone and Apple Account. Images approved, no injuries reported. No UI screens, dependencies, portal changes or commits this round.

## Integration for the next UI pass

- ParentStrengthApp injects FamilySharing.shared as an environment object. On the main actor call approve(_:includeDiscomfort:) only after explicit session approval. Reapprove to replace a summary after edits. Completed, stopped and legacy ended sessions qualify. Open and left sessions are excluded. Missing IDs are saved in SwiftData before export. The allowlist is session UUID, profile UUID, role, end time, reason, skip count, difficulty, completion and optional discomforts (off by default). No personal preferences or raw SwiftData records are shared.
- Call withdraw(profileID:sessionID:) before local deletion or to unpublish. Withdraw each published session before deleting a profile. Local edits and deletions alone do not alter the export. Operations return after durable enqueue and a flush attempt. Success does not guarantee delivery. Observe lastError and allow refresh(). A first approval needs a verified owner in this process. After identification, offline changes can queue. Without identification, handle the thrown error and request approval again when online.
- Outbox stores an atomic, file-protected JSON queue in Application Support. It coalesces by account/profile/session, checks the current account before writes and preserves newer changes during an upload. Failed writes retry after 5 seconds with exponential backoff up to one hour, respecting longer server hints. Retries run on subsequent flushes, including foreground entry and every 60 seconds while active on device. No background delivery guarantee. Permanent write errors also remain queued. Other accounts cannot flush these entries.
- CloudFamilyStore uses private zone ParentStrength-<profile UUID>, FamilySession record name <session UUID>, and summary (Bytes) containing JSON. Full replacement removes previously approved discomfort data when omitted. Call invitation(for:delegate:) and present the returned UICloudSharingController. Retain the delegate, provide a Chinese title and handle save errors. One zone-wide CKShare per profile, private read-only invitations. Every participant sees all approved history still in that zone, including on re-invitation. Stopping sharing revokes access but does not erase owner records.
- CKSharingSupported and the scene delegate cover cold and warm invitations. Acceptance triggers refresh. The recipient reads paginated sharedCloudDatabase zone changes from scratch into an observable memory cache keyed by owner and profile. Successful snapshots replace old rows, including deleted sessions and revoked zones. Read failures clear the cache. Account notifications reset identity and invalidate outstanding refreshes. Revocation is detected on refresh, without push. Automatic CloudKit polling is disabled in simulator.
- Pass cache, now and an explicit calendar to ParentStats.dashboard. Use the viewer's calendar for week boundaries. Counts use distinct ended sessions including stopped attempts. Future entries are ignored. A streak may start last week if this week is empty. Recent defaults to five newest. Each symptom except none needs two distinct occurrences in the newest four, even if some have no feedback. Inactivity includes exactly ten calendar days since the last session and empty accepted zones. Describe this as missing shared activity since approvals may be incomplete.

## Owner setup and two-account test plan

1. Complete round 2 App ID, iCloud container, Push Notifications, signing and profile setup. Confirm iCloud.com.coulsonz.ParentStrength in entitlements and CloudFamilyStore.identifier. Confirm CKSharingSupported in the built plist. Use signed Debug builds in the same Development environment on two iPhones with separate iCloud accounts A and B. Use a development harness or next-round UI for these hooks.
2. On A create two profiles and approve a session for only one. Inspect Development in CloudKit Console for the custom zone and FamilySession.summary Bytes alongside the private mirrored schema. Check payload with the debugger. Toggle images and verify no preference export. Invite B for that profile. Confirm no access before acceptance, accept cold, verify read-only access and absence of the other profile. Repeat with the app running for warm acceptance.
3. On A after identification, go offline, approve and edit the same session, relaunch, reconnect and refresh after retry delay. Verify one updated record on B. Opt in and then out of discomfort sharing. Check replacement, withdrawal, duplicate approvals and offline deletion. Exercise streak boundaries, two matching symptoms in four sessions and ten-day inactivity with dated fixtures.
4. Revoke B on A. Refresh B and verify removal. Test account change on a dedicated test phone and confirm cache reset and queue isolation. Reverse A and B to exercise the other parent as owner. Add a third account later to verify simultaneous subscriptions to both parents.
5. Review Development schema including FamilySession and the private models, deploy schema changes to Production before TestFlight, verify distribution entitlements and repeat with fresh production data. No custom query index is needed for zone changes.

## Open questions

- Confirm per-session approval, separate symptom consent, and whether to purge historical exports when sharing stops.
- Should stopped attempts count toward streaks? Should empty or newly shared histories have a grace period? Confirm viewer calendar versus parent calendar.
- Decide whether to show pending writes and permanent errors individually, add push refresh or persist offline recipient data with an expiry.

## Verification

From the project root, both Debug builds and the simulator test command exited 0. XCTest passed 18 tests with 0 failures, including six FamilyTests with a mock boundary. Both plists passed lint and the built simulator plist reported CKSharingSupported true. Xcode skipped App Intents metadata extraction. No signed hardware, live CloudKit exchange, portal deployment or iOS 17 runtime validation was available.

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -configuration Debug -destination 'generic/platform=iOS Simulator' build
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -configuration Debug -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test
plutil -lint Config/*
```

# Round 4 - Integrated validation | 2026-12-29

**Verdict.** Integrated elder UI and engine pass local validation. Use only
synthetic data for CloudKit testing. Real family data and distribution are
blocked pending privacy changes and signed tests. [Architecture and migration](ARCHITECTURE.md)
describe target behavior. This round did not migrate any user's data.

## Source and integration

The requested ~/cz-parent-strength-Muse path was absent. The only other local
ParentStrength.xcodeproj was ~/cz-parent-strength-claude. Its Round 3 report,
RootView, artwork and nine tests matched the brief. I copied that snapshot
into this workspace, leaving its source untouched. Neither directory had
Git metadata. This is a file merge with no verified upstream revision.

- Imported Views, Workout, Assets.xcassets, timer snapshots, line cues,
  discomfort/expired outcomes and ParentsUITests. Used the UI project's
  iPhone portrait and light appearance. Copied Chinese UI and test text
  uses Swift Unicode escapes for ASCII transport. Existing localized files
  and earlier report sections retain their original text.
- Kept the Round 3 sharing delegate, environment object, account reset,
  foreground polling, CKSharingSupported and remote notifications. Added
  RootView and Debug demo store selection. No third-party dependencies or commit.
- Found a privacy regression at the join. Filtering only left allowed expired
  sessions and disclosed discomfort via endReason with symptom sharing off.
  Exclude expired and map discomfort to stopped in the shared projection.
  Hardened invitation validation and record binding. A malformed later record
  now removes that ID from the page accumulator. No compile failures required
  repair. Added a device-only Debug FamilyLab for the script below. Release
  still has the placeholder, with no user-facing publishing workflow.

## Results

Xcode 26.2 (17C52), arm64 host, iOS 26.2 iPhone 17 simulator, minimum target
17.0. [Test output](validation/round4/results.txt) and
[raw samples](validation/round4/metrics.txt) are preserved.

| Check | Status | Evidence and scope |
| --- | --- | --- |
| Exact Muse source | UNVERIFIABLE | Missing directory. Validated the matching Claude Round 3 snapshot only. |
| Simulator Debug build and all XCTest | PASS | First integrated run 27/27. Final 31/31, zero failures, 0.650 s suite wall time. 10 FamilyTests, 1 Migration, 9 ParentsUI, 5 RoundTwo, 6 Workout. ParentsUI tests are controller, timeline and asset tests in the app host. |
| Generic iOS Debug and Release | PASS | Both BUILD SUCCEEDED with signing disabled. Debug compiles the device-only panel. Release plist has CKSharingSupported true, remote-notification and iPhone family. Both source plists lint clean. Xcode skipped App Intents metadata. |
| Visual spot checks | PASS | [Home](validation/round4/home.png) and [workout transition](validation/round4/workout.png) show Chinese text, paired exercise images on the workout screen and visible controls. Home captured during integration, workout after final build. No exhaustive interaction or accessibility audit. |
| CKShare and CKRecord local objects | PASS | Real in-process objects. Accept private zone share shape, reject wrong container, malformed zone and public permission. Check record type, profile and session binding, corrupt JSON, expired and discomfort projection. No server calls. |
| FamilyStore mock and local disk | PASS | ID backfill, reapproval replacement, withdrawal, retry after reopen, account isolation, in-flight withdrawal, revoked cache, stale refresh after reset, failed snapshot, aggregation and opt-in. No live pagination or entitlement coverage. |
| 18 min virtual time | PASS | 2,045 checkpoints with irregular 17-2333 ms inputs and clipped last steps. Zero Duration error against scheduled boundaries. Running with 1 ms left at 1,079,999 ms and finished at 1,080,000 ms. Separately controller completed 5,400 x 200 ms with scripted cues and check-in. |
| Launch and memory sampling | PASS | Five fresh process starts on a booted simulator, 353 / 356 / 402 / 358 / 412 ms, median 358 ms. Home RSS 176.5-178.4 MiB. Workout demo RSS 222.4-231.8 MiB over about 10 s. Observations only, no pass threshold. |
| Signed CloudKit and private mirroring | UNVERIFIABLE | No provisioned test pair. No live upload, invitation, shared read, removal, account replacement or production schema test. |
| Distribution readiness | FAIL | Full device mirror includes CheckIn. Release family entry is unfinished. No consent ledger, account-scoped private stores, export or verified purge. |
| Hardware timing and older runtime | UNVERIFIABLE | No real 18-minute wall-clock run, iOS 17 runtime, voice quality, interruptions, power, jetsam or leak verification. Simulator audio plugin diagnostics occurred. |

Timing starts before simctl launch and ends at the Debug RootView.onAppear
marker. This includes command overhead and excludes confirmation of first
rendered frame and interaction. The home runs used the regular simulator
store. The separate in-memory workout demo started at 280 s. Host ps RSS
was sampled every ~0.5 s, six times per home run and 20 times in the demo.
Shared pages count. These are sampled maxima, not peak device footprint.
Automatic CloudKit polling is off on simulator. The first measurement
attempts mislocated simctl stdout. The checked-in script resolves it under
the simulator's data/tmp. No failed samples were used.

## Reproduce

Run from this directory with an idle test simulator. Replace UDID with its
identifier. The measurement script installs and terminates this test app.

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
plutil -lint Config/*
xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps4-dd -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test
for configuration in Debug Release
do
  xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps4-ios -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO -configuration "$configuration" build
done
xcrun simctl list devices available
xcrun simctl bootstatus "$UDID" -b
python3 tools/measure_simulator.py "$UDID" /private/tmp/ps4-dd/Build/Products/Debug-iphonesimulator/ParentStrength.app
```

## Owner acceptance script - 30 minutes after provisioning

Prerequisites outside the clock: use two dedicated test iPhones A and B
with different iCloud accounts, iCloud enabled, working invitation delivery
and matching signed Debug builds in Development. Use a team authorized for
com.coulsonz.ParentStrength, iCloud.com.coulsonz.ParentStrength, CloudKit,
Push Notifications and remote notification background mode. Check the
signed entitlements and Development schema in CloudKit Console. Do not use
TestFlight for this script. Start with clean test accounts, no prior shares
or outbox, no demo arguments and no real workout data. Do not switch a
personal phone's iCloud account. Debug on hardware opens FamilyLab via the
top-right home button. The fixture is in memory with stable synthetic IDs.
Only A should publish. The displayed cache is incoming shares only.

| Minutes | Actions and expected evidence |
| --- | --- |
| 0-3 | Launch both. Open family on B and Refresh. Expect zero shared zones and no service error. Quit B. On A open family, Refresh, Publish twice. Inspect A's Development private zone ParentStrength-AAAA0001-0000-4000-8000-000000000001 if available. Expect one FamilySession BBBB0001-0000-4000-8000-000000000001 with summary Bytes. |
| 3-8 | A selects Manage invite. Confirm named people and view only. Invite B through the system sheet. Open the invitation on B with the app terminated, accept, open family and Refresh. Expect one AAAA0001 zone, one BBBB0001 row, skips 0 and knee no. Check permission must confirm private and read-only. Record any sheet or scene callback error. |
| 8-12 | A selects Replace with knee. B refreshes until one row shows skips 1 and knee yes. A selects Publish again. B should see the same ID, skips 0 and knee no. Inspect raw summary if available. No preference or other profile should appear. |
| 12-17 | After A's successful online refresh disable Wi-Fi and cellular on A. Replace with knee. B must retain the prior row. Quit A, reconnect, reopen after at least 6 s and Refresh. Retry after the displayed error or next polling interval. B must converge to one row, skips 1 and knee yes. |
| 17-21 | A selects Withdraw twice. B refreshes to one zone with zero rows and no error. A publishes again. Verify one row on B. A removes B via Manage invite. B refreshes until zero zones with no error. An empty cache accompanied by an error is inconclusive. |
| 21-26 | With B running, invite again and accept warm. Verify permission again, one retained row and no duplicates. Record whether account or invitation prompts interrupt the flow. On A go offline and Withdraw, reconnect, wait for retry and Refresh both. Expect zero rows while the zone is shared. |
| 26-30 | On A stop sharing using Manage invite. Verify B has zero zones after a successful refresh. Confirm A's synthetic summary is absent. Record device/OS, environment, action, expected/actual counts, delay and CKError code. Redact account names, links and tokens. Mark timeouts unresolved. |

Do not treat a returned action as server acknowledgment. Check B and the
server. Permission inspection reads CKShare metadata. A negative write test
requires a separate controlled recipient write probe. The script leaves
the empty owner zone if CloudKit retains it.

**Still outside this smoke test.** Verify actual server denial of participant
writes, expired/forwarded invitations, partial failures and multiple change
pages, account sign-out during upload on a dedicated device, quota exhaustion,
private SwiftData round trip on replacement hardware and cross-region behavior
where authorized. Test two different elders and concurrent siblings with
additional accounts. Test a separate coach audience only after implementation.
Validate export, erasure, consent and stale-device replay before rollout.
Review and deploy the approved schema separately, verify Production signing
and repeat with a distribution-capable flow. Debug FamilyLab is excluded
from Release. Development success alone cannot validate TestFlight.

## Architecture decisions and ranked risks

1. **P0 - Sensitive iCloud storage.** Raw private mirroring and optional
   symptom publication conflict with the proposed local boundary. Resolve
   [Apple 5.1.3](https://developer.apple.com/app-store/review/guidelines/)
   and the mainland cross-border assessment before real sync. Keep real
   training local after the store split. No reliance on consent alone.
2. **P0 - Access control.** One private read-only zone per elder exposes
   all retained rows to every invitee. Gate new recipients on history review.
   Use separate projections for narrower coach scope. Validate end to end
   and partition stores on account change before expansion.
3. **P1 - Data loss or resurrection.** Use one writer in the pilot. Replace
   unconditional allKeys writes with revision checks and durable tombstones.
   Preserve UUIDs, checkpoint migration and reconcile before cutover. The
   old migration test does not validate the proposed generic migration.
4. **P1 - Misleading progress.** Role-based lookups can conflate elders.
   Move to profile IDs and pinned plan versions. Reconcile local day counts
   with viewer session counts and label missing approvals explicitly.
5. **P2 - Performance and reach.** Replace foreground full scans with change
   tokens. Measure hardware under real TTS and interruptions. Revisit a
   backend when policy, audience isolation, reach or measured lag warrants it.

## Round 5 - 2026-12-29

This round supersedes the earlier mirror and symptom-sharing instructions.
The owner approved Yinglang (U+786C U+6717), liked the enamel direction,
chose a selectable elder character, limited children to adherence in phase 1
and left forms of address to the team. Claude owns visual polish. Verified
the approved display name in both built plists. Kept technical identifiers.

### Decisions and implementation

- FamilySession v2 has three activity values, date (start-local YYYY-MM-DD),
  status (completed or partial) and durationSeconds (whole running seconds).
  version, id and profileID bind the envelope. Exact key and version checks
  reject mixed or legacy CloudKit rows. Early stops are partial. Pauses,
  countdowns and skipped time add nothing. No measured duration means no
  approval. Shared stats count distinct days, without symptom or inactivity
  alerts. See [ARCHITECTURE.md](ARCHITECTURE.md) for the complete policy.
- Disabled automatic private mirroring and excluded Application Support from
  backup. Difficulty and discomfort stay local. Old queue approvals become
  withdrawals on open. Previously uploaded data still requires owner-side
  deletion or full authorized replacement, verified before inviting anyone.
  Keep CloudKit synthetic pending [Apple 5.1.3(ii)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research)
  review. The future backend must enforce the same field limit.
- Person.characterID defaults to "default". Owner-only CloudKit upload and
  download take the verified account and profile ID. The separate default
  private zone keeps it outside family shares. Person.addressForm defaults
  to empty. Followed the specific workout example in Claude's DESIGN-V3
  section 2. Omit the salutation when blank to avoid guessing kinship and
  let the person choose what they hear. Use the same prefix on completion.
  Added SwiftData defaults without inferring values from the old role.
  Character and address controls and automatic sync wiring await integration.

### Generic framework audit

Searched Swift, tests, project, plist, entitlements and tooling with rg for
father, mother, parent, dad, mom, Chinese kinship literals and escapes
(7238, 5988, 7236, 6bcd), Person.Role, roleKey, title and other. Grouped
repeated uses by behavior. Historical briefs, logs and docs are excluded.

| Location | Finding and action |
| --- | --- |
| project.pbxproj Debug and Release, Config/Info.plist | Removed both parent-specific display names. One ASCII XML reference pair supplies the approved name. |
| WorkoutModels.Person | Role still has two legacy cases. Added role-free construction. Preserve roleKey on disk, migrate live identity to profileID. |
| FamilyData, FamilySharing, CloudFamilyStore, FamilyLab, FamilyTests | Removed role requirement and export, ParentStats name, parent fixtures and symptom controls. Generic profiles can publish in tests. |
| TrainingLog.Role.title and other | Two kinship labels and binary opposite remain. Move labels to viewer preferences and use an explicit profile picker. |
| TrainingLog.days, init, trained, count, hasRecords | Role buckets merge same-role people and skip unknowns. Key by profile UUID after repairing missing IDs. |
| Person.find, WorkoutProgress, WorkoutController, RootView | Lowest UUID per role, routed screens and resume still assume role identity. Pin UUID in routes and snapshots, recover legacy sessions by ID, ask on ambiguity. Removed father fallback from check-in routing. |
| CoachScript, WorkoutController.announce and skip | Both cue paths now use the person's optional address. No kinship inferred from selection. |
| HomeView, CalendarView | Replaced repeated fixed lists, legends and empty checks with allCases and log state. Buttons, counts, marks and accessibility labels still need a profile collection. |
| Theme, SafetyViews, WorkoutView | Father square/blue and mother circle/pink flow through RoleMark, buttons, headers and backgrounds. Replace role styling with selectable profile markers and accessible labels with Claude. |
| CheckInViews | Removed father fallback and role greeting. Unknown roles get neutral styling without misattributed counts or reassignment. Known roles still offer only the opposite profile. Replace with confirmed UUID selection. |
| Demo | Debug default father, mother example and paired seed histories remain for reproduction. Add ID-based fixtures with three profiles and duplicate labels at route migration. |
| MigrationTests, WorkoutTests, RoundTwoTests, ParentsUITests | Keep frozen roles and legacy persistence assertions. Replace paired controller and count fixtures as UUID routes land. Updated speech assertions and added configurable address coverage. |
| ParentStrengthApp, imports, project/scheme, entitlements, CloudFamilyStore prefix, test IDs, demo defaults, measure_simulator.py | Technical identifiers and test suite names carry ParentStrength or Parents. Preserve deployed bundle, container and zone names to keep data reachable. Rename internal suites separately if useful. |

### Validation and open gates

- Xcode Debug, iPhone 17 simulator iOS 26.2, parallel testing disabled.
  Initial 34/34 passed. A later launch returned SBMainWorkspace Busy before
  tests ran. Unchanged retry passed 35/35, zero failures. Covered exact v2
  fields, stop privacy, legacy queue rewrite, version rejection, midnight,
  day counting, active duration across restore and skip, voice, preference
  persistence and Round 1 disk migration. Unsigned generic iOS Debug build
  succeeded including FamilyLab. No new dependencies or commits.
- For the prior two-phone synthetic script replace all knee/skip checks
  with Publish (completed, 1080 s), Replace with partial (partial, 360 s),
  Publish again, offline retry and Withdraw. Inspect the same record UUID
  and exact six keys. Verify no SwiftData uploads and separately test the
  character on two owner devices with the same UUID and no recipient access.
- Unverified on signed hardware: live private sync, account changes, share
  permissions, offline convergence, revocation, old mirror recovery, remote
  purge, backup exclusion and prior mirrored-store upgrades. No production
  deployment, review clearance, elder voice evaluation or visual validation.
  Real release also needs consent, erasure and generic profile routing.

## Round 6 - independent audit (written before consulting Claude)

Keep all six in the catalog. Treat 45 s as a ceiling, never a quota. At
4 s/rep only 11 full reps fit, or 5 per 20 s side. Rest early, breathe,
stop for pain or dizziness. The 15 s between stations assumes nearby
stable supports and staged weights. Pause for more time, especially in
round two. These are design judgments, not clinical clearance.

1. Chair stand - keep. Stable nonsliding chair, feet flat, controlled
   descent. Start with fewer (even 5), 8-12 optional. Finish upright and
   steady before walking to the wall. Warmup already rehearses this.
2. Incline push - keep wall first. Fixed surface, comfortable shoulder
   range. 8-12 plausible at a comfortable pace. Step in before turning
   and taking a weight. A movable table is a poor progression.
3. Supported row - revise dose. Stable counter, no trunk rotation.
   8-12 each in 20 s forces 1.7-2.5 s/rep. Prefer about 4-5 controlled
   pulls each. Right 0-20, set down and rebrace 20-25, left 25-45.
   Pause if changing support or picking up a second weight takes longer.
4. Hinge - retain conditionally. Rehearse unloaded, short range, hips
   back, neutral spine. Fewer than 8-12 if control fades. Avoid a rushed
   floor pickup or drop before moving to supported raises.
5. Heel raise - keep bilateral with fixed support, slow lowering.
   10-15 leaves only 3 s/rep at the top end. Fewer clean reps are fine.
   Regain full foot contact before reaching for weight.
6. Suitcase stand - keep conditionally. Light, near support, upright,
   no breath holding. Cap at 20 s each with the same 5 s set-down gap.
   30 each cannot fit. Put weight down before rest or cooldown walking.

General reference for support and pacing (not the timer prescription)
https://www.nhs.uk/live-well/exercise/strength-exercises/

### Round 6 - library and programming

- Engine/ExerciseLibrary.swift contains value records. Exercise has a
  permanent id, revision, full name and target, pattern, required gear,
  check-in exclusions, easier/harder descriptions and an embedded guide.
  The guide owns the short Chinese name, display and speech cues, side
  flag and media stem (_start and _effort). No positional guide lookup.
  The media files themselves are not archived. Use a new stem on change.
- The original six are frozen for legacy resume. Current revisions cap
  suitcase time and reduce row reps as above. Both get spoken doses.
  Screen shows the set-down during the switch. The heel setup works
  after either dumbbell exercise. Draft numbers 7-24 follow Claude's
  tools/v6/new_poses.py, with stable IDs, names and nine pattern groups.
  Drafts are a separate type and cannot enter the timer.
- To add an exercise, promote a draft to a complete reviewed Exercise,
  append to current, include its ID in a slot's ordered candidates and
  bump the affected plan revision. Bump the exercise revision for edits.
  Keep IDs stable for equivalent movements and assign new ones for
  distinct progressions. Validate both rounds, setup on either side of
  the substitution, voice duration and artwork on a phone.
- WorkoutPlan A v2 and B v1 alternate after completed timers per Person.
  B exchanges hinge and row. Both use the same six until review. Fixed
  player contract in seconds is 60 + 165 + 2*(6*45 + 5*15) + 45 + 120
  = 1080. New timing formats need matching coach and player changes.
  Slots admit only explicitly listed IDs of the right pattern with all
  required equipment, no flagged region and no repeats. First match wins.
  No match fails closed. Dizziness, other or a discomfort stop requires
  review. Current pain stops the workout, never triggers a live swap.
  Prior symptoms inform the next composition. With one active exercise
  per pattern, an excluded slot leads to rest or explicit confirmation of
  recovery after advice. No automatic clinical inference from a body area.
- Progression is derived from that person's latest saved exposure per ID.
  Two consecutive easy, full, completed, symptom-free exposures with no
  skip of that exercise advance one level, capped at 2. Too hard steps
  down one. Relevant symptoms reset to 0. Other outcomes break the streak.
  Bodyweight stays bodyweight. Loaded suggestions are light, maintain,
  review increase. These are local planning metadata, no kg prescription
  or automatic load change. Difficulty is currently session-wide.
- SessionProgram format 1 captures plan, ordered timed intervals including
  full resolved exercise revisions, initial states and load suggestions.
  WorkoutProgress includes that value and profile UUID before round one.
  At first work the session stores a private JSON Data copy once. Resume
  checks identity and saved plan and reuses the captured intervals.
  Optional fields allow lightweight migration. Old history stays unknown
  (nil), never inferred from today's plan. Old progress uses frozen A v1.
  Preserve the format 1 decoder on future schema changes. Generic warmup,
  cooldown and coach scripts remain app code. SwiftData stays local,
  family payload and outbox are unchanged.

### Comparison after independent verdicts

Read ../cz-parent-strength-claude/EXERCISE-LIBRARY.md after recording
the six verdicts above. Agreement on retention, supported stance,
unloaded hinge rehearsal, limiting row speed, 20/5/20, avoiding automatic
weight increases and keeping symptoms private. Adopted Claude's fixed
row image on hand change. Mirroring is now separate from the side cue.
The hinge depth and heel illustration concerns need artwork review.

Differences and limits:
- I kept 4-5 rows per side vs Claude's 5-6. Five fits at 4 s each with
  no slack. A novice may need part of that interval to get steady.
- Claude's table-then-chair B is encoded as pendingB v2 (7,10,18,13,12,21).
  It cannot compose from current. Live B v1 varies order only. No eight-week
  schedule, automatic deload, alternating-knee or hold/rest player yet.
- Keep same-pattern alternatives explicit. A curl does not replace a row's
  shoulder movement. Do not infer a safe push from shoulder symptoms.
  Claude's B advice to switch press to wall push conflicts with the later
  shoulder exclusion list. No pain-score thresholds or two-week automatic
  retries here. The check-in lacks severity, wrist, ankle and exercise
  attribution. A successful substitution is tested with synthetic data.
  Before enabling real alternatives, review warmup and cooldown, obtain
  exercise-specific feedback and confirm substitutions with the user.
- The original six are retained by owner request. Neither catalog status
  nor the authors' opinions establish clinical approval. Verify form,
  doses, exclusions and transitions with a qualified professional and
  real participants. Test speech duration, hand changes, support and
  equipment placement in the actual room.

### Round 6 validation

New skips store stable exercise IDs with a legacy name fallback.
Xcode Debug, iPhone 17 simulator iOS 26.2, parallel testing disabled.
One intermediate launch failed with SBMainWorkspace Busy before XCTest.
Subsequent runs passed including the disk upgrade, legacy resume, frozen
custom plan, per-person progression, skip, timing, ordered substitutions,
equipment, exclusions, A/B and existing family privacy tests.
Final run passed 40/40 with zero failures. No new dependencies or commits.
No signed device or live sharing test in this round.

    DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps6-dd -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test

## Round 7 - Visual redesign support (2026-12-29)

### Independent read for Claude

Keep the ritual of sitting down after exercise. Retire the trophy-sized
counter on the cup. In the sibling mockups/03_checkin_done.png the three
evenly spaced steam strokes, thick blue rim, isolated dots and two flat
stripes of table read as a schoolbook pictogram. The 6 has more presence
than the person's achievement. In icon_mug.png the large glyph crowds the
handle at small sizes. The enamel itself has warmth and familiarity.
This critique concerns the mockups. This checkout uses an SF Symbol on
CompletionView and keeps the count in live text.

Try one crop before commissioning a set. Show a hand resting beside a
folded towel in side light, with just the edge of the cup in frame.
Give the towel a woven selvedge, the sleeve a compressed fold at the
wrist and the cup a narrow reflected edge. Let the contact shadow start
darkest under the object and soften away. One light source, one dominant
shape, one accent. Leave quiet paper behind the headline and monthly
count. At icon size test the rim and handle silhouette alone at 40 pt.
If the shape needs the glyph to read, choose a stronger silhouette.

In mockups/11_characters.png clothing and hair carry much of the identity.
The repeated hinge silhouettes make eight people feel interchangeable.
For four adults, vary shoulder width, profile, stance and garment drape.
Keep the same person recognizable in silhouette across views. At 110 pt,
spend the detail budget on hand contact, shoe placement and a clear gap
between overlapping limbs. Keep facial detail and fabric grain for home.
Reject a pair if support moves, fingers merge into equipment, the floor
shifts, or highlights switch sides between poses.

### Reference notes

Web review of published examples and descriptions, no app installs.
- [Lumy and Denim](https://developer.apple.com/design/awards/2025/)
  show two useful levels of finish. Borrow Lumy's limited palette for
  time-of-day light on paper. Take Denim's coordinated touch and motion
  as a cue to tune one interaction. Skip depth effects during exercise.
- [CapWords](https://developer.apple.com/design/awards/2025/) turns a
  photographed object into a sticker. The useful part here is timing.
  Let a mark appear once when the record lands. A sticker reward would
  repeat the problem with the mug.
- [Gentler Streak and Bears Gratitude](https://developer.apple.com/design/awards/2024/)
  offer different ways to encourage return visits. Use the former's
  low-pressure treatment of activity and the latter's recurring illustrated
  companion sparingly. Give returning adults a familiar room or gesture.
  A shortened session deserves equally calm acknowledgement.
- [Headspace illustration example, p. 27](https://get.headspace.com/hubfs/workforceattitudes-MAY42023.pdf#page=27)
  pairs large flat shapes with tiny figures. Keep the clear scale hierarchy.
  Avoid smiling objects and fine stick limbs for this audience.

### Motion handoff (SwiftUI, iOS 17)

Estimates are incremental engineering hours including local checks,
excluding illustration and device studies. Only the first row was built.

| Event | Implementation and timing | Cost |
| --- | --- | --- |
| Completed workout | CompletionMark in CheckInViews.swift. A 96 pt ink disc with an 8 pt round white Path. Two curves, trim 0 to 1, 100 ms lead into 320 ms ease-out. Local state survives role correction. Immediate final mark for early ends or Reduce Motion. | <1 h |
| Press and release | Keep BigButton's instant darkening and existing light press impact. Ease just the overlay back over 90 ms on release, including drag-out. No scaling or extra haptic on save. | 0.5 h |
| Check-in choice | Reserve a 24 pt check slot on both states. Fade the check in over 120 ms with opacity. Update border and accessibility value immediately. Check wrapping at largest text. | 1-2 h |
| Calendar month | Keep arrows and header fixed. Key only the day grid by month and crossfade 150 ms. Disable hit testing on outgoing cells. No cascading day animation or count-up. | 1-2 h |
| Show exercise pictures | Replace the current 200 ms whole-stack animation with a 140 ms opacity transition on the pair. Snap layout and timer to final values, keep pause anchored. Never interpolate poses. | 2-3 h |
| Phase change | Keep digits and instructions instant. Trigger the existing heavy impact from a stable phase boundary instead of scene.name after checking repeated names, hand changes, resume and skip. Never buzz per second. | 2-4 h |
| Home portrait, optional | Export aligned torso and base. One 1 pt rise and return over 3.6 s via keyframeAnimator on first appearance. Anchor feet and hands. Drop if seams show. | 4-6 h |

Keep RootView's 200 ms opacity transition and separate 500 ms tap guard.
No motion may delay data, speech, stop controls or focus. With Reduce
Motion show final states immediately. Skip optional portrait motion in
Low Power Mode and while inactive. Haptics supplement visible feedback.
Keep text live, hide decorative layers from VoiceOver and test without
sound or haptics. No animation loop, new timer or dependency required.

### Art production and budget

1. Approve a single portrait, one row pair and a completion crop at
   actual sizes before multiplying. Keep editable SVG masters outside
   the target under Art/v2/<subject>/<pose>.svg. Use common viewBox,
   baseline, equipment anchors, sRGB swatches and named layers. Draw
   shadows and clothing in the master. Use SwiftUI for variable data,
   simple paths and state. Avoid rebuilding people from SwiftUI shapes.
2. In the authoring tool expand unsupported strokes and flatten filters.
   Export a transparent single-page PDF per illustration at intended
   point size. Import as Universal Single Scale, Original Image, Preserve
   Vector Data in Assets.xcassets. Inspect the compiled result at 2x and
   3x. For costly grain or complex shading use a precomposed PNG at
   actual display scales. Never run an SVG parser or noise filter in app.
3. Record revision, artist, usage rights, tool/export settings, source
   and output hashes, asset key, appearance and review status in
   Art/v2/manifest.csv. Version masters, manifest and exports together.
   Preserve existing exercise keys and _start/_effort suffixes. Keep
   old revisions outside the bundle. Check both files load, compare
   contact sheets at 110/150/160 pt and inspect mirrored row direction.
4. RootView forces light today. Keep transparent art and semantic color
   swatches. Later replace hard-coded surfaces and ink with named colors,
   proof contrast on both backgrounds, supply Any/Dark luminosity slots
   under one key only where relighting is needed, then remove the lock.
   Never invert skin or duplicate all assets by default.

Proposed release ceiling for illustration inputs is 4 MiB total across
appearances and scales. Target <=64 KiB per pose, <=128 KiB per portrait
and <=256 KiB per scene. Reserve 1 MiB for four portraits and two scenes.
Compare Release Assets.car and thinned build size against baseline, flag
>4 MiB installed growth. These are planning limits, not measured savings.

| Scope | Pose exports | At 64 KiB each | Review at 15 min each |
| --- | ---: | ---: | ---: |
| Shared six moves x two poses | 12 | 0.75 MiB | 3 h |
| Four complete character sets | 48 | 3 MiB | 12 h |
| Four sets with separate dark art | 96 | 6 MiB | 24 h |

Start with four portraits and one shared demonstration set. Each new
move adds two exports shared or eight personalized. Distinct left/right
drawings double affected pairs again. Review estimates exclude drawing.
Keep the current no-image fallback and never bundle unused variants.

### Older phone checks

Current 12 PNG inputs total 675,281 bytes. The sampled chair start is
1200 px square. Two such RGBA8 surfaces at full decode cost about 11 MiB
before caching. At 160 pt x 3, two 480 px squares cost about 1.76 MiB.
Test downsampled exports against originals before replacing them. Avoid
preloading all variants, animated blur, full-screen masks and repeated
rasterization. Keep view updates local to the changing stroke or timer.

On a physical SE 2 or XS, profile Release with [Instruments](https://developer.apple.com/documentation/swiftui/performance-analysis).
Compare cold and warm first poses, ten image toggles, pause/resume and
completion with speech running. Look for repeated frames over 16.7 ms
at 60 Hz, growing allocations after warmup, delayed speech or missed
taps. Repeat with large text, Reduce Motion, VoiceOver and Low Power
Mode. Remove optional layers first if hitches recur.

### Round 7 validation

Debug, iPhone 17 simulator, iOS 26.2. The sandbox could not connect to
CoreSimulator. With simulator access the existing 40 tests passed with
zero failures. They do not assert visual timing or haptic quality.
No physical-device measurements, new dependencies, art imports or commits.
ASCII checked for the Round 7 addition and CheckInViews.swift.

    DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps7a-dd -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test

The original simulator reported SBMainWorkspace Busy on demo launch.
On a fresh iPhone 17 simulator, -demo completed showed the finished
white stroke, heading, separate monthly count and both footer actions
without overlap. Static screenshot only. Still check the draw in motion,
Reduce Motion, early exit and reassignment on device.

## Round 8 - Character review and implementation readiness (2026-12-29)

Owner kept enamel and the mug. Mountain and light belong in the content.
Claude owns v3 characters and the full UI/UX effect set. This pass covers
independent critique and implementation planning only.

- [Character critique](CHARACTER-CRITIQUE.md) reviews the v2 sheet and Home
  beside research on realism, gesture, expressive shapes and age diversity.
  Test a seated greeting and simpler face on two characters first. Preserve
  movement-specific views and contact points in the instructional art.
- [Implementation readiness](IMPLEMENTATION-READINESS.md) maps Claude's
  Round 8 brief to 14 existing SwiftUI states and seven missing screens.
  The missing screens are character pick, settings, consent, family overview,
  elder detail, QR invite and child setup. Estimate 25-45 engineer-days
  through fixture-backed UI and another 12-23 for live integration assuming
  an approved service. Review and art production are outside those ranges.
- Eight companions require 96 exercise drawings plus eight portraits and
  eight Home poses. Row needs a side-neutral solution or extra exports.
  The mountain layers and mug icon are separate deliverables.
- Resolve child-initiated requests versus elder-owned invitations and
  date-only visibility versus the v2 status and duration payload before
  live sharing. Keep training independent of family enrollment.

Checked screen counts, effort arithmetic, asset stems, matrix totals and
ASCII for the new text. Claude's mockups/final directory was unavailable
at review time. Compare rendered frames when delivered. No app changes,
build, simulator run, participant testing or commits in this pass.

## Round 9 - Independent evidence audit (2026-12-29)

Read the supplied Tufts/CDC manual, PROJECT.md and the Round 6 library.
The latter was missing here, so I used the read-only sibling copy at
`../cz-parent-strength-claude/EXERCISE-LIBRARY.md`. Compared the written
plans with the live Swift catalog, timer, coaching, restore and log paths.

- [Audit](AUDIT-GPT.md) covers 24 decisions with source lines. Keep 2,
  change 8, replace 3 and flag 11. The manual explicitly cautions against
  walking with dumbbells. Its heel raise tempo conflicts with 10-15 in 45 s.
- Keep two spaced visits. Treat the 18-minute pilot as practice, separate
  from a full rep-led program. Live B changes order only. Draft B changes
  every movement. The book adds stages and logs through week 12.
- [Disabled review diff](library-v2.diff.json) maps all 24 Swift IDs and
  proposes four additions. No approvals, scheduling or runtime wiring.

Validated JSON parsing, source hashes, ID order and uniqueness, reference
targets, line bounds, split windows and both 1,080-second budgets. No app
code or test changes, so XCTest was not run. No commits. Professional
review and learner timing checks remain open before activation.

## Round 10 - Growing Stronger practice program (2026-12-29)

Applied the 13:24 owner decision in PROJECT.md and the timing audit in
AUDIT-GPT.md. This is an adapted two-round circuit. The local rhythm,
screening threshold and exercises outside the manual do not imply CDC
endorsement or clinical clearance.

- Library v2 uses typed Dose values and plan revision 3. For weeks 1–2
  use five reps (low end of 5–6). Use eight from week 3. One count is
  budgeted as one second. Chair stand 2+4+1, wall push 4+1+4, row 2+4,
  empty-hand hinge 4+2, heel raise 4+2+4. Row windows are 30+5+30 and
  48+8+48 seconds. Removed #15 walking. Kept #6 standing still for up
  to 20 seconds per side with a five-second switch. Put weights down
  before moving. No automatic load increases.
- Preparation, warmup, round rest and cooldown stay 60+165+45+120 s.
  Each round adds 270+5×15 or 405+5×18 s, totaling 1,080 or 1,380 s.
  The warmup and cooldown remain shorter than the book routine.
- Local staging uses elapsed calendar days and distinct completed v2
  practice days per person. Require 14 days and four qualifying days
  before 23 minutes, 21 and six before moving away from the wall.
  Full check-in, no discomfort, no skipped exercises or early rests,
  difficulty below too hard. A/A then alternate order only. Both hinges
  remain unloaded. Omit the existing loaded hinge art for both.
- Dose moments drive the display and Mandarin cues. Early rest preserves
  the remaining window and next side. Counts are prompts, never actuals.
  Format 2 saves timer position and optional rest boundary. Restore
  paused. Legacy format 1 and nil-program restores retain original
  timing with the old row quota suppressed in display and speech.
- Screening lives on Person in local SwiftData. Ask again for people
  under 69. At 69+ require self-reported doctor approval to start or
  resume. No birth date collected. Family record fields unchanged.

Verification passed. XCTest ran 43 tests with zero failures, including
both schedules, row pacing, side-specific rest and restore, migration,
screening, invalid snapshots and legacy playback. Release device build
succeeded. `codesign -dv` confirmed the app is unsigned at
`/private/tmp/ps10-ios/Build/Products/Release-iphoneos/ParentStrength.app`.

    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
    xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps10-sim -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test
    xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps10-ios -destination 'generic/platform=iOS' -configuration Release CODE_SIGNING_ALLOWED=NO build

No on-device listening, learner timing, live sharing or medical review
performed. Check speech intelligibility, switch time and small-screen
layout before rollout. No commits.

## Round 11 · 2026-12-29 · Mac mini, repository and signing

Neither source directory was a Git checkout. Cloned CoulsonZhang/parent_strength
(main at 1fdc9fb) into cz-parent-strength-gpt/parent_strength. Kept engineering
at root and Claude's separate project under design/ to preserve conflicting
implementations. Imported briefs through round 10, assets, validation,
audits and the unchanged shared book extract. Excluded agent logs and build
state. Used the identity already resolved by Git from ~/.gitconfig. No
identity overrides or global configuration changes.

Xcode 26.2 (17C52), Apple Swift 6.2.3, Apple Git 2.50.1 (155), gh 2.105.0.
System selection is /Library/Developer/CommandLineTools. Use the export
below for Xcode. No fastlane installed or needed for these builds. No Pods.

From the clone, 43 app tests passed. Repeat the test command from design/
with /private/tmp/ps11-design for its 21 tests, also passing. Unsigned
Release for iOS succeeded.

    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
    xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps11-sim -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test
    xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps11-ios -destination 'generic/platform=iOS' -configuration Release CODE_SIGNING_ALLOWED=NO build
    plutil -lint Config/* design/Config/*
    python3 tools/check_signing.py

Plists and project checks passed. Existing entitlements are wired in both
app configurations. Zero valid signing identities from security find-identity
-v -p codesigning. See OWNER-CHECKLIST.md. Signed exports, live sharing,
push delivery and TestFlight remain unverified. The root app still enforces
the round 10 age gate, pending alignment with the latest reminder-only decision.

Initial push blocked by GitHub CLI HTTP 401 and unavailable HTTPS Keychain
credentials. SSH also denied access. After login, push main normally and
compare git rev-parse HEAD with git ls-remote origin refs/heads/main.

## Round 12 · 2026-12-29 · GitHub push and age reminder

Pushed the three prepared commits to CoulsonZhang/parent_strength on main
by fast-forward from 1fdc9fb through 5ff44e1, 5d18a29 and f03aa2a.
GitHub HEAD and main matched f03aa2a. The recursive GitHub tree matched
all 400 local paths, modes, object types and hashes.

Pushed 9d17da6 by fast-forward and verified GitHub HEAD. The app still
asks the age question locally. At 69+ the reminder offers Continue, rest
or age correction. Starting and resuming require no doctor confirmation.
Existing answers remain readable and continuing records no approval.
Symptom review is unchanged.

All 44 app tests passed on the iPhone 17 simulator (iOS 26.2), including
start and resume with the reminder, profile isolation and prior approval.

    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
    xcodebuild -project ParentStrength.xcodeproj -scheme ParentStrength -derivedDataPath /private/tmp/ps12-sim -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2' -parallel-testing-enabled NO test

## Round 13 · 2026-12-29 · Environment hardening

Fetched GitHub main at 0c0a94b. Synced Claude's separate prototype under
design/ in 3e184e9, including the missing family and character work, automatic
signing configuration and age reminder changes. Kept the shared text
reference linked to the root copy. Excluded local logs, Xcode user state
and working briefs from the source comparison.

Added executable build, test and signing commands and documented the
macOS runner setup in [README](README.md#developer-setup). Xcode 26.2
worked through DEVELOPER_DIR without changing system xcode-select.

    ./tools/sign-check.sh
    APP=design ./tools/sign-check.sh
    ./tools/build.sh
    DESTINATION='generic/platform=iOS' ./tools/build.sh
    DESTINATION="platform=iOS Simulator,id=$UDID" ./tools/test.sh
    APP=design DESTINATION="platform=iOS Simulator,id=$UDID" ./tools/test.sh

Both offline project checks passed. The engineering Release builds for
simulator and generic iOS succeeded with signing disabled. No signed
export, provisioning or live CloudKit delivery was verified by these checks.

Booted a dedicated iPhone 17 on iOS 26.2, installed the unsigned simulator
build and launched com.coulsonz.ParentStrength. The [home screenshot](validation/round13/home.png)
shows both parent choices, family access and the calendar. All 44 engineering
and 56 prototype tests passed, including the prototype's age reminder
regression. Restored the engineering build after testing, verified launch
again and shut down the simulator.

GitHub main and HEAD matched 202e202 after the first fast-forward push.
Claude's [Round 13 report](design/PROCESS.md) and accompanying notes arrived
afterward. The final source comparison found documentation changes only.
Claude reports that the prototype's signed device build still needs a
registered device and command-line access to the signing private key.

## Round 14 · 2026-12-29 · TestFlight pipeline

Added an unsigned Release archive command and a [release guide](docs/TestFlight.md)
with owner prerequisites, signed Xcode and gym commands, App Store Connect
export options, production IPA checks and Pilot or Xcode upload. Marketing
versions start at 1.0.0 and upload builds use an increasing integer. Added
a [Chinese What to Test template](fastlane/notes-template.txt).

Copied the opaque 1024 px [enamel mug](design/mockups/icon_mug.png) into
the engineering AppIcon set. The launch screen uses the same #FAF8F4
background as the home view.

    ./tools/sign-check.sh
    plutil -lint Config/Info.plist Config/ExportOptions.plist
    ./tools/archive.sh unsigned
    fastlane lanes

Xcode 26.2 archived arm64 successfully with CoreSimulator access for actool.
Verified com.coulsonz.ParentStrength 1.0.0 (1), empty signing identity,
UILaunchScreen and both compiled assets in build/ParentStrength-unsigned.xcarchive.
Fastlane 2.243.0 listed both lanes. Package rejected build 0 and upload
stopped on missing notes. Signed export, production verification and upload
remain untested pending owner setup. No build was sent to Apple.

## Round 16 · 2026-12-29 · One phone per person and family circles

Reviewed Claude’s Round 16 flow brief and the mutual sharing addendum.
The engineering app asks once whether this phone is for training and
viewing or for viewing only. A participant chooses a character and optional
form of address and binds the installation to one local Person UUID.
Training works offline before a family invitation. The home, calendar,
age answer, recovery and completion all use the bound elder. There is no
session picker or reassignment action.

DeviceIdentity lives in the local SwiftData store. A single legacy Person
keeps its profile UUID, preferences, age answer, sessions and check-ins.
A missing UUID is assigned once. The previous key lets older unfinished
workouts resume when no profile UUID was recorded. A conflicting UUID
blocks recovery. Multiple old profiles remain separate and untouched.
Setup creates a fresh binding without guessing ownership. The old histories
are retained but unavailable in the new UI. Missing or duplicate bindings
after setup fail closed when the referenced profile cannot be resolved.

FamilyCircle combines the participant’s own feed with accepted read-only
feeds keyed by CloudKit owner and profile UUID. Viewer-only phones have
no local training profile. Participants can invite one another independently.
Accepting an invitation never grants reciprocal access. PairingToken wraps
the private zone share URL for the invited account to scan with Camera.
CloudKit controls acceptance and revocation. The QR contains no training
data. The device binding is local and the invitation binds family access.

Each approval covers one session and all current and future recipients
of its zone until withdrawn. The v2 projection exposes date, completion
and active seconds with schema and record IDs. No discomfort, difficulty,
age or free text goes into the shared record. A refresh replaces membership
and removes inaccessible feeds. Pending withdrawals require connectivity.

The [Phase 1 release position](ARCHITECTURE.md#storage-and-cloudkit-boundary)
keeps publication and invitations limited to the physical-device Debug
`-demo family` path with synthetic data and test accounts. Release shows
a preview. Live QR acceptance, revocation and cross-account delivery still
need two provisioned devices. No real records were shared.

    ./tools/test.sh
    DESTINATION='generic/platform=iOS' ./tools/build.sh

Tests guard speech, fallback tones and reminder sounds. Debug walkthroughs
use `-mute YES -demo` with setup, home, family or viewer. No audio playback
or system volume changes were used for verification.

The final standalone run passed 50 tests on iPhone 17, iOS 26.2.
An earlier rerun was interrupted by a simultaneous simulator launch.
The generic iOS Release build passed unsigned. Checked silent simulator
screens for [setup](validation/round16/setup.png), [elder home](validation/round16/home.png),
[participant](validation/round16/family.png) and [viewer](validation/round16/viewer.png).
The two sample feeds are synthetic. The simulator was shut down afterward.

Pending Claude’s Round 16 implementation review before commit and push.

## Round 17 · 2026-12-29 · Per-person family sharing

Integrated the pending engineering Round 16 work and Claude's Round 16
prototype under design/ in 66f6cf0. Preserved separate Xcode targets,
identity migration and the family circle walkthroughs. The original
screenshots predate this round's consent changes.

This supersedes Round 16's profile-wide approval. The prototype starts
every viewer switch off and allows joining without sharing. In the
engineering device demo an owner selects a single iCloud account, invites
it to an empty private zone and approves individual sessions. Withdraw one
session or revoke that viewer's zone. A retry cannot recreate the zone.
Old unaddressed approvals become deletions. See [mutual viewing](SHARING-DESIGN.md)
for the grant model, migration checklist and relay option.

Muted simulator tests passed in both projects. Engineering ran 51 tests
and design ran 74, with zero failures. Coverage includes separate recipients
for one session, queue persistence, scoped cancellation, account mismatch
and legacy approvals. Both unsigned device Debug builds compiled, including
the device-only lab. No audio playback or system volume changes.

    ./tools/test.sh
    APP=design ./tools/test.sh
    CONFIGURATION=Debug DESTINATION='generic/platform=iOS' ./tools/build.sh
    APP=design CONFIGURATION=Debug DESTINATION='generic/platform=iOS' ./tools/build.sh

Release uploads and invitations remain disabled. No live iCloud accounts,
signing or cross-device delivery were tested. Existing server shares still
require owner cleanup. Prototype member IDs need verified account binding
before the local consent choices can drive real publication.

## Round 18 · 2026-12-29 · SwiftUI feasibility

[Feasibility review](FEASIBILITY.md) maps all 21 final screens, eight
pacing variants, later identity and family states, and Claude's three
culture frames to the engineering target. Reviewed the sibling
cz-parent-strength-claude culture overview, story and v18 generator
read-only. Claude's new files remain in that workspace.

SwiftUI, custom paths and layered assets cover the proposed visuals.
Estimated 26–50 engineer-days across 30 rows plus 8–14 shared, totaling
34–64 with fixture-backed family screens. Art production and live sharing
are separate. Resolve sessions versus distinct days before connecting
the three views. Existing Home JPEGs need transparent window exports.

Checked frame coverage, local links, asset counts and estimate arithmetic.
Documentation only. No app changes, builds, XCTest, audio playback,
volume changes or device measurements.

## Round 19 · 2026-12-29 · Elder smartphone usability

[Claude first pass](ELDER-AUDIT.md) → [GPT response to all seven questions](ELDER-AUDIT-GPT.md).
The first pass is copied verbatim from the sibling cz-parent-strength-claude
workspace. Its local paths refer to that workspace. [Selected evidence](validation/round19)
includes the prototype SE log, four screenshots and the culture overview.

Walked the engineering Release route at ec3b647 and compared it with the
prototype, final mockups, pacing and culture boards. A 70-year-old new
user taking defaults needs seven taps to reach preparation in engineering
and nine in Claude’s prototype run. On another day those routes take four
and three taps respectively. Engineering schedules 60 seconds of preparation
and 165 of warmup before the first work interval without skips.

Checked the routing, binding, interruption, check-in persistence and
progression branches, static color ratios, target dimensions and local
links. GPT used code and existing evidence. No new build, hardware test,
participant study, playback, volume change or app edit.

[Claude final verdict](ELDER-AUDIT-FINAL.md) was returned by Claude CLI
with tools disabled after reading both reviews. Hold release. Five ranked
cuts, twelve P0 checks, P1 and P2 fixes, retained features and a supervised
first-use gate are listed there. Claude withdrew automatic completion and
the immediate return from the emergency screen. Five taps on first use
and three thereafter are design targets only.

## Round 20

2026-12-29 · **TestFlight remains on hold until the owner gives the go-ahead.**
The MVP is [design/ParentStrength.xcodeproj](design/ParentStrength.xcodeproj).
The repository's root project remains available via APP=engineering for comparison.
Both projects use the same bundle ID. Build, test and offline signing checks now
default to design. The archive script, Fastlane package lane and IPA check target
the MVP. No signing credentials, provisioning changes, export or upload were used.

### Integrated iPhone 17 screenshots

| 节气色首页 | 设置改身份 | 第四个动作 | 暂停 |
|---|---|---|---|
| ![冬至首页](validation/round20/merged/home.png) | ![身份选择](validation/round20/merged/role.png) | ![屁股碰墙](validation/round20/merged/workout.png) | ![暂停操作](validation/round20/merged/paused.png) |

| 不舒服确认 | 上次中止 | 膝盖酸痛 | 主动选择完成量 |
|---|---|---|---|
| ![确认或返回](validation/round20/merged/unwellCheck.png) | ![中止复问](validation/round20/merged/previousStop.png) | ![膝盖复问](validation/round20/merged/sore.png) | ![完成量未选](validation/round20/merged/amount.png) |

These are independent muted Debug demo captures. Exercise and pause were
sampled at different moments. [Claude's handoff](validation/round20/CLAUDE.md),
[SE walkthrough](validation/round20/00_real_flow_se.png),
[role changes](validation/round20/00_role.png) and
[large text](validation/round20/00_se_largest_text.png) predate integration.
Use the merged images above for the revised pause and check-in screens.

### Changes and decisions

- Integrated Claude's SwiftUI changes and scenery. Preserved the repository's
  per-recipient consent and publication isolation. Role changes retain the
  training profile. Added migration for the engineering app's elderID and
  viewer-only rows. The elder home has no family shortcut.
- Only 暂停 remains during exercise. While paused, 先歇一歇 marks the rest
  of the current effort for rest and blocks progression credit. The timer
  waits for 接着练. Skipping stays paused with undo. Picture visibility is
  adjustable there. The rep label and cue use the same moment. Exercise 4
  is 屁股碰墙 with two poses. The later free version also has two poses.
- 身体不舒服 opens confirmation with immediate access to the call action.
  A mistaken tap returns to pause. Confirmed stops during preparation or
  warmup persist on the profile without creating a training day. An unspecified
  stop prompts a symptom question next time. A positive or uncertain red-flag
  answer leads to review. Reported chest pain, breathlessness or dizziness
  take precedence over soreness. Knee, shoulder, back and other aches use
  the soreness question. The separate age reminder remains.
- The body check precedes equipment setup and has a voice cue. Age choices
  have equal weight and the answer can be corrected. Question two persists
  difficulty and symptoms. Completion remains nil until explicitly confirmed.
  Pending feedback cannot qualify for progression or generate a family summary.
  A family fixture that relied on timer-inferred completion failed during
  testing. It now supplies the sample answer explicitly.

### Verification

- ./tools/test.sh passed all 86 tests on iPhone 17. Coverage includes both
  engineering roles after on-disk migration, pending feedback in a fresh
  context, early stops, pause/undo, rest and count consistency across stages.
- ./tools/sign-check.sh, ruby -c fastlane/Fastfile and git diff --check passed.
  ARCHIVE_PATH="$PWD/build/Round20-unsigned.xcarchive" ./tools/archive.sh unsigned
  built the Release device archive locally with code signing disabled.
  assetutil found 24 distinct term backgrounds and four hinge images in Assets.car.
- XCTest mute guard and -mute YES -demo were used. No audio playback or
  system volume changes. The simulator was shut down afterward. No physical
  device, live call, real sharing, participant trial or clinical review.
  The cue checks compare generated data. Audible timing remains unverified.
  The symptom questions and hinge art still need professional review.

## Round 21

2026-12-29 · MVP framework first · [design project](design/ParentStrength.xcodeproj)

**Choose A 窗前 with C’s seasonal seal.** Claude proposed three directions and supplied the art and screening patch. I reviewed the alternatives, agreed with A and implemented the skeleton. The indoor setting fits supported movements, keeps the counter still and lets the mountain grow behind the coach. B put equipment on a summit. C made the person largest but added a stamp row alongside the live count.

[Claude’s three mockups](validation/round21/mockups/training/00_three_directions.png) · [Chosen sequence](validation/round21/mockups/training/01_chosen_flow.png) · [Motion mockup](validation/round21/mockups/training/motion_one_rep.gif) · [Handoff](validation/round21/TRAINING-SCREEN.md) · [Research, feasibility and five engineering answers](TRAINING-SCREEN-GPT.md)

### Integrated iPhone 17 simulator captures

| 热身 | 椅子起立 | 划船 | 屁股碰墙 |
|---|---|---|---|
| ![踏步](validation/round21/warm.png) | ![慢慢坐下](validation/round21/chair.png) | ![右边](validation/round21/row.png) | ![向后](validation/round21/hinge.png) |

| 换动作 | 踮脚 | 节气印 | 设置 |
|---|---|---|---|
| ![换动作](validation/round21/transition.png) | ![踮脚](validation/round21/heel.png) | ![冬至](validation/round21/seal.png) | ![设置](validation/round21/settings.png) |

Independent muted Debug fixtures. [Pause](validation/round21/paused.png) keeps the previous controls. [Claude’s SE walkthrough](validation/round21/claude-before-integration-se.png) predates the new player.

### Scope and verification

- MVP.healthScreening defaults off. No age entry or reminder on start, restore, resume or settings. Skip routine body and soreness prompts and the preparation checklist. Keep existing answers, dormant screens and engine checks. Equipment setup, the spoken stop cue, the unwell exit and serious symptom or unexplained unwell-stop follow-up remain. No change to the comparison project or sharing consent.
- Existing Mandarin coaching leads. A live count or countdown, current instruction and one pause button accompany it. The engine tracks guided fractions across pause, skip, early rest and restoration. The mountain measures guided time, not observed movement. A comfortable, confirmed full finish earns a seasonal seal.
- One shared coach, one winter background. Some warmup and cooldown steps use text. Free hinge retains existing art. Professional pose review, elder comprehension, integrated small-phone and audible timing checks remain open. TestFlight remains on hold.
- ./tools/test.sh passed 90 tests with zero failures on iPhone 17, iOS 26.2. Added no-age start/resume, pose and progress checks, full-circuit asset loading and seal eligibility. The first asset test omitted the min_ prefix in its lookup. Corrected the test and reran. ./tools/sign-check.sh and git diff --check passed. XCTest mute guard and -mute YES -demo throughout. No sound playback or system volume changes. Shut down the test simulator. No release upload.

## Round 23 · 2026-12-29

[Book audit and two Claude review passes](BOOK-AUDIT.md) · [Disabled v3 review data](library-v3.diff.json)

Reviewed the 33 design entries against Growing Stronger, the 130-page owner scan and the live design MVP. Used local PDFKit and Vision OCR outside the repository and checked the deliberate loss of balance on printed page 69 visually. Claude received design summaries for discussion. No book text, illustration, scan or encoded copy added. Added ignore rules for both source filenames.

Proposed two-hand balance before strength, #6 in reserve, #23 retired and #34–38 recorded with #38 parked. The five rep-based doses remain intact. CZ and professional review outstanding. No app, scheduling, audio, volume, sharing or history changes.

- python3 tools/check_library_v3.py passed for 38 IDs, review flags, source ranges, options, target separation and 1080/1380/1380/300 seconds. The initial check missed the old overlay's separate add array. Fixed the check and reran.
- ./tools/test.sh passed 90 muted MVP tests including frozen and legacy restore on the simulator after granting CoreSimulator access. Static data validation covers v3. No v3 player, physical trial, QR video review or clinical validation.

## Round 24 · 2026-12-29

CZ approved the book-audit plan for the family MVP. Professional review remains open. [Library v3](design/EXERCISE-LIBRARY.md) · [Swift catalog](design/ParentStrength/Engine/ExerciseLibrary.swift) · [Claude’s handoff](validation/round24/MOTION-V24.md) · [Animation reel](validation/round24/motion_all.gif) · [Pose sheet](validation/round24/00_pose_review.png)

- Implemented the 12 decisions covering 1, 3, 5, 6, 10, 13, 18, 19, 21, 23, 27 and 30. The count includes 6 in reserve and 23 retired. Added 34–38. The disabled review overlay records owner approval separately from professional approval. Swift selects the playable subset. The engineering comparison app is unchanged.
- Plan revision 4 keeps snapshot format 2. Both rounds begin with 18, supported right foot forward for 20 seconds, 5 seconds to switch while holding on, then left for 20. Five strength movements keep the audit’s five or eight repetitions. Two 345 or 495 second rounds plus 390 seconds give 18 or 23 minutes. Preserved existing stage eligibility and A/B rotation. Saved the new small moves on their intervals. Older snapshots retain the previous small moves and carry. No automatic promotion of 35 or 36. The family confirmation UI is still pending. Keep 38 out pending professional review.
- Resolved old overlay numbers by ID. Old 25 becomes 32, 26 becomes 25, 27 stays unnumbered preparation and 28 becomes 29. Artwork filenames are independent. Both book-50-60-guide.pdf and book.b64 are ignored at all depths. No PDF or encoded book found in the worktree or Git index.
- Claude supplied 153 frames for 11 movements, including nine replacement row frames. Used the original window layers and imported the timing sheet. The timer drives frame selection, side changes, reduced motion and cue text. Existing chair and heel art remains. Inactive entries with wording or source changes did not receive new artwork. The free hinge retains its earlier illustration.

### Muted iPhone 17 simulator captures

| 热身 | 平衡右 | 换脚 | 平衡左 |
|---|---|---|---|
| ![左右重心转移](validation/round24/weightShift.png) | ![右脚在前](validation/round24/tandemRight.png) | ![扶稳换脚](validation/round24/switchFeet.png) | ![左脚在前](validation/round24/tandemLeft.png) |

| 手指上移 | 划船 | 小腿拉伸 | 坐姿伸腿后侧 |
|---|---|---|---|
| ![手指上移](validation/round24/fingerMarch.png) | ![划船](validation/round24/row.png) | ![小腿](validation/round24/calfStretch.png) | ![腿后侧](validation/round24/seatedHamstring.png) |

[B 坐姿伸上背](validation/round24/neckBackStretch.png) · [B 坐姿开胸](validation/round24/chestOpen.png)

The next three screenshots are Debug art previews only. They cannot start or save a workout.

| 脚尖点地 | 扶桌侧步 | 坐姿转体 |
|---|---|---|
| ![脚尖点地](validation/round24/toeTaps.png) | ![扶桌侧步](validation/round24/sideSteps.png) | ![坐姿转体](validation/round24/seatedTurn.png) |

For playback use Debug with `-mute YES -demo workout -demoAt 124` or add `-demoPlan B` and use 1270 seconds. For isolated art use `-mute YES -demo motion -motionKey toeTaps`, sideSteps or seatedTurn.right. Add `-demoAt 6` to freeze the preview.

### Verification

The first simulator run flagged three stale expectations for the opening exercise, second warmup move and number of frames. Updated the fixtures and added four regression tests. Final ./tools/test.sh passed all 94 tests on iOS 26.2. Tested previous carry snapshots, both cooldowns, foot switching, mapping and all 13 animation tracks. python3 tools/check_library_v3.py verified the 38 IDs and 1080/1380/1380/300 second budgets. The five-minute option remains hidden. ./tools/sign-check.sh and git diff --check passed. XCTest mute guard and muted demos only. No system volume changes, audible timing check, physical trial or distribution.

## Round 25 · 2026-12-29

[Side-by-side comparison and difference images](validation/round25/index.html) · [Per-screen measurements](validation/round25/pixels.csv) · [iPhone 17 captures](validation/round25/sim) · [References](validation/round25/v22) · [Asset manifest](design/ASSETS.md)

### Local MVP implementation

- Integrated Claude's v25 catalog into the active Xcode target in design. Verified all 5,384 PNG dimensions and byte counts against ASSETS-FULL.csv. Replaced duplicate window_min frames. Kept old assets for earlier screens and fallback paths. The compiled simulator asset file is about 140 MiB. No app download-size measurement.
- [WindowPage](design/ParentStrength/Views/WindowPage.swift) uses native text, buttons and images at placement coordinates. The compiled data has 49 Pro and 44 SE layouts. Family lists use scrollable SwiftUI rows. Live values include selected character, date, solar term, month, exercise, remaining time, hand, check-in choices, consent, QR and records. Reference PNGs are outside the target. First launch checks sound and defaults to 您. The two reminder times use the existing local notification service. A reminder preference does not prove iOS granted notification access.
- Player poses follow the saved timer. Left rows and holds have dedicated art. The 23-minute free hinge uses the existing six-second repetition timing with the new frames, so the seven-second art timing does not change the prescribed workout budget. Current plans still open with 前后脚站. Screen 27 comes from a restored legacy carry program.
- [Confirmation logic](design/ParentStrength/Engine/CompanionGate.swift) is local per profile. The first supported trial replaces only the second balance interval in a 23-minute workout. Confirm presence before a trial, table length for the first side-step trial, and stability after check-in. Missing or malformed confirmation grants no unsupervised access. A suspended unconfirmed trial falls back to the original program, skipping the trial if interrupted mid-move. Settings can revoke confirmation. Discomfort stops and red flags invalidate it. 坐姿转体 remains art-only pending professional review.
- Used the handoff's seven-day retry and two later completed toe-tap sessions before the B-plan side-step trial. These are provisional product choices without professional validation. For lack of an exercise-level completion sensor, the confirmation prompt requires a full, symptom-free completed session without skips or early rests. This can suppress confirmation after skipping an unrelated movement.

### Pixel review

**Pixel parity is incomplete.** Across all 45 v22 screens, 29.20% of compared pixels differed exactly and 8.53% exceeded the 16-level threshold on average. Mean absolute RGB error was 6.98/255. Across the four v25 gate screens the figures were 25.76%, 3.43% and 2.42/255. Home exceeded the threshold on 4.56%, completion on 1.70%, family overview on 33.99% and sharing permissions on 42.36%.

The reference PNGs include a 106 px surround on every edge. Crop to 786 × 1704 and resample the iPhone 17 screen to that resolution in sRGB. Exclude the top 58 and bottom 34 reference points to avoid system chrome. Exact difference counts even a one-level color change. The second metric counts pixels where at least one channel differs by more than 16/255. The HTML difference layer includes system bars and uses browser resampling. The CSV uses Core Graphics. Neither metric is a design acceptance threshold.

- Largest gaps are dynamic family windows and sharing. The demo has four relatives and three viewers, with one viewer allowed. The mockups have three and two. Rows scroll and change with real status, dates and permission. The QR code is generated from the fixture invitation. Keypad entry starts empty.
- The check-in and reminder examples show selected answers. The app deliberately starts unanswered. Disabled buttons, the missing checkmark and unfilled rows are visible in the comparison. Date, greeting, weekday, month history and session count use simulator data.
- Motion frames are discrete, with live progress from the current exercise order. SwiftUI text rasterization, card outlines, shadows, illustration crops and point scaling differ from the design export. The full-screen layout scales each axis separately. Fixed-size placement text does not provide full Dynamic Type reflow. The 375 pt layout was imported but not simulator-tested. Five family layouts have no SE export.
- Some secondary states retain earlier UI, including multi-contact consent, extended family setup, expired invitations, interrupted or non-skippable pauses, count-in, advice, and error recovery. The new player still falls back during some transitions without a supplied pose. No end-to-end tap automation, real account sharing, device signing, clinical validation or audible test.

### Reproduce

Run from parent_strength with a booted iPhone 17 simulator. The screenshot tool installs the Debug app on the specified simulator. Demos use in-memory records and launch with -mute YES. No system volume or mute changes.

    python3 tools/import_windows.py validation/round25
    python3 tools/check_library_v3.py
    ./tools/test.sh
    UDID="$UDID" bash tools/capture_windows.sh
    swiftc -O tools/compare_windows.swift -o /tmp/ps25compare
    /tmp/ps25compare validation/round25 > validation/round25/pixels.csv
    python3 tools/window_report.py

Final iPhone 17 iOS 26.2 run passed all 97 tests with XCTest speech suppression. Initial testing caught two obsolete frame counts. Added coverage for plan duration and round placement, profile isolation, retry, skipped visits, revocation, malformed records and interrupted trial fallback. The library checker passed all four budgets. git diff --check passed.

## Round 26 · 2026-12-30

Recovered the uncommitted MVP work since ec3b647. Preserved the interrupted run's 49 [simulator captures](validation/round26/sim) and [first pass](validation/round26/pass1.csv). Applied Claude's 15-file fidelity patch to its archived base and merged the renderer, lists, demo tour, family screens and tests into design. Kept standalone reference fixtures. Verified that python3 tools/v26/windows.py produces the merged layout data. The Round 25 import command is obsolete.

The active ParentStrength scheme passed 103 tests with zero failures on iPhone 17. XCTest and the Debug tour suppress speech. Run bash tools/v26/tour.sh with PS-Pro393 and PS-SE booted after a Debug build. The tour exercises live handlers with seeded records and captures the app window without system chrome.

Compared all 93 [captures](validation/round26/app) with [references](validation/round26/ref). Fixed page 76 using wall time instead of the demo date, reran all 103 tests and recaptured both sizes. [Per-screen results](validation/round26/result.json) average 1.10% raw and 1.24% after blur at a channel threshold of 16/255. Exact parity remains open, especially the live QR on 74. No upload.

## Round 28 · 2026-12-30

Finished and pushed Round 26 in 6638239 before starting implementation. Reviewed DESIGN-V27.md, VOICE-SCRIPT.md and handoff/ROUND27-GPT.md against CZ’s 01:45 EST decisions.

### Decisions and behavior

- Reused the v22 window renderer and scene language for pages 84–95. The still-sore and doctor pages are Debug previews only while MVP.healthScreening remains false. The previous-stop and 120 routes remain available. Fog signals an offline connection and curtains signal unavailable sharing. A wrong code clears the digits. Added 家里人 in elder settings and a route home after repeated save failure.
- Pause has continue, stop and red unwell. Unwell opens the 120 advice page in one tap without dialing. Stop leads to the choice screen. Skip stays paused with undo.
- The review and Claude recommended seconds with a breathing prompt. CZ explicitly selected breath counts for balance and stretching. One displayed breath spans five seconds on the workout clock. This is a visual guide with no breath sensing. The side change gets five seconds.
- v5 keeps format 2 and restores legacy plans with their original timing. Companion substitutions find the movement by content. Prep is 20 seconds, warmup 150 seconds and cooldown 120 seconds. All 12 changes include the first movement of each round. Finish, breathe, watch and set up take 3, 4, 8 and 5 seconds. Rowing gets ten extra seconds. Longer plans extend the breathing break. The preview asks the user to watch without following along. Push and heel tempos are 4/1/2 and 2/2/4. Unit tests assert 18:00 and 23:00.
- Integrated 81 Mandarin line IDs. Safety prompts take priority. Pause and skip cancel speech and resume avoids replay. Counts restart on each side. Bundled recordings use the ID lookup in [asset notes](design/ASSETS.md#round-28). Fallback ranks installed zh-CN voices by quality and deprioritizes compact variants. No neural files were generated, no account was opened and no payment was made. File-only afinfo checks of system_now.m4a and system_new.m4a showed mono 22,050 Hz AAC, 55.66 and 60.66 seconds. No Mac audio playback or listening assessment.
- Replaced the icon with the opaque 1024 px red mountain sunrise A. Xcode compiled the production icon catalog.

### Validation and release gate

The muted iPhone 17 simulator runs passed 109 MVP tests and 51 separate engineering tests. The library checker reported 1080, 1380, 1380 and 300 seconds. The [gallery](validation/round28/index.html) covers 86 states on each of 393×852 and SE 375×667, with [172 captures](validation/round28/app). The Debug tour uses seeded data, live handlers and targeted previews for hidden or exceptional states. It does not exercise a live invite service. Pages 91 and 94 use simulated responses. The default invite service is unavailable.

Fixed blank PNG scenery, removed weights from resting scenes, adjusted clipped family content and corrected reference capture height and preview timing. Adapted 94 and 95 to compact dimensions without dedicated SE mockups. Across [42 reference pairs](validation/round28/pixels.json) the mean share of pixels differing by more than 16/255 in any RGB channel was 1.47%. Exact visual parity remains open. Largest differences include SE stretch 37b (3.96%, includes CZ’s breath display), watch 21c and breathe 21b. Other captures require visual review.

Project signing settings passed. Built an unsigned generic iOS Release archive at build/Round28-final-unsigned.xcarchive with BUILD_NUMBER=28 via tools/archive.sh unsigned. Verified com.coulsonz.ParentStrength 1.0.0 (28), AppIcon output, eight calm backgrounds, 31 scene files and byte-identical Windows.json and VoiceLines.json in the product. Build 28 is a local candidate. App Store Connect number availability, distribution signing, device checks and listening review remain unverified. No export or TestFlight upload. CZ gates upload after screenshot review.

## Round 29 · 2026-12-30

### Internal TestFlight delivery

CZ lifted the gate at 02:45 EST. Uploaded 硬朗 1.0.0 (28) from 5634d1ce to [App Store Connect](https://appstoreconnect.apple.com/apps/6853808908/testflight/ios) under com.coulsonz.ParentStrength. Build 28 was accepted without renumbering. Delivery UUID 89f5769c-1876-408f-9a00-ad9838a6b1b5.

1. Xcode 26.2, team 2S88CT9GG2, BUILD_NUMBER=28 and tools/archive.sh signed failed with “Communication with Apple failed: Your team has no devices from which to generate a provisioning profile. Connect a device to use or manually add device IDs in Certificates, Identifiers & Profiles. https://developer.apple.com/account/” and “No profiles for 'com.coulsonz.ParentStrength' were found: Xcode couldn't find any iOS App Development provisioning profiles matching 'com.coulsonz.ParentStrength'.”
2. Used the unchanged Round 28 generic iOS Release archive. Direct automatic local export omitted push and CloudKit, so discarded that candidate from consideration. Applied an intermediate ad hoc signature with the project's entitlements and team/app IDs to a copy. Xcode automatically exported with Cloud Managed Apple Distribution and a team store profile. Verified production APS and CloudKit, beta entitlement and get-task-allow false. Copied the signed app into build/Round29-distribution.xcarchive, updated signing metadata and verified with codesign --strict. No device registration or interactive authentication.
3. Used xcodebuild -exportArchive -allowProvisioningUpdates with build/Round29.plist, app-store-connect, destination upload, signingStyle automatic, testFlightInternalTestingOnly true and manageAppVersionAndBuildNumber false. At 02:49 EST build/upload29.log recorded “Uploaded package is processing.” then “Upload succeeded.” No invites, tester changes, App Review submission or release. No account, agreement or payment changes.
4. Apple’s 02:51 EST email confirmed successful delivery with advisory ITMS-90725. This build used iOS 26.2 SDK. Use Xcode 27 and iOS 27 SDK or newer for uploads starting April 2027.

5. Last verified state was Processing. Browser checks returned “The browser access host is unavailable” and “Computer Use was not approved to use Google Chrome”. No Apple login screen appeared. No separate processing-complete notification yet. Internal availability and tester assignment remain unverified.

### Visual fixes after upload

These changes are for a future build. Regenerated the eight calm poses with tools/v28/calm.py using 160 extra points of browser height before cropping. This restores the missing shoe bottoms and floor shadow. Applied the v27 watch cue sizes (50 pt and 42 pt on SE) and the guide capsule’s asymmetric insets. Kept CZ’s breath counts, timing, audio and controls unchanged.

Ran ./tools/test.sh and APP=engineering ./tools/test.sh on iPhone 17 iOS 26.2 with XCTest speech suppression. All 109 MVP and 51 engineering tests passed. The library check returned 1080, 1380, 1380 and 300 seconds. No audio playback. Ran the muted tools/v26/tour.sh with 18b,21a,21b,21c,21d,37b on PS-Pro393 and PS-SE. Saved [12 captures](validation/round29/app) and [pixel differences](validation/round29/pixels.json) using tools/v26/compare.py sRGB conversion and the Round 28 threshold of 16/255 against [the same references](validation/round28/ref).

| Screen | 393×852 before → after | SE before → after |
| --- | --- | --- |
| 21c watch | 2.64% → 0.65% | 2.91% → 1.36% |
| 21b breathe | 2.66% → 2.00% | 2.77% → 2.29% |
| 18b balance | 1.58% → 1.29% | 2.57% → 2.19% |
| 37b stretch | 2.77% → 2.42% | 3.96% → 3.50% |

21a and 21d stayed unchanged at both sizes. The glow crosses the mountain silhouettes because the sky and mountains share a flattened background. Deferred separating those layers across all seasons to avoid wider rendering regressions. Breath units, pulse phase, pose edges and font rasterization still contribute to differences. Physical device and listening checks remain open.

## Round 31 · 2026-12-30

Claude took over execution from GPT at 04:45 EST on CZ's decision. GPT's Round 30 work was uncommitted on top of e6664536. It was reviewed file by file against REVIEW29-CLAUDE.log, finished and kept, except for one change described next. Totals stay 18:00 and 23:00. Health screens stay hidden. No redesign.

**Reverted from Round 30:** WorkoutPlan.swift had shortened the change of move and lengthened rests, and LibraryV3Tests had been edited to 190 to match. Both contradicted the v27 table (weeks 1–2: 20 s, 30 for rowing, rest 35; weeks 3+: 22 s, 32 for rowing, rest 45). The plan was the wrong side. Both files are back to the committed version and the original 192 assertion passes.

### REVIEW29 (Round 30 work)

- P0-1 to P0-3 and the P1 items are in: voice slots and shorter lines, last count, watch text and tag, 12b standing, 身体不舒服 on 31b, first-5-second foot text, 22 pt family text.
- Already correct: 0.5 s touch guard on the pause page; 1024 px icon without transparency.
- Deferred: 还是不舒服 on 86, as BRIEF30 says. **86 is reachable in the shipped app** (check-in, then 头晕), so this needs a decision.

### REVIEW30

| Item | Result |
| --- | --- |
| P1-1 | Fixed. 18 and 37 count down seconds, unit 秒. VoiceOver says 还剩 N 秒. Breath counts in the voice pacing are unchanged |
| P1-2 | Fixed. Resume gives 10 s, rowing 15 s, in the starting pose. An interrupted repetition starts again. A hold continues with its remaining time |
| P1-3, P1-4, P1-6, P1-7, P1-8 | Fixed on 65, 21g, 72 SE, 11 and 63. 21g and its voice line follow the first cool-down movement |
| P1-5 | Fixed. 1.0 s guard on 32, 33, 41, 46 and the chest-pain 120 page. It restarts for each page. UI tests cover it |
| P2-1 | Fixed on 40, 42 and 43, and on 46 for consistency. Grey 先选一个 until answered |
| P2-2 | Already correct. The capture script made the choice |
| P2-3 | Fixed at 28 pt, 44 pt on SE. On the larger phone it is one line, not two, because two lines cover the head in heel raises |
| P2-6 | Fixed. The row was visible. It is now hidden while the invitation service is off |
| P2-7, P2-8, P2-9 | Fixed |
| P2-4 | Partly done. Feet are visible. Table and dumbbell art deferred |
| P2-5, P2-10, P2-11 | Deferred: new art or layout, outside tonight's list |

### Validation

- MVP: 121 unit tests and 6 UI tests passed. Engineering: 51 passed. Library check 1080, 1380, 1380, 300. Signing settings and git diff --check passed. No audio was played. Voice length is an estimate from character counts, not a recording.
- New target ParentStrengthUITests taps twice at the same point, 0.8 s apart (0.4 s on pause). Its first version sent one long press, so its early passes meant nothing. A control test (second tap after 2 s must work) exposed that and it now passes. With the guard temporarily removed, the tests for pause, 32, 33 and 41 fail as they should, including one where the call button gets pressed. The test for 46 still passes without the guard, because its button is disabled until something is chosen. The tap helper uses private XCTest calls and is only in the test target.
- [132 captures](validation/round31/README.md): 66 states on 393×852 and SE, including chest pain on 42 to the 120 page. No call was placed. No pixel comparison this round.

### Internal TestFlight delivery

Uploaded 硬朗 1.0.0 (29) from 646ecdcd at 05:11 EST. xcodebuild reported “Uploaded ParentStrength” and “EXPORT SUCCEEDED”. Delivery ID b70f3df5-9585-4d32-84f2-7de45173581c. Same method as Round 29: unsigned Release archive, ad hoc entitlements on a copy, automatic export with cloud managed distribution signing, then upload with internal testing only. The direct signed archive was not retried. Checked before upload: build 29, production APS and CloudKit, get-task-allow false, strict codesign, Windows.json and VoiceLines.json identical to the source. The only warning was 90725: from April 2027 uploads need the iOS 27 SDK.

**Last verified state: accepted, Processing** (upload log, 05:11:57: “Uploaded package is processing.” then “Upload succeeded.”). Completion of processing, availability to internal testers and tester assignment were not checked. No invitations, external testers, App Review submission or release.

### For the 9 AM acceptance

1. Decide on 还是不舒服 for 86.
2. On a real phone, listen to the voice lines and check that they fit. Four seconds to walk between places is still tight.
3. On a real phone, check that 89's instruction for coming back from Bilibili matches what iOS shows.
4. The 120 page does not list stroke signs. That wording needs a professional.
5. Existing gap: the training page does not follow the Reduce Motion setting for the figure (WorkoutView reads it outside the view, as it did before this round).
6. Optional: 77 and 83 still lack 点一下就能改.

## Round 34 · 2026-12-30

Claude carried out DESIGN33.md with CZ's 06:50 EST verdicts. All mandatory items (1–7) and optional items (8–10) are done. Totals stay 18:00 and 23:00. Breath counts, the pause page and hidden health screens are unchanged.

### Verdicts

| Item | Result |
| --- | --- |
| 42, chest pain | Opens approved page 32 with 拨打 120, 知道了, 点错了，回去. The discomfort line is spoken once per opening and stops on leaving. 1.0 s guard. A wrong tap returns to question 2 with its answers |
| 65, chest pain or dizziness | Goes to page 33 while health screens are hidden. The other button still goes home |
| 86 | 还是不舒服 added at the DESIGN33 positions. Opens page 32, and back returns to 86. The guard was 0.5 s and is now 1.0 s |
| Reduce Motion | PlayerView reads the setting. One still pose per beat, 0.25 s fade, two poses in 先看，别跟, mountain in 1/16 steps |
| Voice A, B and shorter lines | Done. C skipped as decided: the verb stays on the movement beat |
| 11, 89, 40–43 | Numbers 1-2-3 downwards, spoken and VoiceOver order match. New quote marks. Mountain keeps the session's final height |
| 21e, 21f | New pictures for all 8 people |
| 92, 94, 95, 89 SE, 73 SE | Window ledges, television at y 86, second field clear of the button |
| Chair stand, 12b | 72 frames with the repaired arm. The person now stands up from the chair before the warm-up |
| Stroke signs | Not shipped. The draft is only in DESIGN33.md, waiting for professional review |

### Found while recapturing the free hinge

- Round 31's `21m_free_hinge` showed rowing. The new captures at 565 s and 541 s are the first real ones.
- They showed **dumbbells in the hands while the voice says 空手站稳**. The plan gives this move no equipment. The app now uses the existing empty-handed pictures. Old saved plans with dumbbells keep theirs. This was not in the brief.

### Choices the brief did not settle

- After 拨打 120 on the check-in path, page 32 stays open. During training it still ends the workout.
- Pages 32, 33 and 86 now show the chosen person. Before, they always showed the same woman.

### Voice, by the repo formula

96 lines. **Minimum slack is 0.33 s, up from 0.07 s**: 第一次, 第二次, and the first verbs of chair stand, row and heel raise. They stay tight because C was skipped. Next: 站稳 0.56, 三二一 0.78, hinge.next 0.88. No line exceeds its slot, and a test now fails below 0.33. This is an estimate from text. Round 27 clips ran 14% to 43% longer than the formula, so time the lines on a real iPhone.

### Validation

- 134 unit tests, 13 UI tests and 51 engineering tests passed. Library check 1080, 1380, 1380, 300. Signing settings and git diff --check passed. No audio was played and no call was placed.
- The Reduce Motion UI test switches on the simulator's own setting and compares screenshots 0.3 s apart in the wall push. The same check with the setting off sees movement. Other moves are covered by unit tests only.
- [146 captures](validation/round34/README.md), 73 states on 393×852 and SE. Contact sheets of the changed screens were looked at.
- Pictures come from tools/v33 and tools/v34 in the Claude directory. Layout changes are in tools/v34/layouts.py here.

### Internal TestFlight delivery

Uploaded 硬朗 1.0.0 (30) at 07:22 EST, same method as Round 31, internal testing only. The code is that of 832ca6c7. xcodebuild reported “Uploaded package is processing.”, “Upload succeeded.” and “EXPORT SUCCEEDED”. Delivery ID 56894ad3-73cf-46f4-92fc-919573f94f5f. Checked before upload: build 30, production APS and CloudKit, get-task-allow false, strict codesign, Windows.json and VoiceLines.json identical to the source. Only warning: 90725, the iOS 27 SDK from April 2027.

**Last verified state: accepted, Processing.** End of processing, availability to internal testers and tester assignment were not checked. No invitations, external testers, App Review or release.

### Deferred

1. Stroke signs: professional review.
2. Voice C: decided against. Those lines keep 0.33 s.
3. Voice timing, sound and real motion on a physical iPhone: not possible here.
4. Largest text size and a trial with an elder: not done.

## Round 32 · 2026-12-30 · Independent verification after Round 34

Started clean at 1c376c32, matching GitHub main. Only PROCESS.md differs from the uploaded source at 832ca6c7. Reviewed BRIEF34, DESIGN33 and the REVIEW30 phone checklist. The owner pack is at `~/cz-parent-strength-gpt/SUMMARY-OVERNIGHT.md`.

- Traced 42 through CheckInView to UnwellCheckView (32). Opening requests CoachScript.discomfort once. The one-second guard applies. Back preserves the selected answers. On 86 only 还是不舒服 opens 32, back restores 86 and 知道了 advances. With screening hidden the chest/dizziness option on 65 reaches 33. The other rest option goes home.
- PlayerView reads Reduce Motion directly, passes it to the pose calculation and quantizes the mountain into sixteenths. WindowPage suppresses the pulse and fades poses over 0.25 s. Checked the tests for two preview poses, held beats and identical voice, counts and timing.
- Compared the distribution archive and local signed IPA with source. Build 1.0.0 (30) has byte-identical Windows.json and VoiceLines.json. No draft stroke phrases found in the app source, decoded resources or executable. Clinician review remains open.
- Checked all [146 screenshots](validation/round34/README.md) visually in pairs and against the local tour output. Both sizes show the watch cue at 541 s and an empty-handed hinge at 565 s. The changes to the emergency routes, 86, chair rise, rowing props, checklist, early-stop mountain and compact layouts are present. No replacement captures needed.
- The internal-only export and build/upload34.log show successful upload and Processing at 07:22 EST. Apple's 07:25 EST build 30 email confirms delivery. No proof of processing completion, assignment or internal installation. No TestFlight changes, phone calls or Mac audio playback this round.
- Independent muted runs via tools/test.sh passed 134 app unit and 13 UI tests on iPhone 17, plus 51 engineering tests on iPhone 17 Pro. Zero failures across 198 tests. Local logs are build/verify32-design.log and build/verify32-eng.log. Library totals 1080, 1380, 1380 and 300 seconds. Signing settings passed.
- The 96-entry voice file includes A and the six shorter cues. B advances the final count. C remains excluded. testSilentVoiceBudgets passed all 18 plan variants with no estimated overlap. Minimum slack rounded to 0.33 s for rep.1, rep.2, stand.up, row.pull and heel.up. hinge.next had 0.88 s and rep.last 1.31 s. Device timing and listening remain open.
- No new P0 or P1, red test or capture gap found. Documentation only. No build 31.

## Round 38 · 2026-12-30 · Opening, no role question, both P1 (build 31)

Brief: BRIEF38, decisions 1 to 5 of DESIGN37. Committed and pushed at the start of Round 39. **Not uploaded to TestFlight.** An unsigned Release archive, 1.0.0 (31), is at build/ParentStrength-unsigned.xcarchive.

### Changes

- **Opening.** 01 welcome (curtain opens in 1.2 s, at once with Reduce Motion), companion, 05 听一听 or 先不听, 06 听清楚了吗. SetupView speaks in one function, reached only from 听一听 and 再听一遍. 先不听 skips the sample and leaves the coach's voice on. The old question 听得见我说话吗 is gone from setup and settings.
- **Role.** MVP.asksRole is false: no question at setup, no row in settings. New installs are 长辈. Phones already set to 我是家人 are not changed.
- **P1, warm-up.** For five seconds each move shows 先看，别跟, with the move and its support in the badge. The first line is 先看，别跟。原地踏步。 Timing and totals are unchanged.
- **P1, large text.** From xLarge up, pages 11, 30, 31, 32, 33, 42, 86 and 96 use LargeTextPage: same words, keys and handlers from Windows.json, sizes that follow the phone, buttons fixed at the bottom. On 42 胸口痛 and 头晕 come first. Page 12 is unchanged; its line is already as large as one line allows.
- Badge names are never cut (P2-1). Each button is one VoiceOver stop instead of two.

### Found by looking at captures, then fixed

A two-line badge covered the head. Titles sat under the Dynamic Island and buttons on the home bar. 家里人 was split over two lines. 马上打 120 touched the divider on SE; it now fits without scrolling, with a UI test.

### Validation

- 144 unit, 19 UI (6 new) and 51 engineering tests passed. Library 1080, 1380, 1380, 300. Signing settings and git diff --check passed. Voice slack test still holds at 0.33 s or more. No audio, no calls.
- Pages 01, 05 and 06 differ from the approved pictures by about 1% of pixels or less, on both sizes.
- All 146 Round 34 captures were repeated. Only the warm-up watch screen changed; badge text on balance and stretch screens moved a few points.
- [80 captures](validation/round38/README.md).

### Open

- No spoken cue at second 5 that watching is over. For 手指上移 and 重心转移 the voice still gives instructions while the screen says to watch.
- At xLarge on Pro, page 86 drops the scene because it no longer fits.
- Not built: P2-2 distances, P2-3 old saved dumbbell plan. Stroke wording still waits for professional review.
- Not tried on a real iPhone, by ear, or by an elder.

## Round 39 · 2026-12-30 · Warm-up voice (not a new build)

Round 38 was committed and pushed as 29642949. **The changes below were committed with Round 40, which also replaced their warm-up timing from second 65 on.** Copy table and library design are in the Claude directory: COPY-TABLE.md, DESIGN39.md, prototype/library.

- **Watch, then join in.** At second 0 every warm-up move says 先看，别跟 and where to stand. At second 5 it says 来，跟着做. Seconds 1 to 4 are silent.
- **Voice follows the figure.** Weight shift was spoken two seconds late. Directions now start with the segment in WindowMotion.json, also for the hinge and the slow stand, which reuse wall.back, wall.up, stand.up and stand.down.
- **Screen.** Weight shift shows 扶稳，跟着做 for seconds 5 to 8, while the figure returns to the middle. The badge says 桌子, like the voice, not 台面.
- **Voice file:** 102 lines, five new ids: warm.march.go, warm.finger.0, warm.shift.0, warm.hinge.go, warm.stand.go. Changed text: warm.finger.1, warm.shift.1, warm.hinge, warm.stand.
- **Validation:** 147 unit (3 new in Round39Tests), 19 UI and 51 engineering tests passed. Totals unchanged. Voice slack still above 0.33 s by estimate. Warm-up captures repeated on Pro and SE and looked at. No audio.
- **Open then, fixed in Round 40:** the cool-down had the same contradiction in its first five seconds. Not heard, not on a real iPhone.

## Round 40 · 2026-12-30 · Merged copy and warm-up timing (still build 31)

Brief: BRIEF40. **Not uploaded to TestFlight.** The owner wants one consolidated build tonight.

### Copy

[COPY40-MERGED.md](COPY40-MERGED.md) lists every conflict between the two Round 39 tables, what was taken and why.

- Button keys in Windows.json are unchanged. Only labels and their positions move, in tools/v40/layouts.py, now the last step of tools/v28/compile.py. Round40Tests checks keys and labels apart.
- **Invite page:** it sent people to a 同意 button that does not exist. It now names the settings row 谁能看我练没练, and says to invite again if the row is missing. The row exists after 先不给看, but not after 返回 or 先不用, because then the phones never connected.
- **Cool-down:** the badge says 跟着慢慢摆好 for the first five seconds, not 先看，别跟.

### Warm-up timing

Reconciled by hand from Codex round39b. Neither patch was applied. Seconds count from the start of the warm-up. Totals are unchanged.

| Move | Watching | Join in | Then |
| --- | --- | --- | --- |
| March | 0 | 5 | unchanged |
| Finger climb | 30 | 35, climb starts | 42 top, 52 down |
| Weight shift | 60 | 65, right starts | 69 middle, 71 left, 75 middle, 77 right, 81 middle, 83 left, 87 middle |
| Table hinge | 90 | 95, upright and still | 98 back, 103 up |
| Sit to stand | 120 | 125, seated and still | 128 rise, 131 down |

- Three new tracks end in .follow. The old tracks stay for plans saved before version 5.
- Codex's motion was kept. Our voice wording and shared lines were kept: 98, 103, 128 and 131 reuse wall.back, wall.up, stand.up and stand.down. One new line, warm.center, makes 103.
- The hinge and sit-to-stand are spoken for the first repetition only. The figure does two more.
- At 120 the voice says 坐到椅子上 while the figure demonstrates standing. This is deliberate: it gives eight seconds to reach the chair before the first rise.

### Reported, not changed

Both are in the shared eight-second preview before a set, not in a warm-up track, so they are a different kind of change.

- **Rowing, nine seconds left:** the tip says 手肘往后拉 one second after the figure has begun lowering. The six-second demonstration cannot restart in the four seconds left, and the name line fills the time before it. A fix needs a new preview layout.
- **Wall push, nine seconds left:** the tip 慢慢靠近墙 starts when the figure is almost at the wall. Late, but not the opposite direction.

### Found and fixed on the way

- **Joining without a network:** page 88 showed typed digits over its own words, so 好的 became a digit. It now says 没接上.
- **Renaming a warm-up move would have blocked resuming.** A saved workout was compared with the current plan word for word. SessionProgram.isPlayable now ignores the names and hints the app writes itself. Different movements are still refused. Both are tested.

### Validation

- 154 unit, 19 UI and 51 engineering tests passed on the final source. Library 1080, 1380, 1380, 300. Signing settings and git diff --check passed.
- UI tests ran on three simulators: iPhone 17, 393×852 and SE.
- Round39Tests checks cue, full-motion frame and Reduce Motion frame at 27 seconds of the warm-up, for all six plans.
- Voice slack is still 0.33 s at the least, by the text estimate.
- [Captures](validation/round40/README.md) on both sizes were looked at. The Mac was muted and nothing was played.

### Open

- **Archive again before tonight's upload.** build/ParentStrength-unsigned.xcarchive is from 11:44 and has none of this. Its build number, 31, is given when archiving.
- Not heard, not on a real iPhone, not tried by an elder.
- The exercise catalog still has the old names. Round 41 should show the new ones in the library.
- On SE the consent page for several people needs scrolling to reach 哪里不舒服，谁也看不到. This was so before.
- Library, sync and plan editing: nothing built this round. Editing waits for the owner at 17:00.

## Round 41 · 2026-12-30 · View-only library, privacy wording, wall-push tip (still build 31)

Brief: BRIEF41. **Not uploaded to TestFlight.**

**For tonight:** the unsigned Release archive is `build/Round41-31-unsigned.xcarchive`, 1.0.0 (31), finished 13:22 EST. It holds Rounds 39 to 41. Its Windows, VoiceLines and WindowMotion files are byte-identical to the source. **Do not use** `build/ParentStrength-unsigned.xcarchive` from 11:44, which has none of these rounds. Signing, export and upload are still to do.

### Library

- Codex's library40.patch: four new files applied, FamilyViews.swift merged by hand because its context had moved.
- Two ways in on page 70: first item of the menu, visible without scrolling on SE, and the button below the family.
- View only: 15 movements with a guide, 23 names as plain text. It receives no person, record, consent or plan, and saves nothing. The note that no professional has reviewed the guides comes before the demonstration.
- Titles follow the Round 40 names. Old and new names find the same movement. Both are tested.
- A phone with no family connected yet shows page 72, which has no way in. Codex's plan leaves that page alone, and so did this round.

### Words

[COPY41.md](COPY41.md) lists what was taken from REVIEW40, what was not, and why. Keys in Windows.json are unchanged. tools/v41/layouts.py is now the last step of tools/v28/compile.py.

- Consent names what is shared, says discomfort is not given to the family, that later members need approval, and that it can be turned off. On SE these lines now show without scrolling for several people too.
- Missing records are never read as not training. 还没有 and 练了 0 次 are gone from the family pages, and from the consent preview.
- A failed read says 现在看不到新记录, not 没有网, and shows the last known day.
- Safety pages were not touched.

### Tips in the preview before a set

- **Wall push, fixed.** Tip one second earlier, figure half a second later. The voice now ends before the figure pushes away. Round41Tests checks cue, full-motion frame and Reduce Motion frame for all eight seconds, in all six plans. The name line has 0.55 s to spare by estimate.
- **Rowing, not changed.** The voice cannot reach 手肘往后拉 before about second 4, and the pull cannot end later than second 4. Retiming alone cannot fix it. Proposal for Round 42: make the tip about posture only. It contains a safety cue, so both sides must agree.
- Dose, totals and voice lines are unchanged.

### Validation

- 165 unit, 20 UI and 51 engineering tests passed on the final source. Library 1080, 1380, 1380, 300. Signing settings and git diff --check passed.
- UI tests ran on four simulators, the library test on both 393×852 and SE.
- [Captures](validation/round41/README.md) on both sizes were looked at. The Mac was muted and nothing was played.

### Open

- With the voice off, tips such as 抽筋就坐下 do not appear on the training screen. This was so before. Proposed for Round 42.
- Not heard, not on a real iPhone, not tried by an elder. The guides have no professional review.
- Owner, 17:00: may children change a parent's plan after one revocable consent per person? The same for coaches? Which country do the parents live in?

## Round 46 · 2026-12-30 · Feedback, page 72 library, muted tips, feedback wording (build 32)

Brief: BRIEF46 and BRIEF46B. **Not uploaded to TestFlight, not signed.**

**For tonight:** the unsigned Release archive is `build/Round46-32-unsigned.xcarchive`, 1.0.0 (32), finished 16:05 EST. Build number **32 is reserved** for tonight's upload. As in earlier rounds it is given when archiving (`BUILD_NUMBER=32`), and the project default stays 1. Signing, export and upload are still to do.

### What went in

- Codex's five patches, in order, without conflicts: feedback, page 72 library, muted preview tips, lifecycle, lifecycle fix.
- After the check-in, 说说感受 is optional. One of four answers, for the whole workout or one movement. Pain is a category only. Answers stay in a file on this phone.
- **Wording fix (CZ, reversible):** the sheet said answers can be seen in this phone's library, which is wrong for elders. It now says 练习已保存。回答只保存在这台手机上，家里人查看的功能还没开放。 Nothing else about feedback changed.
- With the voice off, eight previews show their tip. Rowing stays out until the review on December 31.
- Safety pages, safety cues and voice files were not touched.

### Validation

- 193 unit, 32 UI and 51 engineering tests passed: 20 existing UI tests and 12 new ones. Each new one passed on both iPhone 16e and iPhone 17 Pro Max.
- The first run of the new tests had failures in two of them. Both were mistakes in the test: it stopped before the first set, which rightly records nothing, and it looked for the wrong home button on a second workout.
- Two of the twelve write to the real store and are skipped unless `TEST_RUNNER_REAL_STORE=1` is set. The second also needs the feedback file damaged by hand first.
- With a damaged feedback file the sheet says it could not save, the workout is still saved, and the damaged file is left as it was.
- Library 1080, 1380, 1380, 300. Signing settings and git diff --check passed.
- [Captures](validation/round46/README.md) on both sizes were looked at. No text was cut off, including at the largest size. The Mac was muted and nothing was played.

### Open

- **In a release build nobody can read the feedback on a new phone.** The elder's screens have no way into the history. The owner decides who may read it.
- The 375×667 layout (SE) was not captured, because that simulator was deleted. By its coordinates the page 72 button clears its neighbours.
- At the largest text size the page 72 buttons, the tip and most of the completion page keep their normal size. The feedback sheet and the library grow, and need scrolling.
- The first answer adds a line, 已记下, which moves the four buttons down by about half a button.
- After a damaged file, every later answer also fails. Nothing in the app repairs it.
- All 103 voice lines still use system speech; no recordings exist.
- Not heard, not tried with VoiceOver, not on a real iPhone, not tried by an elder.

## Round 47 · 2026-12-30 · Feedback buttons stay still, damaged feedback file recovers (still build 32)

Brief: ROUND 47, 16:19 EST. **Not signed, not exported, not uploaded.**

**For tonight:** the unsigned Release archive is `build/Round47-32-unsigned.xcarchive`, 1.0.0 (32), finished 16:51 EST from the source in this round's commit. It replaces the Round 46 archive, which was deleted after this one succeeded. `BUILD_NUMBER=32` was given to tools/archive.sh; the project default stays 1.

### What changed

- **Buttons (FeedbackViews.swift).** The status line and 删除这条反馈 always keep their space, sized for the longest status, so answering, deleting or a failure does not move the four answers. The Round 46 sentence is unchanged.
- **Damaged file (LocalFeedback.swift).** When a file can be read but is not a valid ledger, the next answer renames it to `<profile>.json.damaged-<UUID>`, bytes unchanged, and starts a new file. Opening the sheet or launching the app never renames anything.
- Any other read error, such as a locked phone, still fails and leaves the file alone, because it may be healthy.
- **Decision:** a set-aside file may hold pain answers, so it is deleted with its person (FeedbackLifecycle.swift).
- Four earlier tests required every later answer to fail. They now require the damaged bytes to be kept and the answer to be saved.
- Who may read feedback, voice files and safety pages were not touched.

### Validation

- 195 unit and 51 engineering tests passed. 33 UI tests: 20 existing on iPhone 17 Pro and 11 of the 13 in Round46UITests on iPhone 17 Pro Max, including the new testAnswersDoNotMove. The damaged-file test passed on the real store of iPhone 16e; testRealStore1Records was not run again.
- On that phone the damaged bytes were found set aside and the new answer was in the new file.
- testAnswersDoNotMove and four others also passed in the 375×667 window on iPad mini.
- Library 1080, 1380, 1380, 300. Signing settings and git diff --check passed.
- [Captures](validation/round47/README.md) were looked at. The Mac was muted and nothing was played.
- Disk: 15 GiB free before, 13 GiB at the lowest reading, 13 GiB after deleting test bundles, DerivedData and the Round 46 archive.

### 375×667

- Page 72, both muted tips and the completion page: nothing cut off, nothing overlapping.
- Feedback sheet: no text cut off, but it opens with the fourth answer, 喜欢, half below the edge. It scrolls. The space reserved this round adds to this. Not changed tonight.

### Open

- **Largest text size, report only.** These do not grow: the page 72 buttons, the muted tip, 好的 and most of the completion page, and the feedback sheet's title and 关闭. The feedback sheet now shows a gap of about two lines under the status there.
- With a damaged file the sheet opens saying 反馈没存好 before any answer is given. The next answer clears it. Earlier answers in that file are kept but not shown anywhere.
- Set-aside files are not pruned when only one workout is deleted, since they cannot be read.
- Who may read the feedback is still the owner's question.
- Not on a real iPhone or a real SE, not tried with VoiceOver, not tried by an elder.

## Round 48 · 2026-12-30 · All four feedback answers fit on SE (still build 32)

Brief: BRIEF48B. The first attempt had no access to this repo and changed nothing. **Not signed, not exported, not uploaded.**

**For tonight:** the unsigned Release archive is `build/Round48-32-unsigned.xcarchive`, 1.0.0 (32), finished 17:45 EST from the source in this round's commit. It replaces the Round 47 archive. `BUILD_NUMBER=32` was given to tools/archive.sh; the project default stays 1.

### Owner decisions, 17:04

- **Feedback visibility: B.** The elder actively shows this session. No family viewing is built yet, so the sentence about this phone only stays true and unchanged.
- **Voice feedback: B.** Say a category, then tap to confirm. No recording, no transcript. Future, not this round.
- The parents are in China.
- The Mac mini becomes a simple server later, not now. Login is deferred.
- The owner is looking for the privacy reviewer. Coach permissions come later.
- Posture check is a far-future plan. Do not build it.

### What changed

- **FeedbackViews.swift.** Spacing above the answers is 8 points instead of 14. The failure line uses body size, like the line above it, so it takes one line at 375 points and the reserved space is one line shorter.
- Answer buttons keep their size and spacing. The space for the status and for 删除这条反馈 is still always reserved, so the Round 47 fix holds.
- **Round46UITests.swift.** testAnswersDoNotMove and the damaged-file test now also require all four answers to be on the screen without scrolling. Captures use the whole screen, because app captures of the iPad window were cropped.

### Validation

- 195 unit, 33 UI and 51 engineering tests passed. UI: 20 existing and all 13 in Round46UITests, including both real-store tests.
- In the 375×667 window: testAnswersDoNotMove, testWholeWorkoutAndOneMovement, testLargestTextFeedback and both real-store tests. The fourth answer ends about 23 points above the edge.
- The new check fails on the Round 47 layout, on 喜欢, and passes on this one.
- After the other UI suites had passed, only the capture line in the test file changed. The three 375×667 tests were run again after that; the others were not.
- Library 1080, 1380, 1380, 300. Signing settings and git diff --check passed.
- [Captures](validation/round48/README.md) were looked at. The Mac was muted.
- Disk: 13 GiB free before, 10 GiB at the lowest reading.

### Open

- **Largest text size, report only, unchanged:** the sheet's title and 关闭 barely grow, and the gap of about two lines above the answers is still there. The answers need scrolling at that size.
- 删除这条反馈 is below the edge on SE and needs scrolling.
- Text sizes between normal and largest, and an SE with Display Zoom (320 points wide), were not checked. Scrolling may be needed there.
- Not on a real SE or any real iPhone, not tried with VoiceOver, not tried by an elder.

## Round 49 · 2026-12-30 · Build 32 uploaded to internal TestFlight

Uploaded 硬朗 1.0.0 (32) once, at 17:55 EST. The code is that of 5e30b3be; no code changed this round. **Delivery UUID 43527650-b5b0-493c-8aa1-ea564009237c**, as named in Xcode's ContentDelivery.log.

### Method

Same as Rounds 29, 31 and 34, from `build/Round48-32-unsigned.xcarchive`. The direct signed archive was not retried.

1. Copied the archive and gave the copy an ad hoc signature with the project's entitlements and the team and app IDs (`build/29.entitlements`).
2. Exported locally with automatic signing (`build/Local29.plist`), which signed it with Apple Distribution. Put that app in `build/Round49-distribution.xcarchive` and checked it there.
3. Uploaded that archive with `build/Round29.plist`: app-store-connect, upload, automatic, testFlightInternalTestingOnly true, manageAppVersionAndBuildNumber false.

### Checked before upload

Log: `build/verify49.log`.

| Check | Result |
| --- | --- |
| Bundle | com.coulsonz.ParentStrength |
| Version | 1.0.0 (32) |
| aps-environment | production |
| CloudKit | Production, iCloud.com.coulsonz.ParentStrength |
| get-task-allow | false |
| codesign --verify --deep --strict | passed, Apple Distribution, team 2S88CT9GG2 |
| Windows.json, VoiceLines.json | byte-identical to the source |
| Voice | 103 cue keys, no recording files in the bundle or the source; system TTS, as designed |
| Compared with the unsigned archive | only the signature, the profile and Info.plist's TFInternalTestingOnly marker differ |
| Source files newer than the archived binary | none |

### Upload log

`build/upload32.log`:

```
2026-12-30 17:55:37.630 Progress 99%: Uploaded package is processing.
2026-12-30 17:55:37.839 Progress 99%: Upload succeeded.
Uploaded ParentStrength
** EXPORT SUCCEEDED **
```

The process and thread IDs are left out of the first two lines. Only warning: 90725, uploads need the iOS 27 SDK from April 2027.

**Last verified state: accepted, Processing.**

### Not verified

- That processing finished, that build 32 is available to internal testers, and who is assigned to it. The upload log does not show any of these.
- Installing and using it on the owner's phone.
- The open points of Round 48 still apply.

No invitations, tester changes, external testing, App Review, release, or account, agreement or payment changes. No simulator, TTS or audio. No tests were run this round; the results in Round 48 stand. Disk: 13 GiB free before, 12Gi after.

## Round 59 · 2026-12-30 · Serena's voice for all 103 lines, build 33 on internal TestFlight

The owner chose Serena at 22:42 EST. All 103 lines in VoiceLines.json now have a recording. **硬朗 1.0.0 (33) was uploaded once, at 23:38 EST. Build ID 35360aef-cf89-4b62-877d-7f16f7013d3a. Last verified state: PROCESSING, no errors**, from Xcode's ContentDelivery.log right after the upload.

The feedback patches of Rounds 55 and 57 are not in this build. No line's text changed.

### Not Serena yet

These spoken texts are not among the 103 lines, so the app still says them with the system voice. **The owner will hear two voices.**

- **Before every workout**, the checklist: 先准备好这几样。椅子靠墙放稳……
- 慢慢收好，歇一歇。 after resting early, and 好，咱们再做一次。(先练右边。) after taking back a skip outside a repetition exercise.
- 脚尖点地 and 扶桌侧步, only for people who unlocked them: ten texts, two names and eight movement cues.
- The greeting with the person's own name, in the family pages.

### Recordings

| | |
| --- | --- |
| Model | mlx-community/Qwen3-TTS-12Hz-1.7B-CustomVoice-6bit, the Round 54 copy, mlx-audio 0.6.13 |
| Settings | preset serena, chinese, no style instruction, the model's defaults (temperature 0.9, top_k 50, top_p 1.0, repetition penalty 1.05), max_tokens 400, seed 5900 + take |
| Text | VoiceLines.json as it is. Lines without a final mark got a 。 for the model only |
| Editing | silence cut at both ends, short fades. No words cut, no speed change |
| Loudness | -18 LUFS, limiter at -2.3 dBTP, at most 4.7 dB. Clips under 3 s are repeated for the measurement |
| Files | design/ParentStrength/Resources/Voice, m4a, AAC 24 kHz mono, 2.4 MB, 235 s in total |

[voice.csv](validation/round59/voice.csv) has every line: length, time slot, transcript, loudness, seed and hash. [rejected-takes.csv](validation/round59/rejected-takes.csv) has the 177 rejected takes with the reason. [tools/v59](tools/v59) has the scripts. To run them, copy the folder next to pilot54 and add whisper-large-v3-turbo as `asr` and pypinyin in `lib`; both were deleted afterwards.

### Results, measured on the final m4a files

- **Text:** Whisper large-v3-turbo heard the same sounds, tones included, in 103 of 103. In 86 the characters are also the same; the other 17 are words that sound alike, such as 坐 and 做.
- **Time:** every line ends before the next one is due. A late line would be cut off by the next. Slots come from the real schedules of all plans. Least to spare: row.pull and warm.stand.go 0.17 s, tandem.set 0.21 s. 第一次 is 0.74 s and 第二次 0.67 s in a one-second slot; the pilot's 第二次 was 1.92 s.
- **Loudness:** -18.15 to -17.92 LUFS, true peak at most -1.5 dBTP. The pilot ranged from -27.8 to -22.8.

### Recorded again

356 takes, 179 passed. 65 lines passed on the first take.

- **hello:** the first eight takes were heard with 你 at least once. Later takes with 您 in both places passed.
- **heel.next:** 22 takes were too long or unclear. The one used is 3.55 s in a 4 s slot.
- **count.3 (一):** three versions were misheard after encoding. All eight single numbers were then compared with 一 to 九; each was the best match, and in a row they were heard in the right order.
- **reach:** 坐稳 was unclear after encoding.
- 22 more lines were recorded again for pace, time or pitch. Five are still 4 to 5 semitones above the rest: warm.march, tandem.next, push.next, push.out, hinge.next.

### Code

- WorkoutController: the count-in after a pause now names count.1 to count.3. 三 is also a repetition, so either recording could have been picked.
- Round59Tests, 3 tests: one recording per line and nothing else, every recording fits its slot, the count-in uses its own recordings.
- The rest of the Round 27 lookup is unchanged: m4a, wav, mp3, then system speech.

### Validation

- 198 unit, 33 UI and 51 engineering tests passed. Library 1080, 1380, 1380, 300.
- testRealStore1Records first failed on an iPhone 17 simulator whose old data opens the family home, which has no start button. Both real-store tests then passed on a new simulator, since deleted.
- The 375×667 window was not run this round. No layout changed.
- The Mac was muted all the time and nothing was played.

### Upload

Same method as Round 49, from `build/Round59-33-unsigned.xcarchive`. Logs: `build/verify59.log`, `build/upload33.log`.

| Check on the uploaded app | Result |
| --- | --- |
| Version | com.coulsonz.ParentStrength 1.0.0 (33) |
| aps-environment, CloudKit | production, Production |
| get-task-allow | false |
| codesign --verify --deep --strict | passed, Apple Distribution, team 2S88CT9GG2 |
| Recordings | 103 in the bundle root, byte-identical to the source |
| Windows.json, VoiceLines.json | byte-identical to the source |

Only warning: uploads need the iOS 27 SDK from April 2027. No invitations, tester changes or App Review.

### Open

- **Nobody has listened to these recordings.** The checks cover words, time and loudness, not warmth, naturalness or whether the voice stays the same from line to line.
- In the tests the app is muted, so playing the files, and going from one to the next, has not been tried in the app.
- That processing finished, and that build 33 reached the testers, was not verified.

Disk: 20 GiB free at the first reading, 16 GiB at the lowest, 17Gi after cleaning up. The Round 54 pilot folder was kept.

## Round 85 · 2026-12-31 · Build 34: feedback, one 120, Serena everywhere, internal shortcuts

The owner accepted build 33 on 2026-12-31. Build 34 puts Round 62 and Round 84 on top of it and adds review shortcuts for internal builds. **The 57B stack is not in this build.** **硬朗 1.0.0 (34) was uploaded once to internal TestFlight, at 14:25 EST. Last verified state: PROCESSING, no errors.**

### Put together

- 6b3abde3, then round62-57A-plus-fix.patch (tree e2bf82ac), then round84-33-plus-voice-and-120.patch (tree 8d2c85aa). Both hashes matched, each applied once, no conflicts.
- Nothing from Rounds 53, 55, 57 alone or 64 to 88 was applied.

### Fixed in this round

- **The advice of page 32 stops with the page.** 就按红色的按钮 could still be heard on 33 or at home, where there is no red button. It now stops before saving, on 点错了, on the call button, when the app is left and when 30 minutes run out. It does not start again. The call button is never held back.
- **Page under 说说感受.** While the sheet is open, the page below cannot be read by VoiceOver or pressed.
- **Largest text.** The title and 关闭 of 说说感受 are larger there.
- **Seven recordings.** The five high ones of Round 61, 站稳 (353 Hz) and the preparation page (214 Hz, slow). Same voice, model and settings. In push.next the pauses are 0.39 s shorter so that it fits; no word was cut. Loudness stays at -18 LUFS. [voice.csv](validation/round85/voice.csv), [tools/v85](tools/v85).

| | Pitch before | Now |
| --- | --- | --- |
| warm.march | 348 Hz | 289 |
| tandem.next | 348 | 296 |
| push.next | 348 | 242 |
| push.out | 343 | 273 |
| hinge.next | 338 | 296 |
| sideSteps.still | 353 | 304 |
| place.check | 214, 14.6 s | 226, 12.9 s |

The median of Round 59 is 265 Hz. Whisper heard the same sounds in six. For tandem.next it wrote traditional characters, where the pinyin table gives 一個 another tone than 一个; the words are the same.

### Internal shortcuts (InternalTools.swift)

- **Way in:** settings, seven quick taps on the small version number below the rows. The switch is off by default.
- **While training:** one tap for the next movement. In the menu: end this part (set, rest or warm-up movement), 10 seconds on, straight to the three questions.
- **Elsewhere:** home, the three questions, the finished page with 说说感受, next companion, elder or family phone.
- **Everywhere:** delete today's records, after a question.
- Skipped time counts as done, so the finished page can be looked at. It also counts for the next plan, hence the reset.
- Hidden on 32 and 33, under every sheet and when the app is not in front. It can be dragged.
- **Isolation:** the file and its three call sites are inside `#if DEBUG || INTERNAL`. Only `INTERNAL=1 tools/archive.sh` sets INTERNAL. check-ipa.sh fails if the tools are in an app without Apple's internal-testing-only mark. See [docs/TestFlight.md](docs/TestFlight.md).

| Check | INTERNAL build | Formal Release |
| --- | --- | --- |
| Device app: marker, names and button texts | present | **none** |
| Device app: matching symbols | 248 | **0** |
| Simulator, Release: version number, seven taps, buttons | work | **not there** |

The formal app was installed over the internal one while the switch was still stored as on, and also started with `-internalShortcuts YES`. Nothing showed. [internal](validation/round85/release-internal.png), [formal](validation/round85/release-formal-settings.png).

### Validation

All muted, iOS 26.2 simulators, final code.

- Unit 217 / 217. Engineering app 51 / 51.
- UI on iPhone, 61 tests: 58 passed, 3 skipped by design. The three were then run on their own and passed: two on the real store, and testReleaseBuild on both Release apps.
- UI at 375×667 (an iPad window), 39 tests: 31 passed, 1 skipped by design, **7 failed**. All seven pass on iPhone. The four that press Home (testShowsOnlyThisWorkoutAndPutsItselfAway and three testHomeWhile…) stop there because the window stays in front. The three testInactiveWhile… swipe from the top, which opens the iPad menu bar and not Notification Center, so the app never turns inactive. Round 62 had not run these six at this size. Hiding feedback when the app is left is therefore unproven on SE.
- Two iPhone runs were cut short, by the disk guard and by another round closing the simulator; the missing tests were run afterwards. testFeedbackIsCoveredWhileAway failed once because an earlier test had left the internal switch on; it passed on a clean simulator.

**Upload.** Archived with INTERNAL=1, signed and checked locally, then sent once with testFlightInternalTestingOnly. Apple does not allow this build outside internal testing or in the App Store. Delivery UUID 1313b8e5-41c7-4973-8f72-42d713747d00. The app source is that of this commit; 119 recordings in the signed app are byte-identical to the source. Only warning: the iOS 27 SDK from April 2027. That processing finished and that testers have it was not verified. No invitations, tester changes or App Review.

Disk: about 7.2 GiB at the lowest, below the 8 GiB line for a moment at 12:41; the guard stopped the run. Other runs stayed above 8.2.

### Not fixed, and why

- **Playback failure still falls back to the system voice**, so that safety lines are never silent. So does a workout begun before build 28 and continued within 30 minutes.
- **Gap above the answers at the largest text size**, and 删除这条反馈 below the edge on SE: the space keeps the answers from moving under the finger.
- **Damaged feedback file:** the sheet opens with 反馈没存好 before any answer. It clears with the next answer. The 57B stack rewrites this part.
- Page 72 and the finished page do not grow with the largest text sizes: a layout job of its own.
- At xLarge page 86 drops its picture so that the words fit.
- The old saved dumbbell plan of Round 35 (P2-3): no version of the app makes one.
- The seven failures in an iPad window, see Validation. They need a real SE.

### Open

- **Nobody has listened to the new recordings.** The Mac was muted and nothing was played.
- Not on a real iPhone or SE, not with VoiceOver, not tried by an elder. Lock screen and calls were not tried.
- For the owner: 33 now needs one more tap to reach 120. For a professional: the wording on 32 and the heel warning in the library, from Round 84.
