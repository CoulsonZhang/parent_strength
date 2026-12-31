// Review shortcuts for internal builds. A formal Release build defines neither DEBUG nor INTERNAL, so nothing in this file is
// compiled into it: no switch, no button, no route. tools/archive.sh adds INTERNAL only when INTERNAL=1 is given, and
// tools/check-ipa.sh refuses an app that has these tools but is not marked for internal testing only.
#if DEBUG || INTERNAL
import SwiftData
import SwiftUI

enum InternalTools {
    static let key = "internalShortcuts"
    /// Looked for in the binary by tools/check-ipa.sh. Printed when the settings page opens, so the compiler keeps it.
    static let marker = "HARDY_INTERNAL_TOOLS"
    static let taps = 7
    static var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "") (\(info?["CFBundleVersion"] as? String ?? ""))"
    }
}

/// Set by the pages someone unwell sees, 32 and 33. The shortcuts are not there at all while one is showing.
struct HidesShortcuts: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

// MARK: The way in

/// The version, small, below the last row of settings. Seven taps open the internal page. Nothing says so.
struct InternalVersionTag: View {
    @State private var taps = 0
    @State private var last = Date.distantPast
    @State private var open = false

    var body: some View {
        Text(InternalTools.version).font(.system(size: 13)).foregroundStyle(Color.ink.opacity(0.45))
            .frame(width: 160, height: 36).contentShape(Rectangle())
            .onTapGesture {
                taps = Date().timeIntervalSince(last) < 1.5 ? taps + 1 : 1
                last = Date()
                if taps >= InternalTools.taps { taps = 0; open = true }
            }
            .accessibilityIdentifier("internalVersion")
            .sheet(isPresented: $open) { InternalSettings() }
    }
}

struct InternalSettings: View {
    @AppStorage(InternalTools.key) private var on = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("悬浮快捷按钮", isOn: $on).accessibilityIdentifier("internalSwitch")
                } footer: { Text("打开后，屏幕右侧有一个小按钮，可以拖开。身体不舒服和有 120 的页面上不显示。") }
                Section("练习中") {
                    Text("下一个动作：连同中间的休息一起跳过")
                    Text("结束这一段：这一组、这次休息，或这个热身动作")
                    Text("快进 10 秒")
                    Text("直接到练后三问")
                }
                Section("其他页面") {
                    Text("直接到练后三问，或直接到练完页（说说感受）")
                    Text("换陪练的人、换成长辈或家人")
                    Text("重置今日记录")
                }
                Section("注意") {
                    Text("快进过去的时间按练过记，用来看完整的练完页。它会算进练习次数和下一次的安排。看完请点“重置今日记录”。")
                }
                Section { LabeledContent("版本", value: InternalTools.version) }
            }
            .navigationTitle("内部设置").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("完成") { dismiss() } }
        }
        .onAppear { print(InternalTools.marker) }
    }
}

// MARK: The floating button

struct ShortcutAction: Identifiable {
    let title: String
    let icon: String
    var destructive = false
    let run: () -> Void
    var id: String { title }
}

/// Above the page and outside its tap guard. Absent when the switch is off, on emergency pages, and when the app is not in front,
/// so it is never in the app switcher. A sheet, such as 说说感受 and its cover, is always above it.
struct ShortcutLayer: View {
    let hidden: Bool
    /// The one-tap action while training.
    let next: (() -> Void)?
    let actions: [ShortcutAction]
    @AppStorage(InternalTools.key) private var on = false
    @Environment(\.scenePhase) private var phase
    @State private var open = false
    @State private var offset = CGSize.zero
    @GestureState private var drag = CGSize.zero
    @State private var confirming: ShortcutAction?

    static let size: CGFloat = 44

