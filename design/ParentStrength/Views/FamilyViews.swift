import CoreImage.CIFilterBuiltins
import SwiftUI

/// The family circle on a family member's phone. Reads what others agreed to share, never writes to their record.
struct FamilyView: View {
    enum Route { case overview, setup(FamilyMember), invite(FamilyMember, Invite), detail(UUID), join }

    let source: FamilySource
    /// Set when this family member trains too.
    var me: Person?
    let train: () -> Void
    var openSharing: () -> Void = {}
    /// Joining a circle shares nothing unless this phone's person trains, and then they are asked first.
    var consent: (ShareRequest) -> Void = { _ in }
    /// The way out for an elder who tapped the wrong card at setup.
    let becomeElder: () -> Void
    @EnvironmentObject private var sharing: FamilySharing
    @EnvironmentObject private var directory: FamilyDirectory
    @State private var route = Self.firstRoute
    @State private var updated: Date?
    @State private var joinFailed = false

    private static var firstRoute: Route {
        #if DEBUG
        Demo.familyRoute
        #else
        .overview
        #endif
    }

    private var invites: InviteService { source.invites }
    private var boards: [MemberBoard] { source.boards(directory, sharing) }

    var body: some View {
        Group {
            switch route {
            case .overview:
                FamilyOverview(boards: boards, failed: source.failed(sharing), updated: updated, canInvite: invites.isAvailable,
                               requester: $directory.requester, open: open, add: { route = .setup(directory.newMember()) },
                               join: { route = .join }, becomeElder: becomeElder, mine: mine, refresh: refresh)
            case let .setup(member):
                AddMemberView(member: member, requester: directory.requester, invites: invites,
                             back: { route = .overview }) { saved, requester, invite in
                    directory.requester = requester
                    directory.save(saved)
                    route = .invite(saved, invite)
                }
            case let .invite(member, invite):
                InviteView(member: member, invite: invite, requester: directory.requester, invites: invites,
                           back: { route = .setup(member) }, connected: directory.save,
                           done: { route = .overview })
            case let .detail(id):
                if let board = boards.first(where: { $0.id == id }) {
                    MemberDetailView(board: board, save: directory.save) { route = .overview }
                }
            case .join:
                JoinView(invites: invites, skipTitle: "返回", skip: { route = .overview }) { request in
                    if me != nil { return consent(request) }
                    do { try directory.join(request) } catch { joinFailed = true }
                    route = .overview
                }
            }
        }
        .foregroundStyle(Color.enamelInk)
        .background(Color.porcelain.ignoresSafeArea())
        .alert("这部手机已经在一个家里了", isPresented: $joinFailed) { Button("好的") {} }
        .task { await refresh() }
    }

    private var mine: MyCard {
        MyCard(person: me, now: source.clock(), hidden: me != nil && !directory.joined.isEmpty && me?.profileID.map { ConsentLog().granted($0).isEmpty } == true,
               train: train, openSharing: openSharing)
    }

    private func open(_ board: MemberBoard) {
        if board.state == .pending {
            if invites.isAvailable { route = .setup(board.member) }
        } else { route = .detail(board.id) }
    }

    private func refresh() async {
        guard source.fixture == nil else { return updated = source.clock() }
        // Simulator builds carry no iCloud entitlement, matching ParentStrengthApp.
        #if !targetEnvironment(simulator)
        await sharing.refresh()
        if !source.failed(sharing) { updated = source.clock() }
        #endif
    }
}

/// This phone's own place in the circle: their week if they train, an offer to start if they do not.
struct MyCard: View {
    let person: Person?
    let now: Date
    /// Trains, but nobody in the circle may see it yet.
    let hidden: Bool
    let train: () -> Void
    let openSharing: () -> Void

