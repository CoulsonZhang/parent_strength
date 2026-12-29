# 硬朗 · Apple 开发者配置

2026-12-29 本机检查显示 0 个有效代码签名身份。以下操作由团队持有人或管理员完成。尚未核实门户中是否已注册这些 ID。已有同名项目时先核对所属团队，避免重复创建。

## 1. 注册和关联服务

- [ ] 登录 [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/identifiers/list)，选择付费 Apple Developer Program 团队。记录 Team ID。如有待接受的协议，请持有人先处理。
- [ ] 在 Identifiers 点 +，选 App IDs → App → Continue。描述填 Parent Strength，Bundle ID 选 Explicit，填 `com.coulsonz.ParentStrength`，Continue → Register。若其他团队占用，暂停并协调新 ID，同时修改工程、容器、CloudFamilyStore 和校验脚本。
- [ ] 回到 Identifiers → + → [iCloud Containers](https://developer.apple.com/help/account/identifiers/create-an-icloud-container)，描述填 Parent Strength Family，完整标识符为 `iCloud.com.coulsonz.ParentStrength`。核对前缀只出现一次，Continue → Register。
- [ ] 打开上述 App ID 的 [Capabilities](https://developer.apple.com/help/account/identifiers/enable-app-capabilities/)，勾选 iCloud，选择 Include CloudKit support，点 Configure 或 Edit，勾选刚注册的容器并确认。勾选 Push Notifications，Save → Confirm。重新打开确认容器仍关联。现阶段无需自建推送服务器或下载 APNs 密钥。
- [ ] 若之前已有描述文件，更新能力后重新生成或让 Xcode 刷新。

## 2. 在 Mac mini 上签名

- [ ] Xcode → Settings → Accounts，添加有团队权限的 Apple Account。选择团队 → Manage Certificates → + → Apple Development。若已有证书和私钥，直接使用。运行 `security find-identity -v -p codesigning` 确认可用。不要提交证书、私钥或描述文件。
- [ ] 打开根目录 ParentStrength.xcodeproj → ParentStrength app target → Signing & Capabilities，选择同一 Team，Debug 和 Release 均勾选 Automatically manage signing。核对 iCloud → CloudKit 和容器、Push Notifications、Background Modes → Remote notifications。仅在缺少时添加。测试 target 如需签名选择同一 Team，无需复制 app 权限。
- [ ] 两个配置共用 Config/ParentStrength.entitlements，Info.plist 已声明 CKSharingSupported 和后台通知。保留源文件的 development 值，由 Xcode 在分发签名时按[描述文件选择 APNs 环境](https://developer.apple.com/documentation/bundleresources/entitlements/aps-environment)。运行 `python3 tools/check_signing.py` 检查源码配置。
- [ ] 连接并信任测试 iPhone，打开开发者模式，选择该设备运行 Debug，按 Xcode 提示注册设备。自动签名由 Xcode 管理描述文件。
- [ ] 仅手动签名时，在 Devices 登记测试机 UDID。在 Profiles → + → [iOS App Development](https://developer.apple.com/help/account/provisioning-profiles/create-a-development-provisioning-profile) 依次选择 App ID、开发证书、设备，命名、Generate、Download 并安装，给 Debug 选用。分发时用 [App Store Connect](https://developer.apple.com/help/account/provisioning-profiles/create-an-app-store-provisioning-profile/) 类型，选择同一 App ID 和有私钥的 Apple Distribution 证书，生成、下载并给分发签名使用。TestFlight 无需登记参与者 UDID。

## 3. 真机与 TestFlight

- [ ] 用两台登录不同测试 iCloud 账号的真机，开启 iCloud Drive。Debug 首页 → 家人查看 → Publish → Manage invite，另一台接受邀请，Check permission 应为私有只读，Refresh 核对记录，Withdraw 后再刷新确认撤回。仅用模拟数据。此入口仅限真机 Debug。当前未实现 APNs 注册和 CloudKit 订阅，必须手动刷新。
- [ ] 在 [CloudKit Console](https://icloud.developer.apple.com/) 选择对应容器和 Development，检查 FamilySession、CharacterPreference 等实际使用的类型、字段、索引与权限。完成开发验证后按 [Apple 部署流程](https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema) 预览并部署 schema 到 Production。不会复制开发记录。TestFlight 使用生产环境。
- [ ] App Store Connect → Apps → + → New App，选 iOS、应用名称、主语言、上述 Bundle ID 和唯一 SKU。Xcode 选通用 iOS 设备 → Product → Archive → Organizer → Distribute App → App Store Connect，使用自动分发签名验证并上传。对可取得的分发签名产物运行 `python3 tools/check_signing.py /path/to/ParentStrength.app production`，开发包改用 development。上传前的本地归档可能仍为开发签名。
- [ ] 在 TestFlight 完成出口合规问题、添加测试组并选择构建。外部测试按提示提交 Beta App Review。正式分享入口接入后再验证生产环境分享。