    var body: some View {
        if on, !hidden, phase == .active {
            GeometryReader { space in
                VStack(spacing: 10) {
                    if let next { circle("forward.end.fill", "内部：下一个动作", "internalNext", next) }
                    circle("wrench.and.screwdriver.fill", "内部：快捷菜单", "internalMenu") { open = true }
                }
                .offset(x: offset.width + drag.width, y: offset.height + drag.height)
                .highPriorityGesture(DragGesture(minimumDistance: 10).updating($drag) { value, state, _ in state = value.translation }
                    .onEnded { value in offset = Self.settled(offset, value.translation, in: space.size) })
                .frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 6)
                .padding(.top, space.size.height * 0.22)
            }
            .sheet(isPresented: $open) { menu }
            .confirmationDialog("删掉今天的练习、三问和感受？其他日子不动。", isPresented: Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } }),
                                titleVisibility: .visible, presenting: confirming) { action in
                Button(action.title, role: .destructive, action: action.run)
                Button("取消", role: .cancel) {}
            }
        }
    }

    /// Never dragged off the screen.
    static func settled(_ old: CGSize, _ move: CGSize, in space: CGSize) -> CGSize {
        CGSize(width: min(0, max(size + 12 - space.width, old.width + move.width)),
               height: min(space.height * 0.78 - 2 * size - 10, max(-space.height * 0.22, old.height + move.height)))
    }

    private func circle(_ icon: String, _ label: String, _ id: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                .frame(width: Self.size, height: Self.size)
                .background(Color.purple.opacity(0.75), in: Circle()).contentShape(Circle())
        }
        .buttonStyle(.plain).accessibilityLabel(label).accessibilityIdentifier(id)
    }

    private var menu: some View {
        NavigationStack {
            List(actions) { action in
                Button(role: action.destructive ? .destructive : nil) {
                    open = false
                    if action.destructive { Task { try? await Task.sleep(for: .seconds(0.6)); confirming = action } } else { action.run() }
                } label: { Label(action.title, systemImage: action.icon) }
            }
            .navigationTitle("内部快捷").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("取消") { open = false } }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: What the shortcuts do

extension WorkoutTimer {
    /// To the end of this set, rest or warm-up movement.
    var untilNextPart: Duration {
        guard let current else { return .zero }
        guard let step = smallMoveIndex else { return remaining }
        return remaining - .seconds(current.seconds - (step + 1) * SmallMove.seconds)
    }

    /// To the start of the next movement, across any rest or change between them. To the end after the last one.
    var untilNextMove: Duration {
        guard state != .finished else { return .zero }
        var copy = self, total = Duration.zero
        copy.resume()
        repeat {
            let step = copy.untilNextPart
            total += step
            copy.advance(by: step)
        } while copy.state == .running && !copy.isMoving
        return total
    }

    private var isMoving: Bool {
        if case .work = current?.phase { return true }
        return smallMoveIndex != nil
    }

    var untilEnd: Duration { remaining + .seconds(intervals.dropFirst(index + 1).reduce(0) { $0 + $1.seconds }) }
}

extension WorkoutController {
    /// Lets time pass at once, by the same path as real time. Continues first when paused. Never from the unwell page.
    func fastForward(_ time: (WorkoutTimer) -> Duration) {
        guard outcome == nil, stage != .confirmingUnwell else { return }
        if stage == .paused || stage == .confirmingEnd { resume() }
        if stage == .resuming { advance(by: .seconds(resumeCount)) }
        guard outcome == nil, stage == .training else { return }
        let step = time(timer), end = timer.untilEnd
        // The record is made when round one is reached. Stop just before the end, so that a jump over all of it still has one.
        if step >= end, end > .seconds(1) { advance(by: end - .seconds(1)); advance(by: .seconds(1)) } else { advance(by: step) }
    }
}

extension Person {
    /// Today's sessions with their answers. The feedback on them is removed by FeedbackLifecycle once this is saved.
    func resetToday(in context: ModelContext, defaults: UserDefaults, now: Date) throws {
        let calendar = TrainingLog.mondayCalendar
        for session in sessions ?? [] where calendar.isDate(session.startedAt, inSameDayAs: now) { context.delete(session) }
        if let stopped = stoppedBeforeTrainingAt, calendar.isDate(stopped, inSameDayAs: now) { stoppedBeforeTrainingAt = nil }
        do { try context.save() } catch { context.rollback(); throw error }
        WorkoutProgress.clear(from: defaults)
    }
}
#endif
