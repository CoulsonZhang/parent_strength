# 素材清单，给 GPT

第 25 轮，2026-12-29，Claude。**界面照 `mockups/v22`，动作照 `mockups/v24`，“家人陪过了”四屏照 `mockups/v25/00_companion.png`。** 图、位置、尺寸都在这里，不用猜。

## 1. 先看这几个文件

| 文件 | 是什么 |
|---|---|
| `assets/v25/HardyAssets.xcassets` | 全部图片，整个拖进 Xcode，编进 App 约 144 MB。每组一个文件夹，名字全局不重复 |
| `assets/v25/ASSETS-FULL.csv` | 每张图一行：名字、尺寸、倍率、状态、裁边 |
| `assets/v25/placements/marks.json` | 45 屏每一个字、按钮、图标、印的位置、字号、颜色，Pro 和 SE |
| `assets/v25/placements/scenery.json` | 每一屏用哪幅窗景、哪间屋，怎么叠，山长多高 |
| `assets/v25/placements/figures_side.json`、`figures_back.json` | 跟练人物怎么放，新动作几秒换一张 |
| `assets/v25/placements/gate.json` | “家人陪过了”四屏 |

## 2. 名字

- **人物** `<who>`：`lan guo min qiang yue song zhen bo`，和 `Person.characterID` 一样。
- **节气** `<TT>`：`00` 小寒 到 `23` 冬至，和 `SolarTerm` 的顺序一样。
- **`_se`**：只给 iPhone SE，2 倍图。没有 `_se` 的是 3 倍图；没有 `_se` 版本的，两种手机都用它。
- **帧**：动作是 `_0` 到 `_8`，0 是起始，8 是用力。

## 3. 怎么叠

从下往上：`view_`（天、太阳、旧山）→ `today_`（今天的红山）→ `room_`（窗台、墙、地）→ 家具和人 → 字和按钮。

- **红山**往下移 `窗景高 × 0.5 × 1.04 × (1 - 长了多少)` pt，再裁到窗景的框里。没练就不画。
- **跟练人物**是整幅 393 × 612 pt，直接盖上去。**所有 `window_` 图都不要镜像，** 左右各有一套，包括 `row_left` 和 `hold_left`。
- **旧图要换掉：** `window_view`、`window_today`、`window_room`、`term_*`、`v3_*`、`0X_*_start/effort`。`window_min_*` 名字没变，直接覆盖。
- **按钮和卡片用代码画，** 数值在 `marks.json` 的 `tokens`。

## 4. “家人陪过了”

| 屏 | 什么时候出现 | 选了以后 |
|---|---|---|
| 80 旁边有人陪吗？ | 已经在练 23 分钟版，这次第 2 轮可以换 35，还没确认过。放在“准备东西”后面 | 有人：这次第 2 轮用 35。没有：照旧用 18，**过 7 天再问** |
| 81 站得稳吗？ | 上面选了“有人”，并且真的做了 35。放在打卡第 3 问后面 | 稳：记下 35 已确认和日期。不稳：不记，过 7 天再从 80 问起 |
| 82 桌边够走两小步吗？ | 35 确认后又做过至少 2 次。B 套第一次要换 36 时，先问 80，再问这一屏 | 够：这次用 36，练完再问 81，“点脚”换成“侧步”。不够：继续用 35 |
| 83 要人陪的动作 | 设置里多一行“要人陪的动作”，**确认过一个以后才出现** | 点“会做”，改成“先不做”，马上生效。改回来要重新从 80 走一遍 |

- **没有记录、数据坏了、换了手机同步不到：一律当没确认，用 18。**
- 上次因为头晕或不舒服停下，确认作废，重新问。
- 站在旁边的人用 `prop_stand_<who>`：平时是 `yue`，长辈自己选了 `yue` 就换 `qiang`。
- `seatedTurn`（坐着转上身）的图都有，**仍然不能进任何计划，** 等专业人员看过。
- “7 天”“至少 2 次”是我定的，没有依据，请专业人员看动作时一起看。

## 5. 新动作和时间

`assets/v25/WindowMotion.json` 直接替换 App 里的同名文件，多了 5 段：

