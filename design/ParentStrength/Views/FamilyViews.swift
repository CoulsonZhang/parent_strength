import CoreImage.CIFilterBuiltins
import SwiftUI

/// Everything the child sees. Reads shared training days, never writes to an elder's record.
struct FamilyView: View {
    enum Route { case overview, setup(Elder), invite(Elder, Invite), detail(UUID) }

    let goTrain: () -> Void
    let invites: InviteService
    @EnvironmentObject private var sharing: FamilySharing
    @StateObject private var directory: FamilyDirectory
    @State private var route: Route
    @State private var updated: Date?
    private let fixture: (([Elder]) -> FamilyCache)?
    private let heard: [FamilyProfile: Date]
    private let clock: () -> Date

    @MainActor
    init(goTrain: @escaping () -> Void, invites: InviteService? = nil,
         directory: FamilyDirectory? = nil, route: Route = .overview, fixture: (([Elder]) -> FamilyCache)? = nil,
         heard: [FamilyProfile: Date] = [:], clock: @escaping () -> Date = { .now }) {
        self.goTrain = goTrain
        self.invites = invites ?? UnavailableInviteService()
        _directory = StateObject(wrappedValue: directory ?? FamilyDirectory())
        _route = State(initialValue: route)
        _updated = State(initialValue: fixture == nil ? nil : clock())
        self.fixture = fixture
        self.heard = heard
        self.clock = clock
    }

    private var boards: [ElderBoard] {
        ElderBoard.build(elders: directory.elders, cache: fixture?(directory.elders) ?? sharing.cache, heard: heard, now: clock(),
                         calendar: TrainingLog.mondayCalendar)
    }
    private var failed: Bool { fixture == nil && sharing.lastError != nil && sharing.cache.isEmpty }

    var body: some View {
        Group {
            switch route {
            case .overview:
                FamilyOverview(boards: boards, failed: failed, updated: updated, canInvite: invites.isAvailable,
                               requester: $directory.requester, open: open, add: { route = .setup(directory.newElder()) },
                               goTrain: goTrain, refresh: refresh)
            case let .setup(elder):
                AddElderView(elder: elder, requester: directory.requester, invites: invites,
                             back: { route = .overview }) { saved, requester, invite in
                    directory.requester = requester
                    directory.save(saved)
                    route = .invite(saved, invite)
                }
            case let .invite(elder, invite):
                InviteView(elder: elder, invite: invite, requester: directory.requester, invites: invites,
                           back: { route = .setup(elder) }, connected: directory.save,
                           done: { route = .overview })
            case let .detail(id):
                if let board = boards.first(where: { $0.id == id }) {
                    ElderDetailView(board: board, save: directory.save) { route = .overview }
                }
            }
        }
        .foregroundStyle(Color.enamelInk)
        .background(Color.porcelain.ignoresSafeArea())
        .task { await refresh() }
    }

    private func open(_ board: ElderBoard) {
        if board.state == .pending {
            if invites.isAvailable { route = .setup(board.elder) }
        } else { route = .detail(board.id) }
    }

    private func refresh() async {
        guard fixture == nil else { return }
        // Simulator builds carry no iCloud entitlement, matching ParentStrengthApp.
        #if !targetEnvironment(simulator)
        await sharing.refresh()
        if !failed { updated = clock() }
        #endif
    }
}

/// Shared frame: compact bar, scrolling middle, pinned footer.
private struct FamilyPage<Content: View, Footer: View>: View {
    var backTitle: String?
    var back: () -> Void = {}
    var trailing = ""
    @ViewBuilder var content: Content
    @ViewBuilder var footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            if let backTitle {
                HStack {
                    Button(action: back) {
                        Label(backTitle, systemImage: "chevron.left").fam(18, .semibold).foregroundStyle(Color.enamel)
                            .frame(minHeight: 46).contentShape(Rectangle())
                    }
                    Spacer()
                    Text(trailing).fam(16).foregroundStyle(Color.enamelSoft)
                }
            }
            ScrollView { content.frame(maxWidth: .infinity, alignment: .leading) }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
            footer.padding(.top, 12).padding(.bottom, 14)
        }
        .padding(.horizontal, 20)
    }
}