    var body: some View {
        if let person {
            let board = MemberBoard.own(person, now: now)
            VStack(spacing: 13) {
                HStack(spacing: 13) {
                    Image(person.companion.selectedPortrait).resizable().scaledToFill()
                        .frame(width: 46, height: 46).clipShape(Circle()).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("我自己").fam(21, .semibold)
                        Text(board.status).fam(16).foregroundStyle(Color.enamelSoft)
                    }
                    Spacer(minLength: 4)
                    Button("去练", action: train).buttonStyle(EnamelButton(height: 48, size: 18, cap: 24, radius: 16)).frame(width: 92)
                }
                WeekStrip(days: board.week, mark: board.member.mark)
                Button(action: openSharing) {
                    Label(hidden ? "家里人还看不到您练没练，去打开" : "谁能看我练没练", systemImage: "person.2")
                        .fam(16, .semibold).foregroundStyle(Color.enamel).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .card()
        } else {
            Button(action: train) {
                HStack(spacing: 13) {
                    Image(systemName: "figure.strengthtraining.functional").font(.system(size: 24, weight: .semibold)).frame(width: 46)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("我也一起练").fam(19, .semibold)
                        Text("练不练、给不给家里人看，都由您定").fam(15).foregroundStyle(Color.enamelSoft)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).accessibilityHidden(true)
                }
                .foregroundStyle(Color.enamel)
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .card()
        }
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
    let boards: [MemberBoard]
    let failed: Bool
    let updated: Date?
    let canInvite: Bool
    @Binding var requester: String
    let open: (MemberBoard) -> Void
    let add: () -> Void
    let join: () -> Void
    let becomeElder: () -> Void
    let mine: MyCard
    let refresh: () async -> Void
    @State private var renaming = false
    @State private var draft = ""

    var body: some View {
        Group {
            if boards.isEmpty && canInvite {
                WindowPage(id:72) { key in
                    if key.hasPrefix("添加") { add() }
                    else if key.hasPrefix("家里人") { join() }
                    else { becomeElder() }
                }
            } else {
                FamilyWindows(headline: MemberBoard.headline(boards, failed: failed), boards: boards, canInvite: canInvite,
                              open: open, add: add, refresh: refresh) {
                    Button("我的名字") { draft = requester; renaming = true }
                    Button("改成长辈的手机", action: becomeElder)
                    if canInvite { Button("家里人给了我数字", action: join) }
                    Button("我也要练", action: mine.train)
                    if mine.person != nil { Button("谁能看我练没练", action: mine.openSharing) }
                } extra: {
                    if boards.isEmpty {
                        Text("现在还接不上家里人的手机。").fam(18)
                        Button("选错了？我是长辈", action: becomeElder).buttonStyle(.familySecond())
                    }
                    if mine.person != nil { mine }
                }
            }
        }
        .alert("我的名字", isPresented: $renaming) {
            TextField("名字", text: $draft)
            Button("取消", role: .cancel) {}
            Button("保存") {
                let name = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                if !name.isEmpty { requester = String(name.prefix(12)) }
            }
        } message: { Text("邀请家里人时，TA会看到这个名字。") }
    }

    static func stamp(_ date: Date) -> String {
        let calendar = TrainingLog.mondayCalendar
        let parts = calendar.dateComponents([.month, .day, .weekday, .hour, .minute], from: date)
        let weekday = WeekStrip.names[(parts.weekday! + 5) % 7]
        return "\(parts.month!) 月 \(parts.day!) 日，周\(weekday)，\(parts.hour!):\(String(format: "%02d", parts.minute!)) 更新"
    }
}

// MARK: 21 FamilyMember detail

struct MemberDetailView: View {
    let board: MemberBoard
    let save: (FamilyMember) -> Void
    let back: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var month: Date
    @State private var askingPhone = false
    @State private var calling = false
    @State private var number = ""

    init(board: MemberBoard, save: @escaping (FamilyMember) -> Void, back: @escaping () -> Void) {
        self.board = board
        self.save = save
        self.back = back
        _month = State(initialValue: board.now)
    }

    var body: some View {
        Group {
            if board.state == .active {
                let current = board.calendar.isDate(month, equalTo: board.now, toGranularity: .month)
                WindowPage(id: 71, date: month, words: [1: board.member.label, 2: status, 4: "\(title)，练了 \(board.count(inMonth: month)) 次"],
                           board: board, disabled: current ? ["下月"] : []) { key in
                    switch key {
                    case "返回": back()
                    case "打电话": if board.member.phone == nil { ask() } else { calling = true }
                    default: month = board.calendar.date(byAdding: .month, value: key == "上月" ? -1 : 1, to: month) ?? month
                    }
                }
                .confirmationDialog("\(board.member.label)的电话", isPresented: $calling) {
                    Button("打电话", action: call)
                    Button("改电话号码", action: ask)
                    Button("取消", role: .cancel) {}
                }
            } else { inactive }
        }
            .alert("\(board.member.label)的电话", isPresented: $askingPhone) {
                TextField("电话号码", text: $number).keyboardType(.phonePad)
                Button("取消", role: .cancel) {}
                Button("保存") {
                    var elder = board.member
                    let digits = Self.dialable(number)
                    elder.phone = digits.isEmpty ? nil : digits
                    save(elder)
                }
            } message: { Text("只存在这部手机上。") }
    }

    /// Today's visit also says how long it took. Both are on the consent list.
    private var status: String {
        guard board.day(board.now) == .trained, let last = board.recent.first else { return board.status }
        return "\(board.status)，\(max(1, last.durationSeconds / 60)) 分钟"
    }
    private var title: String {
        let names = ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二"]
        let parts = board.calendar.dateComponents([.year, .month], from: month)
        return (parts.year == board.calendar.component(.year, from: board.now) ? "" : "\(String(parts.year!)) 年") + names[parts.month! - 1] + "月"
    }

    private var inactive: some View {
        FamilyPage(backTitle: "我们家", back: back) {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    MarkBadge(mark: board.member.mark, text: board.member.surname, size: 60)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(board.member.label).fam(28, .semibold).accessibilityAddTraits(.isHeader)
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
                    RecentSessions(rows: Array(board.recent.prefix(5)), calendar: board.calendar).padding(.top, 16)
                }
                if board.member.phone != nil {
                    Button("改电话号码") { ask() }.fam(16).foregroundStyle(Color.enamel).frame(minHeight: 48).padding(.top, 8)
                }
            }
            .padding(.bottom, 12)
        } footer: { EmptyView() }
    }