| 键 | 用在 | 说明 |
|---|---|---|
| `marchStep` | 热身第 1 个，原地踏步 | 以前只有一张不动的图 |
| `tableHinge` | 热身第 4 个，扶桌弯髋 | 以前没有图 |
| `stand.slow` | 热身第 5 个，慢慢坐站 | 用椅子起立的图，照着点号前面取名 |
| `freeHinge`、`freeHingeEmpty` | 4 号弯髋，拿哑铃和空手 | 一次 7 秒。以前没有图 |

左手划船用 `window_<who>_row_left_<n>`，时间和右手一样。

**看动图：** `mockups/v25/motion_new.gif`。

## 6. 对图时要知道的

我只用这批图和位置，把 45 屏（Pro 和 SE 共 85 个）重新拼了一遍，和效果图逐点比：**平均 0.63% 的点不一样，** 几乎都是细边。拼图在 `mockups/v25/rebuild/`，可以直接拿来和你的截图比。重跑：`python3 tools/v25/rebuild.py`。

这几处本来就对不上，不用追：

| 地方 | 差多少 | 原因 |
|---|---|---|
| 74 扫码 | 5.9% | 二维码由 App 生成 |
| 22、23、24、29 跟练 | 2% 到 2.9% | 效果图画在两帧中间，划船也换过新图。用同一帧比，是 0.3% 到 0.9% |
| SE 的宽度 | 没比过别的机型 | 只有 393 和 375 pt 两种宽。402、430、440 pt 的手机，图要按宽度放大，**上面的画和下面的按钮分开放** |

**字体：** iOS 没有自带宋体粗字，所以“上午好”“歇一歇”和月份做成了图 `word_*`。换别的字，要重新出图。


## 7. 全部图片

`<n>` 是数字，`<TT>` 是节气，`<who>` 是人物。逐张的名字在 `assets/v25/ASSETS-FULL.csv`。

### faces

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `face_<who>` | 8 | 80 × 76 | 3x |  |
| `face_<who>_row` | 8 | 58 × 58 | 3x |  |
| `face_<who>_se` | 8 | 78 × 72 | 2x |  |

### figures_back

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `window_<who>_seatedTurn_left_<n>` | 72 | 393 × 612 | 3x | 9 种，见 CSV |
| `window_<who>_seatedTurn_right_<n>` | 72 | 393 × 612 | 3x | 9 种，见 CSV |
| `window_<who>_sideSteps_<n>` | 72 | 393 × 612 | 3x | 9 种，见 CSV |
| `window_<who>_toeTaps_left_<n>` | 72 | 393 × 612 | 3x | 9 种，见 CSV |
| `window_<who>_toeTaps_right_<n>` | 72 | 393 × 612 | 3x | 9 种，见 CSV |
| `window_<who>_weightShift_left_<n>` | 72 | 393 × 612 | 3x | 9 种，见 CSV |
| `window_<who>_weightShift_right_<n>` | 72 | 393 × 612 | 3x | 9 种，见 CSV |

### figures_side

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `window_<who>_calfStretch_left_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_calfStretch_right_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_chestOpen_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_fingerMarch_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_freeHingeEmpty_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_freeHinge_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_heel_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_hinge_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_hold` | 8 | 393 × 612 | 3x |  |
| `window_<who>_hold_left` | 8 | 393 × 612 | 3x |  |
| `window_<who>_march` | 8 | 393 × 612 | 3x |  |
| `window_<who>_marchStep_left_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_marchStep_right_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_neckBackStretch_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_push_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_row_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_row_left_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_seatedHamstring_left_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_seatedHamstring_right_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_sit` | 8 | 393 × 612 | 3x |  |
| `window_<who>_stand_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_tableHinge_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_tandem_left_<n>` | 72 | 393 × 612 | 3x |  |
| `window_<who>_tandem_right_<n>` | 72 | 393 × 612 | 3x |  |

### hills

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `hill_much_<n>` | 3 | 96 × 58 | 3x | 3 种，见 CSV |
| `hill_slope_<n>` | 4 | 96 × 58 | 3x | 4 种，见 CSV |