// MARK: 20 Overview

struct FamilyOverview: View {
    let boards: [ElderBoard]
    let failed: Bool
    let updated: Date?
    let canInvite: Bool
    @Binding var requester: String
    let open: (ElderBoard) -> Void
    let add: () -> Void
    let goTrain: () -> Void
    let refresh: () async -> Void
    @State private var renaming = false
    @State private var draft = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Text("我们家").fam(18, .semibold)
                Spacer()
                if canInvite {
                    Button(action: add) { icon("plus") }.accessibilityLabel("添加长辈")
                }
                Menu {
                    Button("我的名字") { draft = requester; renaming = true }
                    Button("去训练首页", action: goTrain)
                } label: { icon("slider.horizontal.3") }
                    .accessibilityLabel("设置")
            }
            .padding(.leading, 20).padding(.trailing, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 118)
                        .overlay { Image("v3_mountains").resizable().scaledToFill() }
                        .clipShape(RoundedRectangle(cornerRadius: 26))
                        .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.enamel, lineWidth: 4) }
                        .accessibilityHidden(true)
                    Text(ElderBoard.headline(boards, failed: failed)).fam(28, .semibold)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, 14)
                    if let updated, !boards.isEmpty { Text(Self.stamp(updated)).fam(16).foregroundStyle(Color.enamelSoft).padding(.top, 4) }
                    if boards.isEmpty {
                        Text(canInvite ? "接上以后，这里会显示TA哪天练过。" : "扫码连接还在做，现在还接不上长辈的手机。")
                            .fam(18).foregroundStyle(Color.enamelSoft).padding(.top, 14)
                        if canInvite { Button("添加长辈", action: add).buttonStyle(.familyMain()).padding(.top, 20) }
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(boards.enumerated()), id: \.element.id) { index, board in
                                if index > 0 { Rectangle().fill(Color.hairline).frame(height: 1.5) }
                                Button { open(board) } label: { ElderRow(board: board, compact: boards.count > 3) }
                                    .buttonStyle(.plain)
                            }
                        }
                        .card()
                        .padding(.top, 14)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
            .refreshable { await refresh() }
            Label("这里只有练没练。累不累、哪里不舒服，只留在长辈自己的手机上。", systemImage: "lock")
                .fam(15).foregroundStyle(Color.enamelSoft)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24).padding(.vertical, 12)
        }
        .alert("我的名字", isPresented: $renaming) {
            TextField("名字", text: $draft)
            Button("取消", role: .cancel) {}
            Button("保存") {
                let name = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                if !name.isEmpty { requester = String(name.prefix(12)) }
            }
        } message: { Text("邀请长辈时，TA会看到这个名字。") }
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 21, weight: .semibold)).foregroundStyle(Color.enamel)
            .frame(width: 44, height: 46).contentShape(Rectangle())
    }

    static func stamp(_ date: Date) -> String {
        let calendar = TrainingLog.mondayCalendar
        let parts = calendar.dateComponents([.month, .day, .weekday, .hour, .minute], from: date)
        let weekday = WeekStrip.names[(parts.weekday! + 5) % 7]
        return "\(parts.month!) 月 \(parts.day!) 日，周\(weekday)，\(parts.hour!):\(String(format: "%02d", parts.minute!)) 更新"
    }
}

private struct ElderRow: View {
    let board: ElderBoard
    let compact: Bool

