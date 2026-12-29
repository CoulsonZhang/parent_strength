# Parent Strength | Data architecture and release gates

Round 5 design, 2026-12-29. See [PROCESS.md](PROCESS.md) for measured behavior.
This is a target design. Phase 1 has two role buttons, SwiftData, a compiled
BeginnerV1 timeline, a CloudKit prototype and a local retry queue. It has no
generic migration, consent ledger, production family dashboard or erasure flow.

**Decision for the pilot.** Each elder owns their history. Training must work
without an account, network, subscription or family member. Use the same
profile IDs and plan versions for two people and two thousand. Payment grants
no data access. Use synthetic data only in the signed prototype. Round 5 disables automatic SwiftData mirroring. Before real
workouts, verify upgrade and backup behavior, recover and purge any old mirror,
and resolve the review and jurisdiction gates below.

## Identity and relationships

All IDs are opaque UUIDs unless noted. Store timestamps as UTC instants.
Keep local labels and translations out of keys. The logical model is independent
of SwiftData class names and the sync provider.

```text
ElderProfile 1 ---- 0..* FamilyCircle 1 ---- 1..* Member
     |                      |                       |
     |                      +---- 0..* ConsentRecord+ (one recipient per grant)
     |
     +---- 0..* Session 1 ---- 0..1 CheckIn
                    |
                    * ---- 1 WorkoutPlan(planID, version)
                                    |
                                    +---- 1..* ordered Step ---- 0..1 Exercise revision
```

| Entity | Keys, content and invariants |
| --- | --- |
| ElderProfile | profileID, optional verified owner principal, display label, characterID, addressForm, timezone, locale, preferences, revision. A local profile can exist unbound. Several profiles may use the same label. |
| FamilyCircle | circleID, profileID, audience, share locator, epoch, state. One active family circle per elder. A separate coach audience is optional. A recipient's household view is the union of accepted circles. |
| Member | memberID, circleID, service-scoped principal, role elder/child/coach, invitation state, joinedAt, revokedAt. Exactly one active elder owner. At most one active membership per principal in a circle. Roles apply within that circle only. |
| WorkoutPlan | (planID, version), formatVersion, locale resources, ordered steps, duration, digest, minimum reader. Published versions are immutable. |
| Session | sessionID, profileID, planID/version/digest, startedAt, endedAt, timezone at start, elapsedActiveMs, state, endReason, skipped step IDs and legacy detail, revision. At most one terminal transition. Resume checkpoints reference the session and plan. |
| CheckIn | checkInID, unique sessionID, recordedAt, difficulty, completion, optional discomfort set, revision. Unknown, explicitly none and withheld have distinct meanings. No inferred symptoms. |
| ConsentRecord | eventID, profileID, circleID, memberID, actor, purpose, fields, covered session IDs or date range, notice version, destination, decision, effective time, expiry, epoch and superseded eventID. Append grants and withdrawals privately. A missing or ambiguous grant denies publication. |

Example: two elders each invite the same two adult children. Each child sees two
independent read-only feeds keyed by (container, environment, owner, zone).
Revoking one invitation removes one feed for that child. A child can also be an
elder in another circle. Never join by kinship, phone number or display name.

### Profile preferences

Person() can have no legacy role. New and upgraded profiles default to the
stable characterID "default", independent of gender, age, address and identity.
Keep an unknown asset key on disk and render the default until its catalog
arrives. Changing the selection never changes profileID or past records.
The private sync API uses CharacterPreference in the owner's default private
zone, record name Character-<profileID>, only characterID as a user field.
It checks the expected account before fetch and save/apply. Explicit upload
or download requires the same verified profile UUID on both devices. Surface
conflicts and retry after user resolution. The selector, account binding,
automatic scheduling and replacement-phone discovery remain integration work.

