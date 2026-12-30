# Round 40 captures

Silent simulator captures of build 31 at Round 40, `_pro` (393×852) and `_se` (375×667). Seeded demo data, `-mute YES`. No call was placed.

- **20b to 20l4:** the warm-up at each timing boundary.
- **37a to 37f, 21g:** the cool-down. 37e and 37f are in the first five seconds of a stretch.
- **The rest:** pages whose words changed, listed in [COPY40-MERGED.md](../../COPY40-MERGED.md).
- **88_join_offline:** the page that showed typed digits over its own words before this round.

Reproduce after a Debug build: `OUT=build/tour40 bash tools/v26/tour.sh`. Launched directly instead, with `-demo`: invite_declined, invite_accepted, consent_several, family_trains, 37e, 37f.