    var body: some View {
        VStack(spacing: 13) {
            HStack(spacing: 13) {
                MarkBadge(mark: board.elder.mark, text: board.elder.surname, outlined: board.state == .pending)
                VStack(alignment: .leading, spacing: 1) {
                    Text(board.elder.relation).fam(21, .semibold)
                    Text(board.status).fam(16).foregroundStyle(Color.enamelSoft)
                }
                Spacer(minLength: 4)
                Text(board.countText).fam(21, .semibold)
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.fieldLine)
                    .accessibilityHidden(true)
            }
            if board.state == .active && !compact { WeekStrip(days: board.week, mark: board.elder.mark) }
        }
        .padding(16)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: 21 Elder detail

struct ElderDetailView: View {
    let board: ElderBoard
    let save: (Elder) -> Void
    let back: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var month: Date
    @State private var askingPhone = false
    @State private var number = ""

    init(board: ElderBoard, save: @escaping (Elder) -> Void, back: @escaping () -> Void) {
        self.board = board
        self.save = save
        self.back = back
        _month = State(initialValue: board.now)
    }

    var body: some View {
        FamilyPage(backTitle: "我们家", back: back) {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    MarkBadge(mark: board.elder.mark, text: board.elder.surname, size: 60)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(board.elder.relation).fam(28, .semibold).accessibilityAddTraits(.isHeader)
                        Text(board.status).fam(16).foregroundStyle(Color.enamelSoft)
                    }
                    Spacer(minLength: 0)
                    Button(action: call) { Label("打电话", systemImage: "phone") }
                        .buttonStyle(EnamelButton(height: 54, size: 18, cap: 22, radius: 18))
                        .frame(width: 128)
                }
                .padding(.top, 4)
                if board.state == .active {
                    WeeklyBars(board: board).padding(.top, 24)
                    monthCard.padding(.top, 16)
                }
                if board.elder.phone != nil {
                    Button("改电话号码") { ask() }.fam(16).foregroundStyle(Color.enamel).frame(minHeight: 48).padding(.top, 8)
                }
            }
            .padding(.bottom, 12)
        } footer: { EmptyView() }
            .alert("\(board.elder.relation)的电话", isPresented: $askingPhone) {
                TextField("电话号码", text: $number).keyboardType(.phonePad)
                Button("取消", role: .cancel) {}
                Button("保存") {
                    var elder = board.elder
                    let digits = Self.dialable(number)
                    elder.phone = digits.isEmpty ? nil : digits
                    save(elder)
                }
            } message: { Text("只存在这部手机上。") }
    }

    static func dialable(_ text: String) -> String { text.filter { ("0"..."9").contains($0) || $0 == "+" } }

    private func ask() {
        number = board.elder.phone ?? ""
        askingPhone = true
    }

    private func call() {
        guard let phone = board.elder.phone, let url = URL(string: "tel:\(phone)") else { return ask() }
        openURL(url)
    }

    private var monthCard: some View {
        let calendar = board.calendar
        let current = calendar.isDate(month, equalTo: board.now, toGranularity: .month)
        let earliest = board.days.min().map { calendar.isDate(month, equalTo: $0, toGranularity: .month) || month < $0 } ?? true
        let parts = calendar.dateComponents([.year, .month], from: month)
        let sameYear = calendar.isDate(month, equalTo: board.now, toGranularity: .year)
        return VStack(spacing: 0) {
            HStack {
                Text("\(sameYear ? "" : "\(String(parts.year!)) 年 ")\(parts.month!) 月，练过 \(board.count(inMonth: month)) 次")
                    .fam(21, .semibold).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                arrow("chevron.left", "上个月", -1, disabled: earliest)
                arrow("chevron.right", "下个月", 1, disabled: current)
            }
            .padding(.leading, 4)
            HStack(spacing: 0) {
                ForEach(WeekStrip.names, id: \.self) {
                    Text($0).font(.system(size: 14)).foregroundStyle(Color.enamelSoft).frame(maxWidth: .infinity, minHeight: 32)
                }
            }
            .accessibilityHidden(true)
            ForEach(Array(CalendarView.weeks(of: month, calendar: calendar).enumerated()), id: \.offset) { _, week in
                HStack(spacing: 0) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, date in cell(date).frame(maxWidth: .infinity, minHeight: 39) }
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .card()
    }

    private func arrow(_ image: String, _ label: String, _ step: Int, disabled: Bool) -> some View {
        Button { month = board.calendar.date(byAdding: .month, value: step, to: month) ?? month } label: {
            Image(systemName: image).font(.system(size: 18, weight: .semibold))
                .foregroundStyle(disabled ? Color(hex: 0xA9B4C3) : .enamel).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .disabled(disabled)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private func cell(_ date: Date?) -> some View {
        if let date {
            let parts = board.calendar.dateComponents([.month, .day], from: date)
            let kind = board.day(date)
            Group {
                if kind == .trained { MarkBadge(mark: board.elder.mark, text: "\(parts.day!)", size: 34) } else {
                    Text("\(parts.day!)").font(.system(size: 16)).foregroundStyle(kind == .future ? Color.enamelSoft : .enamelInk)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(parts.month!) 月 \(parts.day!) 日" + (kind == .trained ? "，练过" : ""))
        } else { Color.clear.accessibilityHidden(true) }
    }
}

/// Eight weeks against the goal of two. A week with no message gets a dashed box, never a zero.
struct WeeklyBars: View {
    let board: ElderBoard
    static let goal = 2

    var body: some View {
        let weeks = board.weeks()
        let top = max(Self.goal, weeks.map(\.count).max() ?? 0)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(board.weeklyCount == 0 ? "这周还没有新的练习" : "这周练过 \(board.weeklyCount) 次").fam(21, .semibold)
                Spacer(minLength: 4)
                Text("虚线是每周目标").fam(15).foregroundStyle(Color.enamelSoft)
            }
            HStack(alignment: .top, spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    ForEach(1...top, id: \.self) { value in
                        Text("\(value) 次").offset(y: CGFloat(top - value) / CGFloat(top) * 76 - 8)
                    }
                }
                .frame(width: 34, alignment: .trailing)
                VStack(spacing: 6) {
                    HStack(alignment: .bottom, spacing: 0) {
                        ForEach(weeks, id: \.start) { week in
                            bar(week, top: top).frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: 76, alignment: .bottom)
                    .overlay(alignment: .bottom) { Rectangle().fill(Color.fieldLine).frame(height: 1.5) }
                    .overlay(alignment: .top) {
                        HorizontalLine().stroke(Color.enamelSoft, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5])).frame(height: 1.5)
                            .offset(y: CGFloat(top - Self.goal) / CGFloat(top) * 76)
                    }
                    HStack(spacing: 0) {
                        ForEach(Array(weeks.enumerated()), id: \.offset) { index, week in
                            // Every other label, plus the current week, so neighbours never touch.
                            Text(index == weeks.count - 1 ? "本周" : index % 2 == 0 ? label(week.start) : "")
                                .fixedSize().frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .font(.system(size: 13))
            .foregroundStyle(Color.enamelSoft)
        }
        .padding(18)
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("这周练过 \(board.weeklyCount) 次，每周目标 \(Self.goal) 次。" + weeks.dropLast().map {
            "\(label($0.start))那周" + ($0.unknown ? "没有消息" : " \($0.count) 次")
        }.joined(separator: "，"))
    }

    @ViewBuilder
    private func bar(_ week: ElderBoard.Week, top: Int) -> some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 5, topTrailingRadius: 5)
        if week.unknown {
            shape.strokeBorder(Color.fieldLine, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])).frame(width: 22, height: 38)
        } else {
            shape.fill(board.elder.mark.color).frame(width: 22, height: CGFloat(week.count) / CGFloat(top) * 76)
        }
    }

    private func label(_ date: Date) -> String {
        let parts = board.calendar.dateComponents([.month, .day], from: date)
        return "\(parts.month!)/\(parts.day!)"
    }
}

