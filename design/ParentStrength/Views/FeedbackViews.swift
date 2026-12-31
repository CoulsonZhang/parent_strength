import SwiftUI

private func moveNames(_ session: WorkoutSession) -> [String: String] {
    var names = [String: String]()
    for interval in (session.program ?? BeginnerV1.program).intervals {
        if case let .work(_, exercise) = interval.phase { names[exercise.id] = exercise.guide.name }
    }
    return names
}

struct FeedbackSheet: View {
    let session: WorkoutSession
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var type
    @State private var move: String?
    @State private var ledger = LocalFeedback()
    @State private var failed = false
    @State private var notice = ""
    @State private var stage = Stage.editing
    @State private var choosing = false
    /// Every opening starts at editing. Nothing leads back to it: the sheet has to be closed and opened again.
    private enum Stage { case editing, showing, putAway }
    private let failure = "反馈没存好。可以再试，也可以直接关闭。"
    private func recorded(_ rating: LocalFeedback.Rating) -> String { "已记下“" + rating.rawValue + "”" }
    private func answer(_ move: String?) -> LocalFeedback.Rating? {
        ledger.entries.first { $0.session == session.sessionID && $0.move == move }?.rating
    }
    private var large: Bool { type.isAccessibilitySize }
    private var small: Bool { UIScreen.main.bounds.height / UIScreen.main.bounds.width < 1.95 }

    // What happens to the answer, before it is given.
    private static let local = "练习已保存。\n感受只存在这台手机上，不会发给家里人。"
    private static let oneMove = "练习已保存。\n单个动作的感受只存在这台手机上。"

    var body: some View {
        // Not a Group: its onAppear would run again for every page.
        ZStack {
            // Away, nothing else is in the sheet: no title bar, no answer for the app switcher or VoiceOver to find.
            // This hides the screen; it is not a lock.
            if phase != .active { PrivacyCover().transition(.identity) } else {
                switch stage {
                case .editing: sheet
                case .showing:
                    if let rating = answer(nil) { ShownFeeling(session: session, rating: rating, close: putAway) }
                    else { PutAwayPage { dismiss() } }
                case .putAway: PutAwayPage { dismiss() }
                }
            }
        }
        .onChange(of: phase, initial: true) { _, phase in if phase != .active { putAway() } }
        .onAppear {
            guard let profile = session.person?.profileID else { return }
            do { ledger = try FeedbackFile(profile: profile).read() }
            catch { failed = true }
        }
    }

    /// The phone may be in other hands from here on. Safe to repeat; what is on file does not change.
    private func putAway() {
        stage = .putAway
        choosing = false
        move = nil
        notice = ""
    }
    private var editing: Bool { phase == .active && stage == .editing }

    private var sheet: some View {
        NavigationStack {
            // The guards: a shaky second tap on a name must not land on the answer that takes its place, or the other way round.
            Group {
                if choosing { choices.modifier(TapGuard(seconds: TapGuard.careful)) } else {
                    VStack(spacing: 0) {
                        ScrollView { questions.padding() }.clipped()
                        // At the largest sizes the answers scroll, so this one stays within reach. Below them, never over them:
                        // as an overlay, a tap here went through to the answer behind it and changed it.
                        if large, move == nil { show.padding(.horizontal).padding(.vertical, 8).background(Color.porcelain) }
                    }.modifier(TapGuard(seconds: TapGuard.careful))
                }
            }
                .navigationTitle("说说感受").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    // The title bar does not grow with the largest text sizes, so there the words are larger by themselves.
                    if large { ToolbarItem(placement: .principal) { Text("说说感受").font(.system(size: 26, weight: .semibold)) } }
                    ToolbarItem(placement: .primaryAction) { Button { dismiss() } label: { Text("关闭").font(large ? .system(size: 26) : nil) } }
                }
                .onChange(of: move) { _,_ in notice = "" }
                .background(Color.porcelain)
        }
    }

    /// In the page, not a system menu: a menu floats above the cover.
    private var choices: some View {
        let names = moveNames(session)
        return ScrollView {
            VStack(spacing: 12) {
                choice("整次练习", nil)
                ForEach(names.keys.sorted(), id: \.self) { choice(names[$0] ?? $0, $0) }
                Button { choosing = false } label: { Text("取消").frame(maxWidth: .infinity, minHeight: 56).contentShape(Rectangle()) }
            }
            .font(.title3).multilineTextAlignment(.center).foregroundStyle(Color.enamelInk).padding()
        }
    }
    private func choice(_ name: String, _ id: String?) -> some View {
        Button(name) {
            guard editing, choosing else { return }
            move = id
            choosing = false
        }
        .buttonStyle(AnswerPlate(on: move == id, height: 56))
        .accessibilityAddTraits(move == id ? .isSelected : [])
    }

    /// Internal so a test can measure it at the size of the smallest phone.
    var questions: some View {
        let names = moveNames(session)
        let selected = answer(move)
        return VStack(spacing: 14) {
            VStack(spacing: 6) {
                // Space for the taller of the two, so picking a movement does not push the answers around.
                ZStack(alignment: .top) {
                    ForEach([Self.local, Self.oneMove], id: \.self) { Text($0).hidden() }
                    Text(move != nil ? Self.oneMove : Self.local)
                }.font(.body)
                Button { if editing { choosing = true } } label: {
                    Label("选择动作或整次练习", systemImage: "chevron.down")
                        .frame(maxWidth: .infinity, minHeight: 52).contentShape(Rectangle())
                }
                Text((move.flatMap { names[$0] } ?? "整次练习") + "怎么样？").font(.title2.bold())
                Text("点一下就记下，改选会替换上次的回答。").font(.body)
                // Space for the tallest status is always there, so an answer never moves the buttons.
                // The failure is in body size to stay on one line at 375 points.
                ZStack(alignment: .top) {
                    Text(failure).font(.body).hidden()
                    Text(recorded(.hard)).bold().hidden()
                    if failed { Text(failure).font(.body) } else if !notice.isEmpty { Text(notice).bold() }
                }
            }
            // Not a lazy grid: that leaves out the answers below the screen, for VoiceOver too.
            let all = LocalFeedback.Rating.allCases, across = large ? 1 : 2
            VStack(spacing: 12) {
                ForEach(Array(stride(from: 0, to: all.count, by: across)), id: \.self) { row in
                    HStack(spacing: 12) {
                        ForEach(all[row..<(row + across)], id: \.self) { rating in
                            Button { save(rating) } label: { Text((selected == rating ? "✓ " : "") + rating.rawValue) }
                                .buttonStyle(AnswerPlate(on: selected == rating, height: small ? 78 : 100))
                                .accessibilityAddTraits(selected == rating ? .isSelected : [])
                        }
                    }
                }
            }
            // Both keep their space: a shorter page would scroll back under the finger.
            if large { delete(selected) } else {
                HStack(spacing: 12) {
                    if move == nil { show }
                    delete(selected)
                }
            }
        }
        .font(.title3).multilineTextAlignment(.center).foregroundStyle(Color.enamelInk)
    }

    /// Whole workout only. A movement can give away where it hurts.
    private var show: some View {
        Button("给身边人看") { if editing, move == nil, answer(nil) != nil { stage = .showing } }
            .buttonStyle(AnswerPlate(on: false, height: 56, edge: .enamel))
            .opacity(answer(nil) == nil ? 0 : 1).disabled(answer(nil) == nil).accessibilityHidden(answer(nil) == nil)
    }
    private func delete(_ selected: LocalFeedback.Rating?) -> some View {
        Button { save(nil) } label: { Text("删除这条反馈").frame(maxWidth: .infinity, minHeight: 56).contentShape(Rectangle()) }
            .opacity(selected == nil ? 0 : 1).disabled(selected == nil).accessibilityHidden(selected == nil)
    }

    private func save(_ rating: LocalFeedback.Rating?) {
        guard editing, !choosing else { return }
        guard let profile = session.person?.profileID, let id = session.sessionID else { failed = true; return }
        do {
            ledger = try FeedbackFile(profile: profile).update(rating, session: id, move: move)
            failed = false
            notice = rating.map(recorded) ?? "已删除"
            UIAccessibility.post(notification: .announcement, argument: notice)
        } catch { failed = true }
    }
}

