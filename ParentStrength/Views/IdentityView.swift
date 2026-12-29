import SwiftData
import SwiftUI

struct IdentityView: View {
    @Environment(\.modelContext) private var context
    @State private var destination: DeviceIdentity.Destination?
    @State private var failed = false
    @State private var configuring = false
    @State private var name = ""
    @State private var character = "sun"

    var body: some View {
        Group {
            switch destination {
            case .elder(let person):
                if let role = Person.Role(rawValue: person.roleKey) {
                    RootView(person: person, boundRole: role)
                }
            case .viewer:
                ViewerHome()
            case .setup:
                if configuring {
                    Page(back: { configuring = false }) { _ in
                        VStack(spacing: 24) {
                            Heading("怎么称呼您？")
                            TextField("称呼（选填）", text: $name).textFieldStyle(.roundedBorder).font(.title)
                            Picker("我的形象", selection: $character) {
                                Text("☀️ 太阳").tag("sun")
                                Text("🌳 大树").tag("tree")
                            }.pickerStyle(.segmented)
                        }
                    } footer: {
                        Button("绑定这台手机") {
                            let person = Person()
                            person.addressForm = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
                            person.characterID = character
                            bind(person)
                        }.buttonStyle(.main(.neutral))
                    }
                } else {
                    MessagePage(title: "这台手机怎么用？", text: "设置一次，以后直接进入。") {
                        Button("我练习，也看家人") { configuring = true }.buttonStyle(.main(.neutral))
                        Button("只看家人的记录") { bind(nil) }.buttonStyle(.second())
                    }
                }
            case nil:
                ProgressView()
            }
        }
        .onAppear(perform: load)
        .alert("暂时无法保存或读取设置", isPresented: $failed) {
            Button("重试", action: load)
        }
    }

    private func load() {
        #if DEBUG
        if Demo.isActive {
            switch Demo.name {
            case "setup": destination = .setup
            case "viewer": destination = .viewer
            default:
                let person = Person.find(Demo.role, in: context)
                person.addressForm = "小林"
                person.characterID = "tree"
                destination = .elder(person)
            }
            return
        }
        #endif
        do { destination = try DeviceIdentity.resolve(in: context) }
        catch { failed = true }
    }

    private func bind(_ person: Person?) {
        do { destination = try DeviceIdentity.bind(person, in: context) }
        catch { failed = true }
    }
}

struct ViewerHome: View {
    var person: Person? = nil
    var back: (() -> Void)? = nil
    @State private var inviting = false
    @State private var message = ""
    @State private var busy = false
    @EnvironmentObject private var sharing: FamilySharing

    // Phase 1 permits only synthetic records from the in-memory demo.
    private var canSend: Bool {
        #if DEBUG && !targetEnvironment(simulator)
        Demo.name == "family"
        #else
        false
        #endif
    }

    var body: some View {
        #if DEBUG
        let showingSamples = Demo.name == "viewer" || (Demo.name == "family" && !canSend)
        let accepted = showingSamples ? Demo.familyFeeds : sharing.cache
        #else
        let accepted = sharing.cache
        #endif
        let circle = FamilyCircle(local: person, accepted: accepted)
        let stats = ProfileStats.dashboard(circle.feeds, now: .now, calendar: TrainingLog.mondayCalendar)
        NavigationStack {
            List {
                #if DEBUG && !targetEnvironment(simulator)
                if canSend {
                    NavigationLink("测试账号 · 开发工具") { FamilyLab { back?() } }
                }
                #endif
                if !canSend {
                    Text("家庭圈预览。此版本不会上传您的练习记录。")
                    if stats.isEmpty {
                        Text("还没有家人的打卡。配对后，这里只显示家人同意分享的日期、完成情况和时长。")
                    }
                }
                if let person {
                    Section("我的打卡") {
                        Button("邀请家人或管理权限") { inviting = true }
                        Text("每条记录由您决定是否分享。所有受邀家人都能看已分享的日期、完成情况和时长。身体不适和感受始终保密。")
                        ForEach((person.sessions ?? []).sorted { $0.startedAt > $1.startedAt }) { session in
                            if circle.canPublish(session), let row = SessionSummary(session) {
                                VStack(alignment: .leading) {
                                    Text(row.label)
                                    HStack {
                                        Button("同意分享这次") {
                                            update { try await sharing.approve(session) }
                                        }
                                        Spacer()
                                        Button("撤回这次") {
                                            update { try await sharing.withdraw(profileID: row.profileID, sessionID: row.id) }
                                        }
                                    }.buttonStyle(.borderless).disabled(busy)
                                }
                            }
                        }
                        if !message.isEmpty { Text(message) }
                    }.disabled(!canSend)
                }
                if sharing.lastError != nil {
                    Text("暂时无法更新，请检查网络和 iCloud。")
                } else if stats.isEmpty && canSend {
                    Text("请用相机扫描家人的邀请二维码，或打开家人发来的 iCloud 邀请。")
                }
                ForEach(stats.keys.sorted { $0.profileID.uuidString < $1.profileID.uuidString }, id: \.self) { key in
                    if let summary = stats[key] {
                        Section(memberTitle(key)) {
                            Text("本周练习 \(summary.weeklyCount) 天")
                            ForEach(summary.recent) { row in
                                Text(row.label)
                            }
                        }
                    }
                }
            }.navigationTitle("家庭圈")
            .toolbar {
                if let back {
                    ToolbarItem(placement: .topBarLeading) { Button("返回", action: back) }
                }
            }
            .sheet(isPresented: $inviting) {
                if let person { InvitationView(person: person) { inviting = false } }
            }
        }
    }

    private func memberTitle(_ key: FamilyProfile) -> String {
        #if DEBUG
        if Demo.isActive && key.owner.hasPrefix("sample-") {
            return key.owner == "sample-1" ? "示例 · 小周" : "示例 · 老陈"
        }
        #endif
        return "家人 · \(key.profileID.uuidString.prefix(8))"
    }

    private func update(_ operation: @escaping @MainActor () async throws -> Void) {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await operation()
                message = "已提交，联网同步后生效。"
            } catch { message = "未能提交，请稍后重试。" }
        }
    }
}

private extension SessionSummary {
    var label: String {
        "\(date)　\(status == .completed ? "完成" : "部分完成")　\(durationSeconds / 60) 分 \(durationSeconds % 60) 秒"
    }
}