### icons

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `icon_back` | 1 | 26 × 26 | 3x |  |
| `icon_bell` | 1 | 31 × 31 | 3x |  |
| `icon_cal` | 1 | 28 × 28 | 3x |  |
| `icon_dev` | 1 | 31 × 31 | 3x |  |
| `icon_fam` | 1 | 31 × 31 | 3x |  |
| `icon_gear` | 1 | 28 × 28 | 3x |  |
| `icon_link` | 1 | 28 × 28 | 3x |  |
| `icon_next` | 1 | 26 × 26 | 3x |  |
| `icon_no` | 1 | 30 × 30 | 3x |  |
| `icon_pause` | 1 | 28 × 28 | 3x |  |
| `icon_phone` | 1 | 34 × 34 | 3x |  |
| `icon_play` | 1 | 28 × 28 | 3x |  |
| `icon_plus` | 1 | 28 × 28 | 3x |  |
| `icon_sad` | 1 | 28 × 28 | 3x |  |
| `icon_sound` | 1 | 32 × 32 | 3x |  |
| `icon_yes` | 1 | 30 × 30 | 3x |  |

### panes

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `cloth_327x124_<n>_se` | 7 | 309 × 99 | 2x |  |
| `cloth_327x124_se` | 1 | 309 × 99 | 2x |  |
| `cloth_345x134` | 1 | 327 × 109 | 3x |  |
| `cloth_345x172` | 1 | 327 × 147 | 3x |  |
| `cloth_345x172_<n>` | 7 | 327 × 147 | 3x |  |
| `cloth_345x206` | 1 | 327 × 181 | 3x |  |
| `pane_frame_327x124_se` | 1 | 337 × 128 | 2x |  |
| `pane_frame_327x176_se` | 1 | 337 × 180 | 2x |  |
| `pane_frame_345x134` | 1 | 355 × 138 | 3x |  |
| `pane_frame_345x172` | 1 | 355 × 176 | 3x |  |
| `pane_frame_345x206` | 1 | 355 × 210 | 3x |  |
| `pane_frame_345x224` | 1 | 355 × 228 | 3x |  |
| `pane_frame_345x250` | 1 | 355 × 254 | 3x |  |
| `pane_frame_90x88_se` | 1 | 100 × 92 | 2x |  |
| `pane_frame_94x112` | 1 | 104 × 116 | 3x |  |
| `pane_ghost` | 1 | 345 × 300 | 3x |  |
| `today_pane_327x124_<TT>_se` | 24 | 309 × 99 | 2x | 24 种，见 CSV |
| `today_pane_327x176_<TT>_se` | 24 | 309 × 151 | 2x | 24 种，见 CSV |
| `today_pane_345x134_<TT>` | 24 | 327 × 109 | 3x | 24 种，见 CSV |
| `today_pane_345x172_<TT>` | 24 | 327 × 147 | 3x | 24 种，见 CSV |
| `today_pane_345x224_<TT>` | 24 | 327 × 199 | 3x | 24 种，见 CSV |
| `today_pane_345x250_<TT>` | 24 | 327 × 225 | 3x | 24 种，见 CSV |
| `today_pane_90x88_<TT>_se` | 24 | 72 × 63 | 2x | 24 种，见 CSV |
| `today_pane_94x112_<TT>` | 24 | 76 × 87 | 3x | 24 种，见 CSV |
| `view_pane_327x124_<n>_<TT>_se` | 24 | 309 × 99 | 2x | 24 种，见 CSV |
| `view_pane_327x176_<n>_<TT>_se` | 24 | 309 × 151 | 2x | 24 种，见 CSV |
| `view_pane_345x134_<n>_<TT>` | 48 | 327 × 109 | 3x | 24 种，见 CSV |
| `view_pane_345x172_<n>_<TT>` | 24 | 327 × 147 | 3x | 24 种，见 CSV |
| `view_pane_345x224_<n>_<TT>` | 24 | 327 × 199 | 3x | 24 种，见 CSV |
| `view_pane_345x250_<n>_<TT>` | 24 | 327 × 225 | 3x | 24 种，见 CSV |
| `view_pane_90x88_<n>_<TT>_se` | 72 | 72 × 63 | 2x | 24 种，见 CSV |
| `view_pane_94x112_<n>_<TT>` | 72 | 76 × 87 | 3x | 24 种，见 CSV |

