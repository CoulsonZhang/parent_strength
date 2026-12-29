# TestFlight 准备清单

日期：2026-12-29，第 14 轮。App：硬朗，`com.coulsonz.ParentStrength`，团队 `2S88CT9GG2`。

**现状：还没有上传过任何版本。** 未签名归档成功，签名归档还没试成。

本轮不能联网，**标“待核对”的 Apple 规则是凭已有知识写的**，操作时以网页为准。

## 0. 先看这三件事

1. **健康数据不能存进 iCloud（最要紧）。** App 审核指南 5.1.3(ii) 不准 App 把个人健康信息存进 iCloud，见 `DESIGN-V3.md`。不适记录已经不共享；但共享的“哪天练、练了多久、有没有做完”算不算健康信息，还没有定论，接通共享之前要弄清楚。现在的正式版不会上传训练记录，所以不影响第一次内部测试。
2. **先只做内部测试。** 正式版的家人页写着“扫码连接还在做”，外部测试要过 Apple 审核，可能被当成没做完的功能。送外部测试前，建议先接通，或先隐藏“我是家人”入口。
3. **别从 GitHub 仓库根目录上传。** 那里的归档脚本和 fastlane 打包的是旧界面，没有新首页、选人物和家人端；新界面在仓库的 `design/` 里，也还没有本轮改动。合并之前，用下面第 2 节的命令从本目录打包。

## 1. Owner 要做的，按顺序

### 1.1 让 Mac 能签名（第 13 轮留下的）

- [ ] iPhone 接上 Mac mini，点“信任”，打开 设置 > 隐私与安全性 > 开发者模式。
- [ ] 用 Xcode 打开工程，选这部手机，点运行，同意登记设备。
- [ ] 弹出钥匙串窗口时，输入开机密码，点**始终允许**。

### 1.2 在 App Store Connect 建 App

- [ ] 打开 <https://appstoreconnect.apple.com>，用付费账号登录。有待同意的协议就先同意。
- [ ] Apps > **+** > New App，按下表填：

| 栏目 | 填什么 |
|---|---|
| Platforms | iOS |
| Name | `硬朗`。这个名字要全球唯一，被占用就试 `硬朗 - 爸妈力量练习` |
| Primary Language | Simplified Chinese |
| Bundle ID | `com.coulsonz.ParentStrength`。列表里没有，说明 1.1 还没做成 |
| SKU | `parentstrength-ios`，只有自己看得到 |
| User Access | Full Access |

商标还没查清（见 `TRADEMARK-PREP.md`）。内部测试可以先用这个名字，公开上架前要定下来。

### 1.3 加测试的人

| | 内部测试 | 外部测试 |
|---|---|---|
| 谁 | App Store Connect 里的团队成员 | 任何人，用邮箱或公开链接 |
| 要不要审核 | 不用 | 第一个版本要过 Beta App Review |
| 适合 | 你自己先试 | 爸妈，不用给他们开后台账号 |

- [ ] TestFlight > Internal Testing > **+**，建“自己人”组，把自己加进去。
- [ ] 手机装 TestFlight，用同一个 Apple ID 登录，点安装。
- [ ] 每个版本 90 天后过期（待核对），到期前要传新的。

## 2. 归档和上传命令

在本目录 `~/cz-parent-strength-claude` 运行。导出设置和检查脚本借用 GPT 写好的。

```sh
cd ~/cz-parent-strength-claude
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export BUILD_NUMBER=1        # 每上传一次加 1，不能重复
GPT=~/cz-parent-strength-gpt/parent_strength
OUT=~/ParentStrength-builds/$BUILD_NUMBER; mkdir -p "$OUT"

# 1. 签名归档
xcodebuild archive -project ParentStrength.xcodeproj -scheme ParentStrength \
  -configuration Release -destination 'generic/platform=iOS' \
  -archivePath "$OUT/ParentStrength.xcarchive" \
  -allowProvisioningUpdates CURRENT_PROJECT_VERSION="$BUILD_NUMBER"

# 2. 导出，再检查签名、版本和正式环境权限
xcodebuild -exportArchive -allowProvisioningUpdates \
  -archivePath "$OUT/ParentStrength.xcarchive" \
  -exportOptionsPlist $GPT/Config/ExportOptions.plist -exportPath "$OUT/export"
$GPT/tools/check-ipa.sh "$OUT/export/ParentStrength.ipa" "$BUILD_NUMBER"

# 3. 上传，用 Xcode 里登录的账号，不需要 API 密钥
cp $GPT/Config/ExportOptions.plist "$OUT/UploadOptions.plist"
plutil -replace destination -string upload "$OUT/UploadOptions.plist"
xcodebuild -exportArchive -allowProvisioningUpdates \
  -archivePath "$OUT/ParentStrength.xcarchive" \
  -exportOptionsPlist "$OUT/UploadOptions.plist" -exportPath "$OUT/upload"
```

**这三步都还没实测，** 要等 1.1 做完。不想用命令行，也可以在 Xcode 里选 Any iOS Device > Product > Archive > Distribute App。

## 3. 出口合规

- `Info.plist` 已写 `ITSAppUsesNonExemptEncryption = false`，上传后一般不会再问（待核对）。
- 依据：代码里没有自带加密，也没有引用加密库；联网只用 Apple 系统自带的 CloudKit。
- 如果网页仍然问，选**没有使用需要申报的加密**。以后加了自己的加密或第三方加密库，要重新判断。