private struct HorizontalLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

// MARK: 01 Add elder

struct AddElderView: View {
    let invites: InviteService
    let back: () -> Void
    let next: (Elder, String, Invite) -> Void
    @State private var elder: Elder
    @State private var requester: String
    @State private var custom: String
    @State private var choice: AddressChoice
    @State private var working = false
    @State private var failed = false
    @StateObject private var speech = WorkoutSpeech()
    private let asksRequester: Bool

    init(elder: Elder, requester: String, invites: InviteService, back: @escaping () -> Void,
         next: @escaping (Elder, String, Invite) -> Void) {
        self.invites = invites
        self.back = back
        self.next = next
        asksRequester = requester.isEmpty
        _elder = State(initialValue: elder)
        _requester = State(initialValue: requester)
        let choice = AddressChoice(address: elder.address, name: elder.name)
        _choice = State(initialValue: choice)
        _custom = State(initialValue: choice == .custom ? elder.address : "")
    }

    private var called: String { elder.relation.isEmpty ? "TA" : elder.relation }
    private var ready: Bool {
        [elder.name, elder.relation, requester].allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            && (choice != .custom || !custom.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        FamilyPage(backTitle: "返回", back: { speech.silence(); back() }, trailing: "第 1 步，共 2 步") {
            VStack(alignment: .leading, spacing: 0) {
                Text("添加长辈").fam(32, .semibold).accessibilityAddTraits(.isHeader).padding(.top, 6)
                field("名字", "比如 王秀兰", $elder.name, limit: 12)
                field("我叫TA", "比如 妈妈", $elder.relation, limit: 6)
                if asksRequester { field("我的名字，\(called)会看到", "比如 张敏", $requester, limit: 12) }
                HStack {
                    Text("App 怎么叫\(called)").fam(19, .semibold)
                    Spacer()
                    Button { listen() } label: {
                        Label("听一听", systemImage: "speaker.wave.2").fam(17, .semibold).foregroundStyle(Color.enamel)
                            .frame(minHeight: 44).contentShape(Rectangle())
                    }
                }
                .padding(.top, 14)
                AddressPicker(name: elder.name, choice: $choice, custom: $custom)
                Text("不确定就不用改。\(called)在自己手机上随时能换。").fam(16).foregroundStyle(Color.enamelSoft).padding(.top, 11)
            }
            .padding(.bottom, 12)
        } footer: {
            VStack(spacing: 10) {
                if failed { Text("没能生成邀请，请检查网络后再试").fam(16, .semibold).foregroundStyle(Color.warning) }
                Button(working ? "正在准备" : "下一步", action: submit).buttonStyle(.familyMain()).disabled(!ready || working)
            }
        }
        .onChange(of: elder.name) { _, name in
            // "王老师" stops being offered when the name changes to someone else's.
            if case let .suggested(text) = choice, !ChineseName(name).suggestions.contains(text) { choice = .you }
        }
    }

    private func field(_ title: String, _ hint: String, _ text: Binding<String>, limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).fam(16).foregroundStyle(Color.enamelSoft)
            TextField(hint, text: text).fam(20)
                .autocorrectionDisabled()
                .padding(.horizontal, 16)
                .frame(minHeight: 54)
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color.fieldLine, lineWidth: 2) }
                .accessibilityLabel(title)
                .modifier(LengthLimit(text: text, limit: limit))
        }
        .padding(.top, 16)
    }

    private func listen() {
        speech.speak(.line(AddressChoice.greeting(choice.address(custom: custom)), .normal))
    }

    private func submit() {
        speech.silence()
        var draft = elder
        draft.name = draft.name.trimmingCharacters(in: .whitespaces)
        draft.relation = draft.relation.trimmingCharacters(in: .whitespaces)
        draft.address = choice.address(custom: custom)
        let requester = requester.trimmingCharacters(in: .whitespaces)
        working = true
        failed = false
        Task {
            defer { working = false }
            do { next(draft, requester, try await invites.create(for: draft, requester: requester)) } catch { failed = true }
        }
    }
}

