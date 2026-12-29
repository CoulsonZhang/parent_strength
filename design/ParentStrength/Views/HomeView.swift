import SwiftData
import SwiftUI

/// One elder, one main button. The room shows whichever companion they picked.
struct HomeView: View {
    let person: Person
    let role: Person.Role
    let start: () -> Void
    let openCalendar: () -> Void
    let openSettings: () -> Void
    var now = Date.now
    @Query private var sessions: [WorkoutSession]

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
                        Button(action: openCalendar) { Label("练习日历", systemImage: "calendar") }
                            .buttonStyle(.enamelSecond(height: small ? 60 : 66))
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

    private var line: String {
        let status = Self.status(role, log: TrainingLog(sessions), now: now)
        return TrainingLog(sessions).hasRecords(role) ? status : "今天练第一次，慢慢来"
    }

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
                        Text(Self.date(now)).type(22, cap: 28)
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

    static func status(_ role: Person.Role, log: TrainingLog, now: Date = .now) -> String {
        if log.trained(role, on: now) { return "今天练过了 ✓" }
        // Another profile may train on another phone, so an empty history here is not "did not train".
        guard log.hasRecords(role) else { return "点这里开始" }
        let count = log.count(role, in: .weekOfYear, of: now)
        return count == 0 ? "这周还没练" : "这周练了 \(count) 次"
    }
}

/// Asked once per phone, and again from settings when a phone is shared.
struct WhoView: View {
    let choose: (Person.Role) -> Void
    let family: () -> Void

    var body: some View {
        Page(background: .porcelain) { height in
            let tall: CGFloat = min(220, max(150, (height - 100) / 2))
            VStack(alignment: .leading, spacing: 16) {
                Text("这部手机，谁来练？").type(34, .bold).accessibilityAddTraits(.isHeader)
                ForEach(Person.Role.allCases, id: \.self) { role in
                    Button { choose(role) } label: {
                        HStack(spacing: 20) {
                            RoleMark(role: role, size: 40, color: .white)
                            Text(role.title).type(48, .bold, cap: 64)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 20)
                    }
                    .buttonStyle(.main(role.color, height: tall))
                }
            }
            .padding(.top, 12)
        } footer: {
            Button("我是家人，看练没练", action: family).buttonStyle(.enamelSecond())
        }
    }
}
