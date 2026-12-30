import SwiftUI

struct PlaceCheckView: View {
    let back: () -> Void
    let next: () -> Void

    var body: some View {
        Page(back: back) { _ in
            VStack(alignment: .leading, spacing: 28) {
                Heading("先准备好这几样")
                row("chair.fill", "椅子靠墙，最好有扶手")
                row("table.furniture", "台面固定，双手能扶稳")
                row("shoe.fill", "穿防滑的鞋")
                row("dumbbell.fill", "哑铃和水放在桌上")
            }
            .padding(.top, 12)
        } footer: {
            Button("都准备好了，开始练", action: next).buttonStyle(.main(.enamel))
        }
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(Color.enamel)
                .frame(width: 64, height: 64)
                .background(Color.enamelPale, in: RoundedRectangle(cornerRadius: 16))
                .accessibilityHidden(true)
            Text(text).type(28, .semibold)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct BodyCheckView: View {
    let minutes: Int
    /// Over 69: the reminder stays in view here, so the full page only has to come once a year.
    var remindDoctor = false
    /// Set right after the age question, so a wrong tap can be seen and changed.
    var ageAnswer: String?
    var changeAge: () -> Void = {}
    let back: () -> Void
    let unwell: () -> Void
    let next: () -> Void

    var body: some View {
        Page(back: back) { _ in
            VStack(spacing: 16) {
                if let ageAnswer { AnswerRow(answer: ageAnswer, change: changeAge) }
                Heading("今天身体有没有不舒服？")
                Note("比如胸口痛、气短、头晕、\n关节特别疼")
                Note("今天约 \(minutes) 分钟，累了就歇。" + (remindDoctor ? "满 69 岁，建议先问过医生。" : ""))
            }
            .padding(.top, 12)
        } footer: {
            Button(action: unwell) { Label("有点不舒服", systemImage: "exclamationmark.triangle.fill") }
                .buttonStyle(.danger)
                .padding(.bottom, 8)
            Button("没有，接着准备", action: next).buttonStyle(.main(.enamel))
        }
    }
}

/// Shown at once when the red button is tapped. The advice and 120 are here already, so asking never delays help.
struct UnwellCheckView: View {
    var who = "min"
    /// After a workout there is nothing left to stop, so the button says 知道了 and a call leaves the page open.
    var afterWorkout = false
    let confirm: () -> Void
    let back: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var cannotCall = false

    var body: some View {
        WindowPage(id:32,who:who,words:afterWorkout ? [3:"知道了"] : [:]) { key in
            if key == "拨打 120" {
                openURL(URL(string:"tel://120")!) { accepted in
                    if !accepted { cannotCall = true } else if !afterWorkout { confirm() }
                }
            } else if key.hasPrefix("点错") { back() } else { confirm() }
        }.modifier(TapGuard(seconds: TapGuard.careful)).alert("这台设备不能打电话，请用别的电话拨打 120。",isPresented:$cannotCall) { Button("好的") {} }
    }

}

/// Shown when the user feels unwell, before or during a workout.
struct StopAndRestView: View {
    let duringWorkout: Bool
    var who = "min"
    /// Only before a workout, where nothing has been recorded.
    var back: (() -> Void)?
    let done: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var cannotCall = false

    var body: some View { page.modifier(TapGuard(seconds: TapGuard.careful)) }

    @ViewBuilder private var page: some View {
        if duringWorkout {
            WindowPage(id:33,who:who) { key in
                if key == "拨打 120" { openURL(URL(string:"tel://120")!) { cannotCall = !$0 } }
                else { done() }
            }.alert("这台设备不能打电话，请用别的电话拨打 120。",isPresented:$cannotCall) { Button("好的") {} }
        } else { legacy }
    }

    private var legacy: some View {
        Page(back: back) { _ in
            VStack(spacing: 20) {
                Heading("今天先休息")
                // First, so it stays visible at the largest text size on a small phone.
                Text("如果胸口痛、喘不上气、快要晕倒，马上打 120。")
                    .type(28, .semibold)
                    .foregroundStyle(Color.warning)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Note("坐下来歇一歇，告诉家人一声。不舒服一直不好，要去看医生。")
                if cannotCall { Note("这台设备不能打电话，请用别的电话拨打 120。") }
            }
            .padding(.top, back == nil ? 28 : 4)
        } footer: {
            Button {
                openURL(URL(string: "tel://120")!) { accepted in cannotCall = !accepted }
            } label: {
                Label("拨打 120", systemImage: "phone.fill")
            }
            .buttonStyle(.main(.warning))
            .padding(.bottom, 8)
            Button("好，今天不练", action: done).buttonStyle(.second(height: 72))
        }
    }
}