/// Trims only finished text, so pinyin being composed is left alone until it is committed.
private struct LengthLimit: ViewModifier {
    @Binding var text: String
    let limit: Int
    @FocusState private var focused: Bool
    func body(content: Content) -> some View {
        content.focused($focused).onChange(of: focused) { _, now in if !now { trim() } }.onDisappear(perform: trim)
    }
    private func trim() { if text.count > limit { text = String(text.prefix(limit)) } }
}

enum AddressChoice: Hashable {
    case you, suggested(String), custom
    static let limit = 6

    init(address: String, name: String) {
        self = address.isEmpty ? .you : ChineseName(name).suggestions.contains(address) ? .suggested(address) : .custom
    }

    func address(custom: String) -> String {
        switch self {
        case .you: ""
        case let .suggested(text): text
        case .custom: String(custom.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.limit))
        }
    }

    static func greeting(_ address: String) -> String { address.isEmpty ? "上午好。这周练过 1 次。" : "\(address)，上午好。" }
}

/// Used by the child during setup and by the elder in settings, at different sizes.
struct AddressPicker: View {
    let name: String
    @Binding var choice: AddressChoice
    @Binding var custom: String
    var large = false

    var body: some View {
        VStack(spacing: 0) {
            row(.you, "只说“您”", "“上午好。这周练过 1 次。”")
            ForEach(ChineseName(name).suggestions, id: \.self) { row(.suggested($0), $0, "“\($0)，上午好。”") }
            row(.custom, "自己写一个", "比如街坊平时怎么叫", last: choice != .custom)
            if choice == .custom {
                TextField("最多 \(AddressChoice.limit) 个字", text: $custom)
                    .modifier(PickerText(size: large ? 26 : 19, large: large))
                    .padding(.horizontal, 16)
                    .frame(minHeight: large ? 72 : 56)
                    .modifier(LengthLimit(text: $custom, limit: AddressChoice.limit))
            }
        }
        .card()
    }