## 4. 测试说明草稿

### 4.1 Beta App Description，给测试的人看

中文：

> 硬朗带爸妈在家做力量练习，每次约 18 分钟。跟着语音和图片做六个动作，需要一把椅子、一张稳的桌子和一对轻哑铃。练完记一下累不累、哪里不舒服，日历上能看到哪天练过。

English:

> Yinglang guides older parents through strength practice at home, about 18 minutes per session. Voice prompts and pictures lead six exercises using a chair, a sturdy table and light dumbbells. Afterwards they note how it felt, and a calendar shows which days they trained.

### 4.2 Review Notes，给 Apple 审核的人看

中文：

> - 不需要账号，也不用登录。
> - 走一遍：选“爸爸”或“妈妈” > 选人物 > 开始练 > 回答年龄问题 > 准备物品 > 选“没有，开始训练”。
> - 准备阶段 60 秒，不能跳过；之后可以点“跳过”，几分钟内就能走到打卡页。
> - App 不做诊断，也不替代医生。练前会问有没有不舒服；满 69 岁会建议先问医生；练习中点“暂停”，再点“身体不舒服”，会提示停下并可拨打 120。
> - 训练记录存在手机本地。本版本不会上传训练记录。
> - “我是家人”页面目前只说明功能还在做，本版本不能连接两部手机。
> - 后台推送和 iCloud 权限是为家人共享准备的，本版本没有启用共享。
> - “看动作示范视频”会用浏览器或哔哩哔哩打开外部网页。

English:

> - No account or sign-in is needed.
> - Walkthrough: choose 爸爸 (Dad) or 妈妈 (Mom) > pick a companion > 开始练 (Start) > answer the age question > prepare the items > choose 没有，开始训练 (Nothing wrong, start).
> - The 60-second preparation cannot be skipped. After that, tap 跳过 (Skip) to reach the check-in within a few minutes.
> - The app does not diagnose and does not replace a doctor. It asks about symptoms before every session and suggests seeing a doctor first at age 69 or over. During a session, 暂停 (Pause) then 身体不舒服 (I feel unwell) tells the user to stop and offers a call to 120, the emergency number in mainland China.
> - Training records are stored on the device. This build does not upload training records.
> - The family page (我是家人) currently only says the feature is in progress. This build cannot connect two phones.
> - The push and iCloud entitlements are for family sharing, which is not enabled in this build.
> - 看动作示范视频 (Watch demo video) opens an external web page in the browser or the Bilibili app.

审核联系人的姓名、电话、邮箱由 owner 填。

### 4.3 What to Test，第一个版本

> 1. 从头练完一次，听语音清不清楚、跟不跟得上。
> 2. 手机放在 1.5 米外，看倒计时和动作图看不看得清。
> 3. 中途接个电话或切到别的 App，回来能不能接着练。
> 4. 练完打卡，看日历有没有记上。
>
> 已知问题：家人查看还不能用；有几个动作还没有图。

## 5. 隐私标签草稿

标签在 App Store Connect > App Privacy 填写。据我所知，正式上架才必须填，TestFlight 可以先不填（待核对）。

### 5.1 现在这个版本：**不收集数据（Data Not Collected）**

| 数据 | 存在哪 | 会离开手机吗 |
|---|---|---|
| 训练记录、累不累、哪里不舒服 | 本地数据库，不进 iCloud 备份 | 不会 |
| 年龄回答（满没满 69 岁） | 同上 | 不会 |
| 称呼、人物 | 同上 | 不会 |
| 同意记录、没练完的进度 | 本机设置 | App 不上传；会进手机自己的系统备份 |
| 长辈名字、家人电话号码 | 子女手机的本机设置 | 同上 |

依据：上传训练记录的代码只有开发测试页在用，正式版里没有入口。App 没有广告、统计或第三方 SDK。真机会向 iCloud 查询有没有别人共享过来的记录，但不会写入。

### 5.2 接通家人共享之后：要重新填

先解决第 0 节第 1 条，再按 Apple 对“收集”的定义判断。数据存在长辈自己的 iCloud，我们看不到，**可能**仍算不收集。如果判断要申报，用这一版：

| 栏目 | 填 |
|---|---|
| 数据类型 | Health & Fitness > Fitness：哪天练、练了多久、有没有做完 |
| 用途 | App Functionality |
| 是否关联身份 | 是 |
| 是否用于追踪 | 否 |

不适和累不累不共享，不用申报。同意页、隐私标签、隐私政策三处的说法必须一致。

### 5.3 隐私政策

- [ ] 要一个能打开的网址。正式上架必填，外部测试可能也会要求（待核对）。
- [ ] 内容至少写：数据存在本机、共享了哪三样、怎么停止共享、怎么联系我们。网页还没写。

### 5.4 隐私清单

已加 `PrivacyInfo.xcprivacy`，申报了 UserDefaults（原因代码 `CA92.1`）。缺这个文件，上传可能被退回。

## 6. 上传前最后核对

- [ ] 打包的是新界面：装上后首页有人物和窗户。
- [ ] 构建号比上一次大。
- [ ] `check-ipa.sh` 通过，推送和 CloudKit 都是正式环境。
- [ ] 真机完整练过一次。模拟器测不出音量、来电、锁屏和真实推送。
- [ ] 接通家人共享之前：把 CloudKit 的开发结构部署到 Production。TestFlight 用的是正式环境，不部署会读写失败。
