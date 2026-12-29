# Xcode 开发环境（Mac mini）

检查日期：2026-12-29。

**现状（第 13 轮更新）：模拟器开发、测试和未签名打包都能用。团队和证书已有，工程已配好；签名构建还差两样：登记一部 iPhone，以及允许命令行使用签名私钥。**

步骤和报错原文见 `PROCESS.md` 第 13 轮第 3、4 节。下面 1.2 和路线 A 的第 1、3 步已完成。团队 ID 是 `2S88CT9GG2`。第 4 节是第 12 轮的检查结果。

## 1. 需要 owner 做的事

### 1.1 切换 xcode-select（要输开机密码）

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

检查：`xcode-select -p` 应显示上面这个路径。

不做也能构建，但每个终端都要先设 `DEVELOPER_DIR`（见第 3 节），否则 `xcodebuild` 会报错。

### 1.2 准备付费的 Apple Developer Program 账号

已有就跳过。没有就到 <https://developer.apple.com/programs/enroll/> 注册。

- TestFlight 和上架需要付费账号。
- 本 App 的 iCloud（CloudKit）和推送，据我所知也要付费账号。Apple 的对照表这次没读到勾选内容，注册前请看一眼[功能对照表](https://developer.apple.com/help/account/reference/supported-capabilities-ios/)。
- 免费账号装到真机的 App，7 天后要重装。

### 1.3 让这台 Mac 能签名：两条路选一条

**推荐先走 A。** 只需登录一次，适合先在自己手机上试。以后要自动上传 TestFlight，再加 B。

**A. 在 Xcode 里登录 Apple ID（只能在图形界面做）**

1. 打开 Xcode，菜单 Xcode > Settings > Accounts，点左下角 +，选 Apple ID，登录并完成双重验证。
2. 打开 `ParentStrength.xcodeproj`，选 ParentStrength target > Signing & Capabilities。
3. 勾选 Automatically manage signing，Team 选付费的那个团队。
4. 接上 iPhone，点“信任”；在手机的 设置 > 隐私与安全性 里打开“开发者模式”。
5. 在 Xcode 里选这部手机，点运行。证书和描述文件会自动生成。

**B. 用 App Store Connect API 密钥（以后不用在 Mac 上登录 Apple ID）**

1. Account Holder 登录 <https://appstoreconnect.apple.com>，进入 Users and Access > Integrations，点 Request Access，同意条款并提交。Apple 会逐个审核。
2. 批准后进入 Team Keys，点 Generate API Key。只有 Account Holder 或 Admin 能生成。
3. 起个名字，Access 建议选 Admin，因为要自动创建证书。**这种密钥对账号下所有 App 都有效，不能只限一个 App。**
4. 下载 `.p8` 文件。**只能下载一次**，丢了只能撤销重建。
5. 放到固定位置，并限制权限：

   ```sh
   mkdir -p ~/.appstoreconnect/private_keys
   mv ~/Downloads/AuthKey_*.p8 ~/.appstoreconnect/private_keys/
   chmod 700 ~/.appstoreconnect ~/.appstoreconnect/private_keys
   chmod 600 ~/.appstoreconnect/private_keys/*.p8
   ```

6. 把 **Key ID、Issuer ID、Team ID** 告诉 Claude。前两个在 Team Keys 页面，Team ID 在 developer.apple.com 的 Membership 页面。**不要把 `.p8` 的内容发到聊天里，也不要提交到 GitHub。**

上传 TestFlight 前，还要在 App Store Connect 的 Apps > + > New App 建一条 App 记录，Bundle ID 是 `com.coulsonz.ParentStrength`。

## 2. 已装版本

| 项目 | 版本 / 状态 |
|---|---|
| macOS | 26.3（25D125），Apple 芯片 |
| Xcode | 26.2（17C52） |
| Xcode 许可、首次启动组件 | 原本就已完成 |
| iOS SDK / 模拟器系统 | 26.2 / 26.2（23C54），原本就有，没有重新下载 |
| 模拟器 | iPhone 17 Pro、17 Pro Max、17、Air、16e；iPad 6 台 |
| Homebrew | 7.0.24，在 `/opt/homebrew/bin` |
| fastlane | 2.243.0，本轮安装 |
| xcbeautify | 3.2.1，本轮安装 |
| swiftlint | 0.65.1，本轮安装 |
| 签名证书 | 1 个 Apple Development，2027-12-29 到期（第 13 轮） |
| 磁盘剩余 | 约 35 GB（安装工具前） |

## 3. 常用命令

在项目根目录运行。前两行每个新终端都要先设：

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export PATH=/opt/homebrew/bin:$PATH

# 模拟器测试
set -o pipefail
xcodebuild test -project ParentStrength.xcodeproj -scheme ParentStrength \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.2' \
  -derivedDataPath /tmp/ps-dd CODE_SIGNING_ALLOWED=NO | xcbeautify

# 真机 Release 构建，未签名，只检查能否编译
xcodebuild build -project ParentStrength.xcodeproj -scheme ParentStrength \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath /tmp/ps-dd CODE_SIGNING_ALLOWED=NO

# 代码风格
swiftlint lint --quiet ParentStrength ParentStrengthTests
```

不要漏掉 `pipefail`，否则测试失败时，整条命令仍可能显示成功。

## 4. 检查结果

| 检查 | 结果 |
|---|---|
| 模拟器测试，iPhone 17 Pro | 通过，55 项，0 失败 |
| 真机 Release 构建，未签名 | 成功 |
| 归档（archive），未签名 | 成功，但不能安装或上传 |
| 在模拟器安装并打开 App | 成功，家人端示例画面正常 |
| xcbeautify 接在测试后面 | 正常 |
| 不设 `DEVELOPER_DIR` 直接用 `xcodebuild` | 失败，要先做 1.1 |
| 真机签名构建 | 失败：`Signing for "ParentStrength" requires a development team` |
| swiftlint | 能运行；默认规则下有 188 个警告、36 个错误 |

swiftlint 的问题大多是中文文案行太长，不影响编译。本轮没有改代码，也没有加规则文件。

## 5. 签名准备好之后

以下命令**还没有实测**，因为现在没有账号和密钥。参数来自本机 `xcodebuild -help`。

```sh
# 路线 B：用 API 密钥归档并自动签名
xcodebuild archive -project ParentStrength.xcodeproj -scheme ParentStrength \
  -destination 'generic/platform=iOS' -archivePath /tmp/ps.xcarchive \
  -allowProvisioningUpdates DEVELOPMENT_TEAM=<TeamID> \
  -authenticationKeyPath ~/.appstoreconnect/private_keys/AuthKey_<KeyID>.p8 \
  -authenticationKeyID <KeyID> -authenticationKeyIssuerID <IssuerID>
```

路线 A 去掉最后三个 `-authenticationKey...` 参数即可。

fastlane 已装好，但还没有写 `Fastfile`，等有了团队和密钥再写。它的 `app_store_connect_api_key` 需要 `key_id`、`issuer_id` 和 `key_filepath`。

## 资料

- [App Store Connect API 密钥（Apple）](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/)
- [免费和付费账号的区别（Apple）](https://developer.apple.com/support/compare-memberships/)