addressForm is local free text chosen by the person. Empty or whitespace
means omit the vocative and comma in coaching and completion copy. This
matches DESIGN-V3 section 2's workout example, avoids assuming kinship and
leaves a neutral greeting for standalone UI. A recipient's nickname for
someone belongs to that recipient. Neither preference enters FamilySession.
SwiftData adds both fields with literal defaults. Keep roleKey for old
navigation only. Never seed preferences from roleKey.

### Plans as reviewed data

Ship a bundled, validated JSON catalog. Exercise revisions carry stable IDs,
localized names, targets, technique cues, side and equipment, and bundled image
keys. Each step has an ID, kind, duration, round, optional exercise reference,
side changes, transition and cue offsets with priority. Example fragment:

```json
{
  "planID": "beginner", "version": 1, "formatVersion": 1,
  "exercises": [{"id":"chair","revision":1,"nameKey":"chair.title","reps":[8,12],"imageKey":"01_chair_stand"}],
  "steps": [{"id":"r1-chair","kind":"work","round":1,"exercise":"chair","revision":1,"seconds":45,
             "cues":[{"at":0,"key":"chair.start","priority":"normal"}]}]
}
```

Compile to the existing timer's interval input. Reject duplicate IDs, dangling
assets or translations, unsupported formats, nonpositive durations, unsafe
ranges, out-of-step cues and duration mismatches before activation. Keep the
last validated version and all versions needed by history or a paused workout.
No executable scripts. Snapshot tests must reproduce V1's two rounds, six moves,
ten transitions and 60 + 165 + 345 + 45 + 345 + 120 = 1080 seconds. Replace
name-based image and cue switches with step IDs. Changing content creates v2.
A changed plan must never reinterpret a saved interval index.

## Storage and CloudKit boundary

1. **Owner device.** SwiftData uses cloudKitDatabase .none on device and
   simulator. The app excludes Application Support (store and queue) from
   backup at startup. CheckIn, including discomfort and difficulty, and raw
   stops remain local. Test backup exclusions and sidecars on hardware.
   Move progress from UserDefaults into protected storage before release.
   Disabling sync neither downloads outstanding imports nor deletes old data.
2. **Conditional transport.** Only after clearance for the exact fields,
   use container iCloud.com.coulsonz.ParentStrength, owner private custom zone
   ParentStrength-<profileID>, one zone-wide private CKShare per elder with
   publicPermission none. Keep SwiftData-managed zones separate. Never put
   the raw graph, membership ledger or consent receipts in the shared zone.
   No public database. Recipients enumerate sharedCloudDatabase, then consume
   zone changes. A CKShare is also a source of participant identity metadata.
   Explain that exposure before inviting.
3. **FamilySession v2.** The record name is the session UUID. The summary
   bytes contain an exact JSON object. version (integer 2), id (session UUID)
   and profileID (zone UUID) are routing and validation metadata. The three
   adherence fields are date (Gregorian YYYY-MM-DD in the start timezone),
   status (completed or partial) and durationSeconds (positive integer).
   No precise timestamps, kinship, skips, stop reason, symptoms, difficulty,
   preferences or alerts. CloudKit system timestamps and participant metadata
   can still reveal activity. The reader rejects extra keys, invalid days,
   unsupported versions and mismatched zone or record IDs.
4. **Projection.** Require explicit approval. Count running timer seconds
   including preparation and rests, flooring once at end. Exclude pause,
   resume countdown, skipped time and overshoot. Preserve elapsed time and
   start zone through checkpoints. Exclude open, left, expired, inverted or
   unmeasured sessions and unknown reasons. Only a completed timer with full
   feedback (or absent feedback with no skipped work exercises) is completed.
   All other eligible outcomes project to partial, including any early stop.
   Never interpret a missing row as inactivity or infer a symptom.
