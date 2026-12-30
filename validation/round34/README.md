# Round 34 captures

146 silent simulator captures: 73 states, each as `_pro` (393×852) and `_se` (375×667), in [app](app). Seeded demo data, `-mute YES`. No call was placed.

Reproduce after a Debug build, with PS-Pro393 and PS-SE booted: `OUT=build/tour34 bash tools/v26/tour.sh`

| Look at | Files start with |
| --- | --- |
| Chest pain on 42, then page 32; wrong tap back to 42 with both answers kept | `42_chest_to_120`, `42_to_32_back` |
| The same page with another chosen person | `42_to_32_guo` |
| 86 with 还是不舒服, the 120 page, and back to 86 | `86_live`, `86_to_32`, `86_to_32_back` |
| 65, chest pain or dizziness, then page 33 | `65_to_33` |
| Free hinge at 565 s and its 先看，别跟 step at 541 s, empty hands | `21m_free_hinge`, `21n_free_hinge_watch` |
| Small mountain on 40 after an early stop | `31f_end` |
| Numbers 1, 2, 3 from top to bottom | `11` |
| Television below 返回, new quote marks | `89_live` |
| Dumbbell on the table before and after rowing | `21e`, `21f` |
| Getting up from the chair, repaired arm | `12b_rising`, `12b_stood`, `22`, `29` |
| Window ledges | `92_live`, `94_live`, `95_live` |
| Second field clear of the button on SE | `73` |

Reduce Motion is not in these pictures. `Round34UITests.testReduceMotionReachesThePlayer` checks it on screen, with the simulator's own setting on.