    static func dialable(_ text: String) -> String { text.filter { ("0"..."9").contains($0) || $0 == "+" } }

    private func ask() {
        number = board.member.phone ?? ""
        askingPhone = true
    }

    private func call() {
        guard let phone = board.member.phone, let url = URL(string: "tel:\(phone)") else { return ask() }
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
                if kind == .trained { MarkBadge(mark: board.member.mark, text: "\(parts.day!)", size: 34) } else {
                    Text("\(parts.day!)").font(.system(size: 16)).foregroundStyle(kind == .future ? Color.enamelSoft : .enamelInk)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(parts.month!) 月 \(parts.day!) 日" + (kind == .trained ? "，练过" : ""))
        } else { Color.clear.accessibilityHidden(true) }
    }
}

/// Every shared field, and nothing else: day, minutes, and whether it was finished.
struct RecentSessions: View {
    let rows: [SessionSummary]
    let calendar: Calendar

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("最近几次").fam(21, .semibold).padding(.bottom, 6)
            ForEach(rows) { row in
                HStack {
                    Text(day(row)).fam(17)
                    Spacer(minLength: 8)
                    Text(Self.text(row)).fam(17).foregroundStyle(Color.enamelSoft)
                }
                .frame(minHeight: 40)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(18)
        .card()
    }

    private func day(_ row: SessionSummary) -> String {
        guard let date = row.day(in: calendar) else { return row.date }
        let parts = calendar.dateComponents([.month, .day, .weekday], from: date)
        return "\(parts.month!) 月 \(parts.day!) 日，周\(WeekStrip.names[(parts.weekday! + 5) % 7])"
    }

    static func text(_ row: SessionSummary) -> String {
        "\(max(1, row.durationSeconds / 60)) 分钟，\(row.status == .completed ? "做完了" : "做了一部分")"
    }
}