### props

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `prop_chair` | 1 | 136 × 286 | 3x |  |
| `prop_dumbbell` | 1 | 73 × 36 | 3x |  |
| `prop_mug` | 1 | 60 × 51 | 3x |  |
| `prop_shadow_chair` | 1 | 150 × 13 | 3x |  |
| `prop_shadow_seated` | 1 | 157 × 13 | 3x |  |
| `prop_shadow_things` | 1 | 165 × 13 | 3x |  |
| `prop_shoes` | 1 | 114 × 55 | 3x |  |
| `prop_sit_<who>` | 8 | 224–224 × 365–385 | 3x |  |
| `prop_table_mug` | 1 | 202 × 211 | 3x |  |
| `prop_table_mug_bells` | 1 | 202 × 211 | 3x |  |
| `prop_volume_phone` | 1 | 256 × 330 | 3x |  |
| `prop_volume_phone_se` | 1 | 185 × 238 | 2x |  |

### props_gate

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `prop_gate_table_<who>` | 8 | 393 × 612 | 3x | long table with arrow, screen 82 |
| `prop_stand_<who>` | 8 | 133–147 × 447–466 | 3x | helper beside the elder, faces left |

### rooms

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `room_address` | 1 | 393 × 340 | 3x |  |
| `room_again` | 1 | 393 × 450 | 3x |  |
| `room_again_se` | 1 | 375 × 330 | 2x |  |
| `room_calendar` | 1 | 393 × 338 | 3x |  |
| `room_calendar_se` | 1 | 375 × 240 | 2x |  |
| `room_card` | 1 | 345 × 186 | 3x |  |
| `room_card_se` | 1 | 327 × 164 | 2x |  |
| `room_cardrole` | 1 | 345 × 156 | 3x |  |
| `room_cardrole_se` | 1 | 327 × 128 | 2x |  |
| `room_door` | 1 | 393 × 545 | 3x |  |
| `room_door_curtain` | 1 | 393 × 545 | 3x | in front of chair and table |
| `room_door_curtain_se` | 1 | 375 × 400 | 2x | in front of chair and table |
| `room_door_se` | 1 | 375 × 400 | 2x |  |
| `room_home` | 1 | 393 × 556 | 3x |  |
| `room_home_se` | 1 | 375 × 424 | 2x |  |
| `room_lasttime` | 1 | 393 × 380 | 3x |  |
| `room_lasttime_se` | 1 | 375 × 250 | 2x |  |
| `room_pause` | 1 | 393 × 330 | 3x |  |
| `room_pause_se` | 1 | 375 × 214 | 2x |  |
| `room_pick` | 1 | 393 × 452 | 3x |  |
| `room_pick_se` | 1 | 375 × 300 | 2x |  |
| `room_rested` | 1 | 393 × 410 | 3x |  |
| `room_rested_se` | 1 | 375 × 280 | 2x |  |
| `room_things` | 1 | 393 × 640 | 3x |  |
| `room_things_se` | 1 | 375 × 488 | 2x |  |
| `room_train` | 1 | 393 × 612 | 3x |  |
| `room_train_se` | 1 | 375 × 448 | 2x |  |
| `room_unwell` | 1 | 393 × 318 | 3x |  |
| `room_wall` | 1 | 393 × 440 | 3x |  |
| `room_wall_se` | 1 | 375 × 290 | 2x |  |