    private func row(_ value: AddressChoice, _ title: String, _ note: String, last: Bool = false) -> some View {
        let on = choice == value
        return Button { choice = value } label: {
            HStack(spacing: 13) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: large ? 32 : 25)).foregroundStyle(on ? Color.enamel : .fieldLine)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).modifier(PickerText(size: large ? 26 : 19, weight: on ? .semibold : .regular, large: large))
                    Text(note).modifier(PickerText(size: large ? 21 : 15, large: large)).foregroundStyle(Color.enamelSoft)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .frame(minHeight: large ? 88 : 62)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { if !last { Rectangle().fill(Color.hairline).frame(height: 1.5) } }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct PickerText: ViewModifier {
    let size: CGFloat
    var weight = Font.Weight.regular
    let large: Bool
    func body(content: Content) -> some View {
        if large { content.type(size, weight, cap: 36) } else { content.fam(size, weight) }
    }
}

// MARK: 02 Invite

struct InviteView: View {
    let elder: Elder
    @State var invite: Invite
    let requester: String
    let invites: InviteService
    let back: () -> Void
    let connected: (Elder) -> Void
    let done: () -> Void
    @State private var status = InviteStatus.waiting
    @State private var renewFailed = false
    @State private var spin = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { time in
            let minutes = invite.minutesLeft(at: time.date)
            switch status {
            case .waiting: waiting(minutes)
            case .accepted:
                result("\(elder.relation)接上了", "TA练过以后，这里就能看到是哪天。", "好的")
            case .declined:
                result("\(elder.relation)先不共享", "TA照样可以练。以后想共享，再请TA点一次“同意”。", "知道了")
            }
        }
        .task(id: invite) { await watch() }
    }

    private func waiting(_ minutes: Int) -> some View {
        FamilyPage(backTitle: "返回", back: back, trailing: "第 2 步，共 2 步") {
            VStack(alignment: .leading, spacing: 0) {
                Text("接上\(elder.relation)的手机").fam(32, .semibold).accessibilityAddTraits(.isHeader).padding(.top, 6)
                Text("打开\(elder.relation) iPhone 的相机，对准这个码。装好 App 以后，再扫一次。").fam(18).foregroundStyle(Color.enamelSoft)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 5)
                plate(expired: minutes == 0).padding(.top, 20)
                if minutes > 0 {
                    HStack(spacing: 14) {
                        Circle().stroke(Color.skyDeep, lineWidth: 4)
                            .overlay {
                                Circle().trim(from: 0, to: 0.25).stroke(Color.enamel, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                                    .rotationEffect(.degrees(spin ? 270 : -90))
                                    .animation(reduceMotion ? nil : .linear(duration: 1.6).repeatForever(autoreverses: false), value: spin)
                            }
                            .frame(width: 26, height: 26)
                            .onAppear { spin = !reduceMotion }
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("正在等\(elder.relation)点“同意”").fam(17, .semibold)
                            Text("这个码 \(minutes) 分钟内有效").fam(17).foregroundStyle(Color.enamelSoft)
                        }
                    }
                    .padding(.top, 22).padding(.horizontal, 4)
                }
                if renewFailed { Text("没能换新码，请再试一次").fam(16, .semibold).foregroundStyle(Color.warning).padding(.top, 12) }
            }
            .padding(.bottom, 12)
        } footer: {
            if minutes > 0 {
                ShareLink(item: invite.url, message: Text("\(requester)想看您哪天练过")) {
                    Label("不在身边，发链接过去", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.familySecond())
            } else {
                Button("换一个新的码", action: renew).buttonStyle(.familyMain())
            }
        }
    }

    private func plate(expired: Bool) -> some View {
        VStack(spacing: 0) {
            if expired {
                Text("这个码过期了").fam(22, .semibold).frame(height: 226)
            } else {
                if let code = Self.qr(invite.url.absoluteString) {
                    Image(uiImage: code).interpolation(.none).resizable().scaledToFit().frame(width: 226, height: 226)
                        .accessibilityLabel("邀请二维码")
                }
                Text("扫不了，就在\(elder.relation)的 App 里输入").fam(16).foregroundStyle(Color.enamelSoft).padding(.top, 14)
                Text(invite.spacedCode)
                    .font(.custom("DINAlternate-Bold", fixedSize: 44)).kerning(3).lineLimit(1).foregroundStyle(Color.enamel)
                    .accessibilityLabel(invite.code.map(String.init).joined(separator: " "))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 28).padding(.bottom, 20)
        .background(Color.paper, in: RoundedRectangle(cornerRadius: 38))
        .overlay { RoundedRectangle(cornerRadius: 38).strokeBorder(Color.enamel, lineWidth: 9) }
        .overlay { RoundedRectangle(cornerRadius: 38).inset(by: 14).stroke(Color.enamel, lineWidth: 1.5) }
    }

    private func result(_ title: String, _ text: String, _ button: String) -> some View {
        FamilyPage {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).fam(32, .semibold).accessibilityAddTraits(.isHeader)
                Text(text).fam(18).foregroundStyle(Color.enamelSoft)
            }
            .padding(.top, 60)
        } footer: { Button(button, action: done).buttonStyle(.familyMain()) }
    }

    private func watch() async {
        while !Task.isCancelled, invite.expires > .now, status == .waiting {
            // A failed check is retried; the code itself is still good.
            if let latest = try? await invites.status(of: invite), latest != .waiting {
                if case let .accepted(profile) = latest {
                    var linked = elder
                    linked.owner = profile.owner
                    linked.profileID = profile.profileID
                    connected(linked)
                }
                status = latest
                return
            }
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
        }
    }

    private func renew() {
        Task {
            do {
                invite = try await invites.create(for: elder, requester: requester)
                renewFailed = false
            } catch { renewFailed = true }
        }
    }

    static func qr(_ text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let image = filter.outputImage, let bitmap = CIContext().createCGImage(image, from: image.extent) else { return nil }
        return UIImage(cgImage: bitmap)
    }
}
