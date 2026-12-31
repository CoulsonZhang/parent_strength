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
    /// Stops the spoken advice. It names the red button, so it must not go on once the phone app or another page is in front.
    var hush: () -> Void = {}
    let confirm: () -> Void
    let back: () -> Void
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var type
    @State private var cannotCall = false
    /// Set by leaving, so a late answer about the call does nothing on the next page.
    @State private var left = false

    /// At the largest sizes the heading gives up 歇一会儿, so that the signs and the red button are all visible without scrolling.
    private var words: [Int: String] {
        var words = afterWorkout ? [3: "知道了"] : [:]
        if type.isAccessibilitySize { words[0] = "先坐稳" }
        return words
    }

    var body: some View {
        WindowPage(id:32,who:who,words:words) { key in
            hush()
            if key == "拨打 120" {
                // Never held back, however often it is pressed.
                openURL(URL(string:"tel://120")!) { accepted in
                    guard !left else { return }
                    if !accepted { cannotCall = true } else if !afterWorkout { left = true; confirm() }
                }
            } else if !left {
                left = true
                if key.hasPrefix("点错") { back() } else { confirm() }
            }
        }
        #if DEBUG || INTERNAL
        .preference(key: HidesShortcuts.self, value: true)
        #endif
        .modifier(TapGuard(seconds: TapGuard.careful)).alert("这部手机打不了电话，请用别的电话打 120。",isPresented:$cannotCall) { Button("好的") {} }
    }

}

/// Shown when the user feels unwell, before or during a workout. 120 is on one page only, UnwellCheckView:
/// 还是不舒服 opens it from here.
struct StopAndRestView: View {
    let duringWorkout: Bool
    var who = "min"
    /// Only before a workout, where nothing has been recorded.
    var back: (() -> Void)?
    /// The spoken advice of the page with 120, and silence when leaving it.
    var say: () -> Void = {}
    var hush: () -> Void = {}
    let done: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var cannotCall = false
    @State private var stillUnwell = false

    var body: some View {
        page.modifier(TapGuard(seconds: TapGuard.careful)).id(stillUnwell)
            #if DEBUG || INTERNAL
            .preference(key: HidesShortcuts.self, value: true)
            #endif
    }

    @ViewBuilder private var page: some View {
        if stillUnwell {
            UnwellCheckView(who: who, afterWorkout: true, hush: hush, confirm: done, back: { stillUnwell = false })
        } else if duringWorkout {
            WindowPage(id:33,who:who) { key in
                if key == "还是不舒服" { stillUnwell = true; say() } else { done() }
            }
        } else { legacy }
    }

    private var legacy: some View {
        Page(back: back) { _ in
            VStack(spacing: 20) {
                Heading("今天先休息")
                // First, so it stays visible at the largest text size on a small phone.
                Text("胸口痛、喘不上气、快要晕倒，就按红色的按钮。")
                    .type(28, .semibold)
                    .foregroundStyle(Color.warning)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Note("坐下来歇一歇，告诉家人一声。不舒服一直不好，要去看医生。")
                if cannotCall { Note("这部手机打不了电话，请用别的电话打 120。") }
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