### scenery_today

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `today_again_<TT>` | 24 | 393 × 300 | 3x | 24 种，见 CSV |
| `today_again_<TT>_se` | 24 | 375 × 215 | 2x | 24 种，见 CSV |
| `today_ask1_<TT>` | 24 | 393 × 268 | 3x | 24 种，见 CSV |
| `today_ask1_<TT>_se` | 24 | 375 × 176 | 2x | 24 种，见 CSV |
| `today_ask2_<TT>` | 24 | 393 × 470 | 3x | 24 种，见 CSV |
| `today_ask2_<TT>_se` | 24 | 375 × 330 | 2x | 24 种，见 CSV |
| `today_ask3_<TT>` | 24 | 393 × 326 | 3x | 24 种，见 CSV |
| `today_ask3_<TT>_se` | 24 | 375 × 214 | 2x | 24 种，见 CSV |
| `today_done_<TT>` | 24 | 393 × 610 | 3x | 24 种，见 CSV |
| `today_done_<TT>_se` | 24 | 375 × 470 | 2x | 24 种，见 CSV |
| `today_home_<TT>` | 24 | 393 × 392 | 3x | 24 种，见 CSV |
| `today_home_<TT>_se` | 24 | 375 × 294 | 2x | 24 种，见 CSV |
| `today_pause_<TT>` | 24 | 393 × 215 | 3x | 24 种，见 CSV |
| `today_pause_<TT>_se` | 24 | 375 × 139 | 2x | 24 种，见 CSV |
| `today_rested_<TT>` | 24 | 393 × 295 | 3x | 24 种，见 CSV |
| `today_rested_<TT>_se` | 24 | 375 × 205 | 2x | 24 种，见 CSV |
| `today_train_<TT>` | 24 | 393 × 418 | 3x | 24 种，见 CSV |
| `today_train_<TT>_se` | 24 | 375 × 314 | 2x | 24 种，见 CSV |
| `today_unwell_<TT>` | 24 | 393 × 203 | 3x | 24 种，见 CSV |

### scenery_view

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `view_address_<TT>` | 24 | 393 × 225 | 3x | 24 种，见 CSV |
| `view_again_<TT>` | 24 | 393 × 300 | 3x | 24 种，见 CSV |
| `view_again_<TT>_se` | 24 | 375 × 215 | 2x | 24 种，见 CSV |
| `view_ask1_<TT>` | 24 | 393 × 268 | 3x | 24 种，见 CSV |
| `view_ask1_<TT>_se` | 24 | 375 × 176 | 2x | 24 种，见 CSV |
| `view_ask2_<TT>` | 24 | 393 × 470 | 3x | 24 种，见 CSV |
| `view_ask2_<TT>_se` | 24 | 375 × 330 | 2x | 24 种，见 CSV |
| `view_ask3_<TT>` | 24 | 393 × 326 | 3x | 24 种，见 CSV |
| `view_ask3_<TT>_se` | 24 | 375 × 214 | 2x | 24 种，见 CSV |
| `view_card_<TT>` | 24 | 345 × 108 | 3x | 24 种，见 CSV |
| `view_card_<TT>_se` | 24 | 327 × 96 | 2x | 24 种，见 CSV |
| `view_cardrole_<TT>` | 24 | 345 × 92 | 3x | 24 种，见 CSV |
| `view_cardrole_<TT>_se` | 24 | 327 × 73 | 2x | 24 种，见 CSV |
| `view_done_<TT>` | 24 | 393 × 610 | 3x | 24 种，见 CSV |
| `view_done_<TT>_se` | 24 | 375 × 470 | 2x | 24 种，见 CSV |
| `view_door_<TT>` | 24 | 393 × 351 | 3x | 24 种，见 CSV |
| `view_door_<TT>_se` | 24 | 375 × 250 | 2x | 24 种，见 CSV |
| `view_home_<TT>` | 24 | 393 × 392 | 3x | 24 种，见 CSV |
| `view_home_<TT>_se` | 24 | 375 × 294 | 2x | 24 种，见 CSV |
| `view_join_<TT>` | 24 | 393 × 186 | 3x | 24 种，见 CSV |
| `view_lasttime_<TT>` | 24 | 393 × 265 | 3x | 24 种，见 CSV |
| `view_lasttime_<TT>_se` | 24 | 375 × 175 | 2x | 24 种，见 CSV |
| `view_pause_<TT>` | 24 | 393 × 215 | 3x | 24 种，见 CSV |
| `view_pause_<TT>_se` | 24 | 375 × 139 | 2x | 24 种，见 CSV |
| `view_pick_<TT>` | 24 | 393 × 296 | 3x | 24 种，见 CSV |
| `view_pick_<TT>_se` | 24 | 375 × 193 | 2x | 24 种，见 CSV |
| `view_rested_<TT>` | 24 | 393 × 295 | 3x | 24 种，见 CSV |
| `view_rested_<TT>_se` | 24 | 375 × 205 | 2x | 24 种，见 CSV |
| `view_settings_<TT>` | 24 | 393 × 206 | 3x | 24 种，见 CSV |
| `view_things_<TT>` | 24 | 393 × 453 | 3x | 24 种，见 CSV |
| `view_things_<TT>_se` | 24 | 375 × 346 | 2x | 24 种，见 CSV |
| `view_train_<TT>` | 24 | 393 × 418 | 3x | 24 种，见 CSV |
| `view_train_<TT>_se` | 24 | 375 × 314 | 2x | 24 种，见 CSV |
| `view_unwell_<TT>` | 24 | 393 × 203 | 3x | 24 种，见 CSV |