/// One answer about the whole workout, held up for someone in the room. It stays on this screen.
struct ShownFeeling: View {
    let session: WorkoutSession
    let rating: LocalFeedback.Rating
    let close: () -> Void

    var body: some View {
        Page(background: .porcelain) { _ in
            VStack(spacing: 16) {
                Text("这次练习").type(34, .semibold).accessibilityAddTraits(.isHeader)
                Text(session.startedAt, format: .dateTime.month().day().locale(Locale(identifier: "zh_CN"))).type(24, cap: 44)
                VStack(spacing: 6) {
                    Text("整次练习").type(24, cap: 44)
                    Text(rating.rawValue).type(64, .semibold, cap: 88).accessibilityIdentifier("shownFeeling")
                }
                .frame(maxWidth: .infinity).padding(.vertical, 28)
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 26))
                .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.enamel, lineWidth: 3) }
                Text("这里只显示整次练习的感受。请自己拿着手机。看完点“收起来”。").type(22, cap: 48)
            }
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.center).foregroundStyle(Color.enamelInk).padding(.top, 28).padding(.bottom, 12)
        } footer: {
            Button("收起来", action: close).buttonStyle(.enamel())
        }
    }
}

/// What is left once the answer is put away or the app has been away. It says nothing about the workout, not even whether there was an answer.
private struct PutAwayPage: View {
    let close: () -> Void
    @AccessibilityFocusState private var onTitle: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // At the top, away from 收起来. On the left, away from 说说感受 on the page underneath: a double tap must not open it again.
            Button("关闭", action: close).buttonStyle(.enamelSecond()).fixedSize().accessibilitySortPriority(-1)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("已收起").type(34, .semibold).accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("feedbackPutAway").accessibilityFocused($onTitle)
                    Text("想改或删除，先点“关闭”，再点“说说感受”。").type(24, cap: 48)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .accessibilityElement(children: .contain)
        .foregroundStyle(Color.enamelInk).padding(20)
        .background(Color.porcelain.ignoresSafeArea())
        .task { onTitle = true }
    }
}

private struct AnswerPlate: ButtonStyle {
    let on: Bool
    let height: CGFloat
    var edge = Color.fieldLine

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22)
        configuration.label.fontWeight(.semibold).foregroundStyle(edge == .enamel ? Color.enamel : .enamelInk)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(on ? Color.enamelPale : .paper, in: shape)
            .overlay { shape.strokeBorder(on ? Color.enamel : edge, lineWidth: on ? 5 : 2.5) }
            .overlay { shape.fill(.black.opacity(configuration.isPressed ? 0.12 : 0)) }
            .contentShape(shape)
    }
}

private struct PrivacyCover: View {
    var body: some View {
        ZStack {
            Color.porcelain
            Text(verbatim: "硬朗").font(.largeTitle.bold()).foregroundStyle(Color.enamel)
                .accessibilityIdentifier("feedbackCover")
        }
        .ignoresSafeArea()
    }
}
