# Round 31 captures

132 silent simulator captures: 66 states, each as `_pro` (393×852) and `_se` (375×667), in [app](app). Seeded demo data, `-mute YES`. No call was placed.

Reproduce after a Debug build, with PS-Pro393 and PS-SE booted: `OUT=build/tour31 bash tools/v26/tour.sh`

| Look at | Files start with |
| --- | --- |
| Change of move (finish, breathe, watch, get ready) | `21_`, `21a`, `21b`, `21c`, `21d` |
| Stand up before training | `12b` |
| Holds in seconds | `18a`–`18e`, `37a`–`37d` |
| Resume, 10 s; rowing 15 s | `31e_resume_*` |
| Stop choice with 身体不舒服, and where it goes | `31b`, `31g` |
| Pause, undo, unwell, rest | `30`, `31_`, `31d`, `32`, `33` |
| Cool-down, standing first and seated first | `21g_cooldown`, `21g_cooldown_seated` |
| Nothing chosen yet, button grey | `40_unanswered`, `42_unanswered`, `43_unanswered`, `46_unanswered` |
| Chest pain chosen on 42, then the 120 page | `42_chest_selected`, `42_chest_to_120` |
| Preparation, low volume, again today, last time | `11`, `29`, `63`, `65` |
| Settings with the family service off (as shipped) | `60_settings_no_service` |
| Role and family pages on the small phone | `72`, `73`, `74` (`_se`) |
| Second save failure, mistyped code | `87`, `91` |

`40_checkin_1`, `42_checkin_where`, `43_checkin_3` and `46_reminder` show a choice made by the script. The app opens with none.

**Correction, Round 34:** `21m_free_hinge` shows left-hand rowing, not the free hinge. The tour stopped at 525 s, inside rowing. Use `21m_free_hinge` (565 s) and `21n_free_hinge_watch` (541 s) in [Round 34](../round34/README.md).