### scrolls

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `scroll_paper` | 1 | 361 × 188 | 3x |  |
| `scroll_paper_se` | 1 | 343 × 128 | 2x |  |
| `scroll_today_<TT>_<TT>` | 72 | 271 × 154 | 3x | 24 种，见 CSV |
| `scroll_today_<TT>_<TT>_se` | 72 | 253 × 94 | 2x | 24 种，见 CSV |
| `scroll_today_<n>_<TT>` | 216 | 271 × 154 | 3x | 24 种，见 CSV |
| `scroll_today_<n>_<TT>_se` | 216 | 253 × 94 | 2x | 24 种，见 CSV |
| `scroll_view_<TT>_<TT>` | 72 | 271 × 154 | 3x | 24 种，见 CSV |
| `scroll_view_<TT>_<TT>_se` | 72 | 253 × 94 | 2x | 24 种，见 CSV |
| `scroll_view_<n>_<TT>` | 216 | 271 × 154 | 3x | 24 种，见 CSV |
| `scroll_view_<n>_<TT>_se` | 216 | 253 × 94 | 2x | 24 种，见 CSV |

### seals

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `seal_day_<n>_past` | 31 | 52 × 52 | 3x | past |
| `seal_day_<n>_past_<n>` | 31 | 42 × 42 | 3x | past |
| `seal_day_<n>_past_se` | 31 | 46 × 46 | 2x | past |
| `seal_day_<n>_today` | 31 | 52 × 52 | 3x | today |
| `seal_day_<n>_today_<n>` | 31 | 42 × 42 | 3x | today |
| `seal_day_<n>_today_se` | 31 | 46 × 46 | 2x | today |
| `seal_ink_<n>` | 8 | 70 × 118 | 3x | 8 种，见 CSV |
| `seal_term_<TT>` | 24 | 70 × 118 | 3x | 24 种，见 CSV |
| `seal_term_<TT>_<TT>` | 48 | 36–58 × 58–98 | 3x | 24 种，见 CSV |
| `seal_term_<TT>_se` | 24 | 50 × 84 | 2x | 24 种，见 CSV |
| `seal_yinglang` | 1 | 62 × 104 | 3x | first launch |
| `seal_yinglang_se` | 1 | 52 × 86 | 2x | first launch |

### words

| 名字 | 张数 | 尺寸 pt | 倍率 | 状态 |
|---|---|---|---|---|
| `word_afternoon` | 1 | 126 × 41 | 3x | 下午好 |
| `word_afternoon_se` | 1 | 102 × 33 | 2x | 下午好 |
| `word_evening` | 1 | 125 × 41 | 3x | 晚上好 |
| `word_evening_se` | 1 | 102 × 33 | 2x | 晚上好 |
| `word_month_<n>` | 12 | 59–94 × 30–31 | 3x | 12 种，见 CSV |
| `word_month_<n>_se` | 12 | 51–82 × 26–27 | 2x | 12 种，见 CSV |
| `word_morning` | 1 | 126 × 41 | 3x | 上午好 |
| `word_morning_se` | 1 | 103 × 33 | 2x | 上午好 |
| `word_noon` | 1 | 122 × 41 | 3x | 中午好 |
| `word_noon_se` | 1 | 99 × 33 | 2x | 中午好 |
| `word_rest` | 1 | 128 × 40 | 3x | 歇一歇 |
| `word_rest_se` | 1 | 104 × 33 | 2x | 歇一歇 |
| `word_slip_<n>` | 12 | 20–22 × 40–71 | 3x | 12 种，见 CSV |
