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
    @State private var move: String?
    @State private var ledger = LocalFeedback()
    @State private var failed = false
    @State private var notice = ""
    private let failure = "反馈没存好。可以再试，也可以直接关闭。"
    private func recorded(_ rating: LocalFeedback.Rating) -> String { "已记下“" + rating.rawValue + "”" }

    var body: some View {
        let names = moveNames(session)
        let selected = ledger.entries.first { $0.session == session.sessionID && $0.move == move }?.rating
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 8) {
                        Text("练习已保存。回答只保存在这台手机上，家里人查看的功能还没开放。")
                        Menu {
                            Button("整次练习") { move = nil }
                            ForEach(names.keys.sorted(), id: \.self) { id in
                                Button(names[id] ?? id) { move = id }
                            }
                        } label: {
                            Label("选择动作或整次练习", systemImage: "chevron.down")
                                .frame(maxWidth: .infinity, minHeight: 56).contentShape(Rectangle())
                        }
                        Text((move.flatMap { names[$0] } ?? "整次练习") + "怎么样？").font(.title2.bold())
                        Text("点一下就记下，改选会替换上次的回答。").font(.body)
                        // Space for the tallest status is always there, so an answer never moves the buttons.
                        // The failure is in body size to stay on one line at 375 points, or the fourth answer leaves the SE screen.
                        ZStack(alignment: .top) {
                            Text(failure).font(.body).hidden()
                            Text(recorded(.hard)).bold().hidden()
                            if failed { Text(failure).font(.body) } else if !notice.isEmpty { Text(notice).bold() }
                        }
                    }
                    ForEach(LocalFeedback.Rating.allCases, id: \.self) { rating in
                        Button { save(rating) } label: {
                            Text((selected == rating ? "✓ " : "") + rating.rawValue)
                                .frame(maxWidth: .infinity, minHeight: 52)
                        }.buttonStyle(.bordered).accessibilityAddTraits(selected == rating ? .isSelected : [])
                    }
                    // Keeps its space too: a shorter page would scroll back under the finger.
                    Button { save(nil) } label: { Text("删除这条反馈").frame(minHeight: 52).contentShape(Rectangle()) }
                        .opacity(selected == nil ? 0 : 1).disabled(selected == nil).accessibilityHidden(selected == nil)
                }.font(.title3).padding()
            }
            .navigationTitle("说说感受").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("关闭") { dismiss() } }
            .onChange(of: move) { _,_ in notice = "" }
            .onAppear {
                if let profile = session.person?.profileID {
                    do { ledger = try FeedbackFile(profile: profile).read() }
                    catch { failed = true }
                }
            }
        }
    }

    private func save(_ rating: LocalFeedback.Rating?) {
        guard let profile = session.person?.profileID, let id = session.sessionID else { failed = true; return }
        do {
            ledger = try FeedbackFile(profile: profile).update(rating, session: id, move: move)
            failed = false
            notice = rating.map(recorded) ?? "已删除"
            UIAccessibility.post(notification: .announcement, argument: notice)
        } catch { failed = true }
    }
}

struct FeedbackHistory: View {
    let person: Person?
    @State private var entries = [LocalFeedback.Entry]()
    @State private var names = [String: String]()
    @State private var failed = false

    var body: some View {
        List {
            Text("只显示这台手机上主动记下的感受。不会发到其他手机。")
            if failed { Text("暂时读不到反馈。") }
            else if entries.isEmpty { Text("还没有反馈。") }
            else {
                Section("按反馈条数统计") {
                    let counts = LocalFeedback.counts(entries)
                    ForEach(LocalFeedback.Rating.allCases, id: \.self) { rating in
                        Text("\(rating.rawValue) · \(counts[rating, default: 0]) 条")
                    }
                }
                Section("从最近开始") {
                    ForEach(entries.indices, id: \.self) { i in
                        let entry = entries[i]
                        VStack(alignment: .leading) {
                            Text((entry.move.map { names[$0] ?? "单个动作" } ?? "整次练习") + " · " + entry.rating.rawValue)
                            Text(entry.date, format: .dateTime.year().month().day().hour().minute()).font(.subheadline)
                        }
                    }
                }
            }
        }.navigationTitle("本机反馈")
        .task {
            guard let profile = person?.profileID else { return }
            do {
                let sessions = person?.sessions ?? []
                entries = try FeedbackFile(profile: profile).read().history(for: Set(sessions.compactMap(\.sessionID)))
                let ids = Set(entries.map(\.session))
                for session in sessions where session.sessionID.map(ids.contains) == true {
                    names.merge(moveNames(session)) { first, _ in first }
                }
            } catch { failed = true }
        }
    }
}