5. **Audience.** Invite named accounts, read-only. Reconcile accepted,
   pending and removed participants with the ledger before each publication.
   Everyone admitted to a zone can read its entire retained history. Show
   the existing history before adding anyone. Require approval for that
   history or create a separate projection. Publish only the intersection
   of current grants. A coach may share the family feed only under identical
   scope and explicit approval from the elder. Otherwise leave coach access
   off until a separate zone/share with reduced records and expiry or an
   enforcing backend exists. No coach writes or plan edits via family share.
   Client-side filtering cannot enforce different permissions inside a zone.

Apple documents [zone-wide access and the 100-participant share limit](https://developer.apple.com/documentation/cloudkit/ckshare)
and [owner storage quota](https://developer.apple.com/documentation/cloudkit/ckcontainer/privateclouddatabase).
An active iCloud account is required for participation. A zone is an access
boundary. A profile UUID alone is never authorization.

### Retire v1 before enabling real shares

1. Quiesce all writers, including offline builds. Suspend existing shares
   and block invites until cleanup is verified. Inventory owner zones in
   each environment with paginated reads. A v2 reader ignoring v1 cannot
   protect an old recipient. Record only IDs and cleanup state.
2. On queue open the app rewrites legacy approvals as same-account withdrawals,
   preserving pending deletes. For already published records, default to
   deletion by original zone and record ID. Only with fresh consent, cleared
   transport and verified local measurements may the owner replace the entire
   summary using the same IDs. Never patch or estimate missing duration.
   Delete records with stray sensitive columns before recreating them.
3. Retry partial failures, treat missing rows as removed, refetch and verify
   absence or exact v2 keys and bindings. Repeat after old devices reconnect.
   Purge recipient caches, review history with each invitee and issue fresh
   invitations. Keep sharing suspended if any writer or grant is unresolved.
   Prior screenshots and offline copies cannot be recalled. Remote inventory,
   cleanup and old private mirror removal are operator work, unexecuted here.

## Consent and lifecycle

- Offer separate, plain-language choices for local recording, optional sync,
  each recipient, purpose, fields, history and any overseas transfer. Preview
  the exact data. Require affirmative action by the elder, with accessible
  withdrawal on the same screen. A payer or someone tapping a profile on a
  shared phone has no authority by default. Reauthenticate for sharing,
  export and erasure. Verify any representative's authority independently.
- Revoke immediately in the local ledger, advance the audience epoch, cancel
  queued grants, remove the participant or stop sharing and reconcile server
  state. For narrower fields, remove or replace previously published rows.
  Removing a share leaves owner data. Removing a row affects every recipient.
  Keep a visible pending state until confirmed online. Re-inviting requires
  fresh consent and a review of retained records. No remote recall of
  screenshots, prior exports or offline copies. Hard expiry requires an
  online enforcement service if the owner device cannot be relied on.
- Recipient cache is memory-only. Clear on account change, failed validation,
  revoked zone or sign-out. Blank on background and require refresh before
  redisplay. Current foreground refresh runs every 60 seconds on device and
  on activation. There is no guaranteed revocation latency or push handler.
- Account change: invalidate in-flight work by generation, clear UI and cached
  identity, close the previous account's store, quarantine its outbox and
  checkpoints, verify the new account and open a separate store. Never bind
  old rows to a new principal automatically. Today only family cache and
  outbox checks exist. A failed account lookup can leave the last identity
  cached. Partitioning private history and handling mid-write changes are open.
- Replacement phone: same account, container and environment, verify owner,
  fetch any authorized private metadata and existing zones before allowing
  new profiles or publishing. Restore sensitive history from an explicit
  encrypted device transfer or approved backup, verify counts, IDs and plan
  digests, reconstruct grants and reconcile pending operations. Freeze old
  writers. If consent evidence is missing, stop sharing pending reapproval.
  Local-only data without a transfer or backup can be lost. A recipient
  feed cannot reconstruct it. Different account means explicit verified
  import and new invitations, never silent ownership transfer.
- Export by profile after reauthentication. Offer versioned JSON with plans,
  sessions, feedback, consent history and timezone semantics, plus readable
  CSV. Redact other principals. Use protected temporary files, the system
  share sheet, a sensitivity warning and cleanup after handoff. No analytics
  payloads or raw record IDs in logs.
- Erase by profile: block new writes, record a deletion intent, stop shares,
  purge exported records and zones and any old private mirror through its
  supported store lifecycle. Verify removal across devices, then clear local
  relationships, reminders, checkpoints, pending payloads, cache and temporary
  exports. Offline, remove local content promptly and keep only the protected
  minimal deletion job until confirmed. Show retry and support paths. Test
  stale clients cannot resurrect rows. Explain backup aging, legal holds and
  copies outside the app. Proposed retention is local history until deletion,
  exports until withdrawal or explicit expiry, and no persistent recipient
  history. Set and disclose concrete retention windows before launch.
- No app account today. If introduced, allow initiation of account deletion
  in the app, erase associated data except legally required retention, and
  explain subscription cancellation separately. See [Apple account deletion](https://developer.apple.com/support/offering-account-deletion-in-your-app/).

## Consistency under interruption

| Situation | Required rule |
| --- | --- |
| Training offline | Persist first. Use ContinuousClock deltas for active time. Never reconstruct elapsed time by subtracting wall clocks after restart. Resume paused after validation. Current controller pauses on gaps over 5 s and expires suspended work after 30 minutes by wall time. Treat implausible jumps as requiring confirmation. |
| Retry or duplicate tap | Assign session UUID once. Save mutation and outbox intent transactionally in the target store. Key by environment, owner, audience epoch, profile and session. Same operation ID has one effect. Acknowledge only the matching token. Reconcile after crashes between local save and enqueue in today's separate stores. |
| Edit during network write | Current file queue coalesces latest intent per account/profile/session. Failed writes back off from 5 s to 1 h and respect longer server hints. Surface quota, permissions and permanent errors for intervention. No background guarantee. Recheck grant and owner before every retry. |
| Two owner devices | Today allKeys overwrites, even after a stale offline edit. Limit pilot to one writer per profile. Target immutable event IDs, revision plus server change tag and conditional saves. Refetch conflicts. Deletion or revocation beats stale edits. Preserve competing feedback for explicit resolution. Never combine symptom sets or broaden consent by union. |
| Late replay | Keep minimal private tombstones and highest epoch until older writers are retired or forced through a full resync. Deny old epoch writes, including retries after deletion. New consent creates a new epoch. If strict enforcement across old clients is needed, move writes behind server authorization. |
| Missed changes | Replace snapshots only after all pages succeed. For scale, persist per-account database and zone tokens with applied changes, consume deletions, rescan on expired tokens, and use push only as a refresh hint. Clear unverified data on failure. |
| Clock skew | Use revisions for order and server dates for diagnostics. Keep original timestamps and timezone. Flag future or inverted dates, exclude until resolved, avoid inactivity claims while stale. Use calendar day/week math over DST. Target Monday weeks in the elder's timezone, count distinct completed days, display attempts separately. Current TrainingLog counts start days including incomplete rows. ProfileStats counts distinct shared start days including partial attempts using the supplied calendar for week boundaries. Do not compare these as one metric. |

## Migration without discarding history

1. Freeze old SwiftData schemas and a signed-build fixture per shipped version.
   Inventory each owner store, unresolved mirror imports, outbox, preferences,
   reminders and workoutProgress. Check available space. Quiesce writes and
   flush or inventory pending operations. Take a protected consistent snapshot
   with the store closed, including sidecars. Never reset on open failure.
2. Use a VersionedSchema and staged SchemaMigrationPlan. First add optional or
   defaulted fields and an ID map. Keep Person and WorkoutSession physical
   names, roleKey, original discomfort and selectedKeys for compatibility.
   Treat father/mother as editable label presets. Replace Person.find(role:)
   and role-keyed calendars, resume, profile selection and speech with UUID
   lookups. Preserve each existing profileID and sessionID. For missing IDs,
   persist one assignment per source object before any export or retry.
   Coordinate one migration writer per account. Do not let two phones assign
   independent IDs to the same legacy object.
3. In resumable batches copy all relationships, dates, skip names and counts,
   preferences, feedback and open sessions to a protected destination.
   Pin known history to the bundled V1 digest. Preserve unknown versions
   and raw fields for repair. Translate old single discomfort only if the
   multi-select field is absent. Preserve nil end reasons and mark any
   derived interpretation. Attach checkpoints by session ID or unambiguous
   original profile, otherwise offer recovery. Keep orphans and duplicate
   UUIDs in a repair list. Never merge people because labels match.
4. Create an owner membership per confirmed profile, no implied recipient
   grant. Preserve zone and record names. Inventory active shares and queued
   uploads before enabling writes. Freeze unverified grants, honor queued
   withdrawals, suspend unauthorized shares and require reconsent. Only the
   cleanup inventory should inspect legacy records. Readers require v2. Deploy additive
   CloudKit schema first. Retire old writers before removing fields or
   permitting generic labels. Splitting the old mirror requires explicit
   supported remote cleanup after verified local recovery.
5. Verify per-owner count, relationship, ID, value and plan digest parity,
   including skipped details and missing feedback. Compare canonical exports.
   Re-run twice, interrupt after each checkpoint, simulate disk full,
   duplicate imports, two same-label elders and a stale phone. Flip the store
   pointer atomically only after checks pass. On failure reopen the original
   read-only, retain the journal and retry. After new writes, replay them
   before rollback. Retire protected backups on the disclosed schedule.
   Existing disk test covers only Round 1 to today's schema.

## Privacy and release decisions

Fitness coaching only. Avoid diagnosis, rehabilitation promises, clinical
thresholds, emergency monitoring or deductions about health from missed
workouts. Fitness positioning does not settle data classification. Treat
dizziness, pain and their proxies as sensitive health data and evaluate even
linked activity history. No advertising, sale, tracking, unreviewed analytics
or sensitive lock-screen text. Minimize crash logs and redact identifiers.
Test app switcher screenshots, shared-device access and notification privacy.

**Phase 1 release position.** Treat linked adherence as potentially personal
health information even after removing feedback. No real CloudKit publication
pending documented clearance. Use synthetic accounts only. No HealthKit
integration. Minimize collection and obtain specific permission for each use.

**Own backend.** Replace FamilyStore and CKShare invitations with authenticated
membership and per-recipient grants. Enforce the v2 allowlist on ingestion
and reads, bind writes to the owner and current consent epoch, encrypt data
in transit and at rest, audit access without payloads and enforce expiry,
revocation and erasure including backup aging. Reauthorize the destination
and migrate only verified v2 projections. A separate service removes the
iCloud storage question only for data kept out of iCloud. Apple privacy
rules and jurisdiction review still apply. Difficulty and discomfort stay
local. Any later expansion requires a separate purpose, review, consent
and new schema, with no automatic upload of old check-ins.

**Apple gate.** [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
5.1.3(ii) prohibits personal health information in iCloud. Consent and private
zones do not cure this. Disable sensitive mirroring, review file backup and
old cloud copies, and obtain a documented classification for each proposed
field before any real sync. If uncertain, stay local. Review safety and
fitness claims under 1.4, app completeness under 2.1, privacy under 5.1 and
any future digital subscription under 3.1. Provide in-app and listing privacy
policy links, actual collection and sharing disclosures, retention, withdrawal,
deletion and reviewer instructions with synthetic data. Check [App Privacy
details](https://developer.apple.com/app-store/app-privacy-details/) and
required-reason API declarations including UserDefaults. Remove demo entry
points and unfinished family affordances for distribution. Check emergency
numbers and localization for each market.

**Mainland China gate.** Treat a mainland elder granting someone abroad
remote access as a potential outbound transfer, including viewing without a
download. Map data flows, operators, storage regions, support access, overseas
recipients and sub-processors. Verify account-region interoperability on test
accounts. Never infer lawful routing from iCloud sign-in. Keep overseas sharing
off if location, classification or legal mechanism is unresolved.

- Have PRC counsel determine scope, the personal/family affairs exception
  versus the commercial operator, extraterritorial duties and any local
  representative obligation. Under the [PIPL](https://www.cac.gov.cn/2021-08/20/c_1631050028355286.htm)
  review Arts. 3, 15-17, 23, 28-30, 38-40, 44-47, 53, 55-56 and 72.
  Document necessity, safeguards and impact on rights. Provide accessible
  Chinese notices with recipient name, contact, purpose, means, categories
  and overseas rights procedures. Capture separate applicable consents for
  sensitive processing, third-party disclosure and export. Support access,
  correction, withdrawal and erasure. Complete the required impact assessment
  before processing and retain assessment reports and processing records for
  at least three years where Art. 56 applies. Separate compliance evidence
  from workout history.
- Under [CAC cross-border provisions, Arts. 5-10](https://www.cac.gov.cn/2024-03/22/c_1712776611775634.htm)
  and [CAC guidance](https://www.cac.gov.cn/2026-09/11/c_1790876549989064.htm),
  check exemptions, critical infrastructure and important data first.
  For ordinary non-critical operators absent an exemption, count people
  cumulatively since January 1. Sensitive exports below 10,000 people
  generally require a standard contract or certification, at 10,000 or more
  a security assessment. For non-sensitive data the corresponding lower
  and upper thresholds are 100,000 and 1 million. The small non-sensitive
  volume exemption cannot be assumed for symptoms. Consent alone is
  insufficient. Recheck rules and territorial exceptions before deployment.

## Capacity, cost and exit

The limiting factors here are policy, access scope, owner quota, throttling
and repeated full reads. The current foreground loop lists zones and rereads
each from the beginning once per minute. At 3 sessions/week for 2 years,
2 elders x 312 rows x 1 KiB is about 624 KiB per refresh per viewer before
overhead. Thirty refreshes cost about 18.3 MiB each day per viewer. First
implement delta tokens, bounded history, batching and backoff. Measure page
counts, launch impact, retry age and revocation lag without logging content.

Proposed engineering triggers, independent of Apple's participant ceiling:

- Start backend evaluation immediately if health classification rules out
  iCloud for required sharing, regional controls are unavailable, Android
  or web access is required, or per-recipient fields, reliable expiry,
  independent audit or server-enforced revocation become requirements.
- Reassess after delta sync if online p95 refresh exceeds 5 s, over 1% of
  online writes remain pending after 24 h for a week, or a circle needs
  80 participants. Instrument before deciding. No measured production SLA.
- Private CloudKit pilot budget assumes no incremental server invoice,
  excluding developer membership, user storage, devices and engineering.
  For 1,000 elders at 3 sessions/week, 2 KiB per entry yields about 305 MiB
  of raw events/year before indexes and backups. [Supabase Pro](https://supabase.com/pricing)
  starts at USD 25/month. Budget roughly USD 25-100/month for a small
  single-region pilot including headroom for compute, logs and backups.
  Excludes staff, legal work, regional hosting, regulated features and
  outbound traffic over allowances. Verify pricing, residency, contracts
  and eligibility before selecting any vendor.
- Keep a transport protocol around opaque IDs, versioned projections and
  consent epochs. For a backend, authenticate principals, enforce row-level
  policies by active membership and grant on every read, project allowed
  fields server-side, deny recipient writes and test isolation across
  families. Keep service keys off devices. Import only reauthorized data
  from the owner, reconcile IDs and hashes, shadow-read with synthetic data,
  cut over one writer at a time, then revoke old shares and verify purge.
  On failure freeze publication and reconcile the journal before reverting.
