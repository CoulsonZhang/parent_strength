import SwiftUI

/// One person, one main button. The room shows whichever companion they picked.
struct HomeView: View {
    let person: Person
    let start: () -> Void
    let openCalendar: () -> Void
    let openFamily: () -> Void
    let openSettings: () -> Void
    var now = Date.now

    var body: some View {
        GeometryReader { space in
            let small = space.size.height < 700
            ScrollView {
                VStack(spacing: 0) {
                    room(small).frame(minHeight: small ? 250 : 300)
                    VStack(spacing: small ? 9 : 14) {
                        Text(line).type(25, .semibold, cap: 36)
                        Button(action: start) {
                            VStack(spacing: 0) {
                                Text("开始练").type(38, .semibold, cap: 52)
                                Text("\(person.practiceStage().minutes) 分钟，跟着做").type(22, .medium, cap: 32)
                            }
                        }
                        .buttonStyle(EnamelButton(height: small ? 92 : 104, radius: 28))
                        .accessibilityIdentifier("start")
                        // Side by side while the words fit; stacked at the largest text sizes.
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 12) { more(small) }
                            VStack(spacing: 9) { more(small) }
                        }
                    }
                    .padding(.horizontal, 20).padding(.top, small ? 9 : 16).padding(.bottom, 14)
                }
                .frame(minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(Color.enamelInk)
        .background(alignment: .top) { Color.sky.frame(height: 200).ignoresSafeArea() }
        .background(Color.porcelain.ignoresSafeArea())
    }

    @ViewBuilder
    private func more(_ small: Bool) -> some View {
        Button(action: openCalendar) { Label("练习日历", systemImage: "calendar").lineLimit(1).fixedSize() }
            .buttonStyle(EnamelButton(primary: false, height: small ? 60 : 66, size: 23, cap: 34))
        Button(action: openFamily) { Label("家里人", systemImage: "person.2").lineLimit(1).fixedSize() }
            .buttonStyle(EnamelButton(primary: false, height: small ? 60 : 66, size: 23, cap: 34))
    }

    private var line: String { Self.status(TrainingLog(person), now: now) }

    private func room(_ small: Bool) -> some View {
        Color.sky
            .overlay(alignment: .bottom) {
                Image(person.companion.home).resizable().scaledToFill()
                    .accessibilityLabel(person.companion.look + "，坐在窗边").accessibilityIdentifier(person.companion.home)
            }
            .clipped()
            .overlay(alignment: .bottom) { Rectangle().fill(Color.enamel).frame(height: 7) }
            .overlay(alignment: .top) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(person.addressPrefix + Self.greeting(now)).type(small ? 34 : 42, .bold, cap: 48)
                            .lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                        Text(Self.date(now)).type(22, cap: 28).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 8)
                    Button(action: openSettings) { Label("设置", systemImage: "slider.horizontal.3") }
                        .buttonStyle(EnamelButton(primary: false, height: 56, size: 22, cap: 24, radius: 18))
                        .frame(width: 118)
                }
                .padding(.horizontal, 20).padding(.top, small ? 4 : 10)
            }
    }

    static func greeting(_ date: Date, calendar: Calendar = TrainingLog.mondayCalendar) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<11: "上午好"
        case 11..<13: "中午好"
        case 13..<18: "下午好"
        default: "晚上好"
        }
    }

    static func date(_ date: Date, calendar: Calendar = TrainingLog.mondayCalendar) -> String {
        let parts = calendar.dateComponents([.month, .day, .weekday], from: date)
        return "\(parts.month!) 月 \(parts.day!) 日，星期\(WeekStrip.names[(parts.weekday! + 5) % 7])"
    }

    static func status(_ log: TrainingLog, now: Date = .now) -> String {
        if log.trained(on: now) { return "今天练过了 ✓" }
        guard !log.days.isEmpty else { return "今天练第一次，慢慢来" }
        let count = log.count(in: .weekOfYear, of: now)
        return count == 0 ? "这周还没练" : "这周练了 \(count) 次"
    }
}