/// Eight weeks against the goal of two. A week with no message gets a dashed box, never a zero.
struct WeeklyBars: View {
    let board: MemberBoard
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
    private func bar(_ week: MemberBoard.Week, top: Int) -> some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: 5, topTrailingRadius: 5)
        if week.unknown {
            shape.strokeBorder(Color.fieldLine, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])).frame(width: 22, height: 38)
        } else {
            shape.fill(board.member.mark.color).frame(width: 22, height: CGFloat(week.count) / CGFloat(top) * 76)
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

// MARK: 01 Add member

struct AddMemberView: View {
    let invites: InviteService
    let back: () -> Void
    let next: (FamilyMember, String, Invite) -> Void
    @State private var member: FamilyMember
    @State private var requester: String
    @State private var custom: String
    @State private var choice: AddressChoice
    @State private var working = false
    @State private var failed = false
    @StateObject private var speech = WorkoutSpeech()
    private let asksRequester: Bool

    init(member: FamilyMember, requester: String, invites: InviteService, back: @escaping () -> Void,
         next: @escaping (FamilyMember, String, Invite) -> Void) {
        self.invites = invites
        self.back = back
        self.next = next
        asksRequester = requester.isEmpty
        _member = State(initialValue: member)
        _requester = State(initialValue: requester)
        let choice = AddressChoice(address: member.address, name: member.name)
        _choice = State(initialValue: choice)
        _custom = State(initialValue: choice == .custom ? member.address : "")
    }

    private var called: String { member.relation.isEmpty ? "TA" : member.relation }
    private var ready: Bool {
        [member.name, member.relation, requester].allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            && (choice != .custom || !custom.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        if advanced {
            details
        } else {
            WindowPage(id: 73, selected: focus.map { [$0] } ?? (tour ? ["TA的名字"] : []),
                       hides: { $0.index == 3 || $0.index == 5 || ($0.w == 3 && $0.key == "TA的名字") }, lift: focus == nil ? 0 : 215, controls: AnyView(fields)) { key in
                switch key {
                case "返回": back()
                case "下一步": if ready { submit() } else { advanced = true }
                default: focus = key
                }
            }
            .animation(.easeOut(duration: 0.25), value: focus)
            .background(Color(hex: 0xE3ECED).ignoresSafeArea())
            // The keyboard must not resize the page: a new layout would drop the focus.
            .ignoresSafeArea(.keyboard)
            .disabled(working)
            #if DEBUG
            .task { try? await Task.sleep(for: .milliseconds(700)); if UserDefaults.standard.bool(forKey: "demoFocus") { focus = "TA的名字" } }
            #endif
            .alert("没能生成邀请，请检查网络后再试",isPresented:$failed) { Button("好的") {} }
        }
    }
    @FocusState private var focus: String?
    @State private var advanced = false
    private var tour: Bool {
        #if DEBUG
        Demo.touring
        #else
        false
        #endif
    }

    /// Typing happens in the drawn boxes. The page moves up so the keyboard never covers them.
    private var fields: some View {
        ZStack(alignment: .topLeading) {
            Color.clear.allowsHitTesting(false)
            box("我叫TA", $member.relation, limit: 6, y: 466.4)
            box("TA的名字", $member.name, limit: 12, y: 580.4)
            Button { advanced = true } label: {
                Text("更多").font(.custom("PingFangSC-Semibold", fixedSize: 19)).foregroundStyle(Color.enamel)
                    .frame(width: 70, height: 58).contentShape(Rectangle())
            }
            .position(x: 346, y: 85)
        }
    }

    private func box(_ title: String, _ text: Binding<String>, limit: Int, y: CGFloat) -> some View {
        TextField("", text: text).font(.custom("PingFangSC-Regular", fixedSize: 24)).foregroundStyle(Color.enamelInk).tint(Color.enamel)
            .focused($focus, equals: title).submitLabel(.done).autocorrectionDisabled().accessibilityLabel(title)
            .frame(width: 311, height: 62).position(x: focus == title || tour && title == "TA的名字" ? 196.5 : 195.5, y: y)
            .onChange(of: focus) { _, now in if now != title, text.wrappedValue.count > limit { text.wrappedValue = String(text.wrappedValue.prefix(limit)) } }
    }

    private var details: some View {
        FamilyPage(backTitle: "返回", back: { speech.silence(); advanced = false }, trailing: "第 1 步，共 2 步") {
            VStack(alignment: .leading, spacing: 0) {
                Text("添加成员").fam(32, .semibold).accessibilityAddTraits(.isHeader).padding(.top, 6)
                Picker("TA是", selection: $member.role) {
                    Text("长辈").tag(DeviceIdentity.Role.elder)
                    Text("其他家人").tag(DeviceIdentity.Role.family)
                }
                .pickerStyle(.segmented).padding(.top, 14)
                field("名字", "比如 王秀兰", $member.name, limit: 12)
                field("我叫TA", member.role == .elder ? "比如 外婆" : "比如 哥哥", $member.relation, limit: 6)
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
                AddressPicker(name: member.name, choice: $choice, custom: $custom)
                Text("不确定就不用改。\(called)在自己手机上随时能换。").fam(16).foregroundStyle(Color.enamelSoft).padding(.top, 11)
            }
            .padding(.bottom, 12)
        } footer: {
            VStack(spacing: 10) {
                if failed { Text("没能生成邀请，请检查网络后再试").fam(16, .semibold).foregroundStyle(Color.warning) }
                Button(working ? "正在准备" : "下一步", action: submit).buttonStyle(.familyMain()).disabled(!ready || working)
            }
        }
        .onChange(of: member.name) { _, name in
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
        var draft = member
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
    let member: FamilyMember
    @State var invite: Invite
    let requester: String
    let invites: InviteService
    let back: () -> Void
    let connected: (FamilyMember) -> Void
    let done: () -> Void
    @State private var status = InviteStatus.waiting
    @State private var renewFailed = false
    @State private var spin = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { space in
            TimelineView(.periodic(from: .now, by: 1)) { time in
                let minutes = invite.minutesLeft(at: time.date)
                switch status {
                case .waiting:
                    if minutes > 0 {
                        WindowPage(id:74,words:[1:"用"+member.relation+"的手机扫一扫",2:invite.spacedCode,
                            3:"扫不了，就在"+member.relation+"手机上输入数字",4:"\(minutes) 分钟内有效",5:"不在身边，发给"+member.relation],
                            invitation:invite) { _ in back() }
                    } else { waiting(minutes, code: space.size.height < 700 ? 164 : 226) }
                case .accepted:
                    result("\(member.relation)接上了", "TA练过以后，这里就能看到是哪天。TA能不能看您的，由您定。", "好的")
                case .declined:
                    result("\(member.relation)先不共享", "TA照样可以练。以后想共享，再请TA点一次“同意”。", "知道了")
                }
            }
        }
        .task(id: invite) { await watch() }
    }

    private func waiting(_ minutes: Int, code size: CGFloat) -> some View {
        FamilyPage(backTitle: "返回", back: back, trailing: "第 2 步，共 2 步") {
            VStack(alignment: .leading, spacing: 0) {
                Text("接上\(member.relation)的手机").fam(32, .semibold).accessibilityAddTraits(.isHeader).padding(.top, 6)
                Text("打开\(member.relation) iPhone 的相机，对准这个码。装好 App 以后，再扫一次。").fam(18).foregroundStyle(Color.enamelSoft)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 5)
                plate(expired: minutes == 0, size: size).padding(.top, size < 226 ? 12 : 20)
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
                            Text("正在等\(member.relation)接上").fam(17, .semibold)
                            Text("这个码 \(minutes) 分钟内有效").fam(17).foregroundStyle(Color.enamelSoft)
                        }
                    }
                    .padding(.top, size < 226 ? 12 : 22).padding(.horizontal, 4)
                }
                if renewFailed { Text("没能换新码，请再试一次").fam(16, .semibold).foregroundStyle(Color.warning).padding(.top, 12) }
            }
            .padding(.bottom, 12)
        } footer: {
            if minutes > 0 {
                ShareLink(item: invite.url, message: Text("\(requester)请您加入家庭圈。同意后，家里人能知道您\(ShareConsent.summary)")) {
                    Label("不在身边，发链接过去", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.familySecond())
            } else {
                Button("换一个新的码", action: renew).buttonStyle(.familyMain())
            }
        }
    }

    private func plate(expired: Bool, size: CGFloat) -> some View {
        VStack(spacing: 0) {
            if expired {
                Text("这个码过期了").fam(22, .semibold).frame(height: size)
            } else {
                if let code = Self.qr(invite.url.absoluteString) {
                    Image(uiImage: code).interpolation(.none).resizable().scaledToFit().frame(width: size, height: size)
                        .accessibilityLabel("邀请二维码")
                }
                Text("扫不了，就在\(member.relation)的 App 里输入").fam(16).foregroundStyle(Color.enamelSoft)
                    .multilineTextAlignment(.center).padding(.top, 14).padding(.horizontal, 24)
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
                    var linked = member
                    linked.joined = true
                    linked.owner = profile?.owner
                    linked.profileID = profile?.profileID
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
                invite = try await invites.create(for: member, requester: requester)
                renewFailed = false
            } catch { renewFailed = true }
        }
    }

    static func qr(_ text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        // Dark squares on nothing, without the one-square border, so the page decides the colour, the size and the margin.
        let mask = CIFilter.maskToAlpha()
        let invert = CIFilter.colorInvert()
        invert.inputImage = filter.outputImage
        mask.inputImage = invert.outputImage
        guard let image = mask.outputImage, let bitmap = CIContext().createCGImage(image, from: image.extent.insetBy(dx: 1, dy: 1)) else { return nil }
        return UIImage(cgImage: bitmap)
    }
}
