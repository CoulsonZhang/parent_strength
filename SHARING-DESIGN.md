# Mutual viewing and per-person consent

Joining a circle grants zero workout access. Alice can let Ben see Tuesday
while Chen sees nothing, even if Chen joined first. Ben must make a separate
decision before Alice can see his workouts. A late joiner starts with no
history and no subscription. Keep all choices off initially. Show each name,
the fields, and the dates covered before confirmation. Never infer permission
from a role, relationship, phone number, display name or invitation link.

## What ships in this repository

Release keeps invitations and uploads disabled. The design app models local
decisions per profile, member and scope. Its sample pairing service does
not establish an iCloud identity. The engineering device Debug demo uses
synthetic sessions and explicit approval for each recipient and session.
The two paths still need verified member-to-account binding before rollout.

[Apple's shared records guide](https://developer.apple.com/documentation/cloudkit/shared-records)
explains why zone membership exposes every record in that zone. The demo
resolves one iCloud account and creates an empty private read-only share in
`ParentStrength-v3-<profileUUID>.<grantUUID>`. Opening the URL or accepting the
share publishes nothing. The owner can reopen the existing invitation for
that account. No editor adds another participant to an existing zone.

The queue separates owner, profile, grant, viewer and session. Before each
upload the writer checks the sole guest's identity, acceptance and permission.
Only date, completion and active seconds plus version and routing IDs leave
the device. Withdrawal deletes one copy. Revocation cancels that grant's
queued work and deletes its zone online. Retry a failed revoke until confirmed.
A fresh invitation after deletion gets a new zone. No operation can recall
screenshots or offline copies. Old clients and out-of-band share edits remain
a risk. A participant check and record save are separate operations.

Legacy profile-wide zones are ignored and old queued approvals turn into
deletions. This cannot revoke an existing server share. Before any pilot,
retire old writers, inventory and stop old shares on each test owner account,
verify deletion from another account and require fresh choices. Never copy
the old audience or replay history.

## Scaling the circle

With N people, full mutual viewing requires N(N−1) directed grants. Four
people need 12 and ten need 90. Adding one person to N existing members
introduces up to 2N new decisions, all initially off. Store only active edges
and necessary revocation history. One review screen can collect many choices
without turning a new member into an automatic recipient.

| Approach | Cost and boundary | Recommendation |
| --- | --- | --- |
| Private zone per directed grant | Up to N(N−1) shares. Each workout needs one copy per approved viewer. Each owner manages their own shares. | Use for a small iCloud pilot. |
| One shared circle zone | N−1 invitations from the organizer. All participants can read its contents. Write access also creates moderation and integrity risks. | Use only for an expressly disclosed minimal roster. Keep summaries in separate recipient zones. |
| Authenticated relay | One membership per person, one stored summary per workout, up to N(N−1) grant rows plus session selections. Reads still scale with the authorized audience. | Prefer for larger circles, cross-platform clients or one-step joining if operations and privacy review permit. |

A relay would redeem a short-lived, single-use invite into membership only.
Bind each profile to its authenticated owner. Store a directed grant keyed by
circle, owner profile, viewer principal and scope version, with a revision,
state and effective date. Only that owner can change it. Require both parties
to be current members and check an active grant and session selection before
returning **any** rows, counts, streaks, exports or notifications. Enforce
this on the server for every read. New grants begin prospectively unless
specific past sessions are also selected. Push only a refresh hint.

On withdrawal, removal or account replacement, advance the revision,
invalidate pending writes and clear affected caches. Rejoining creates a new
membership. Reject stale revisions and clear unverified data on refresh failure.
A relay adds hosting, authentication, deletion, audit, incident response and
regional storage obligations. Review these and field minimization before
sending real records. Keep symptoms, free text and raw workouts local.

## Device acceptance before rollout

Use three distinct test accounts. Invite Ben and Chen, accept both and check
empty feeds. Publish only to Ben. Verify Chen cannot fetch the record or see
a count. Repeat with Chen joining after publication. Approve Chen separately,
withdraw Ben's copy offline, reconnect and verify Chen retains his. Revoke
Chen, retry an old write, then re-invite him and verify an empty zone. Repeat
in reverse and after account switching. Inspect shared records directly as
well as the dashboard. Record failed revocations as pending until confirmed.
