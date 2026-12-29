import SwiftUI

struct PlaceCheckView: View {
    let role: Person.Role
    let back: () -> Void
    let next: () -> Void

    var body: some View {
        Page(back: back, trailing: role) { _ in
            VStack(alignment: .leading, spacing: 28) {
                Heading("先准备好这几样")
                row("chair.fill", "椅子靠墙放稳")
                row("shoe.fill", "穿防滑的鞋")
                row("dumbbell.fill", "哑铃和水放在桌上")
            }
            .padding(.top, 12)
        } footer: {
            Button("都准备好了", action: next).buttonStyle(.main(role.color))
        }
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(role.color)
                .frame(width: 64, height: 64)
                .background(role.paleColor, in: RoundedRectangle(cornerRadius: 16))
                .accessibilityHidden(true)
            Text(text).type(28, .semibold)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct BodyCheckView: View {
    let role: Person.Role
    let back: () -> Void
    let unwell: () -> Void
    let start: () -> Void

    var body: some View {
        Page(back: back, trailing: role) { _ in
            VStack(spacing: 20) {
                Heading("今天身体有没有不舒服？")
                Note("比如胸口痛、气短、头晕、\n关节特别疼")
            }
            .padding(.top, 12)
        } footer: {
            Button(action: unwell) { Label("有点不舒服", systemImage: "exclamationmark.triangle.fill") }
                .buttonStyle(.danger)
                .padding(.bottom, 8)
            Button("没有，开始训练", action: start).buttonStyle(.main(role.color))
        }
    }
}

/// Shown when the user feels unwell, before or during a workout.
struct StopAndRestView: View {
    let duringWorkout: Bool
    let done: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var cannotCall = false

    var body: some View {
        Page { _ in
            VStack(spacing: 20) {
                Heading(duringWorkout ? "马上停下，坐稳" : "今天先休息")
                // First, so it stays visible at the largest text size on a small phone.
                Text("如果胸口痛、喘不上气、快要晕倒，马上打 120。")
                    .type(28, .semibold)
                    .foregroundStyle(Color.warning)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Note("坐下来歇一歇，告诉家人一声。不舒服一直不好，要去看医生。")
                if cannotCall { Note("这台设备不能打电话，请用别的电话拨打 120。") }
            }
            .padding(.top, 28)
        } footer: {
            Button {
                openURL(URL(string: "tel://120")!) { accepted in cannotCall = !accepted }
            } label: {
                Label("拨打 120", systemImage: "phone.fill")
            }
            .buttonStyle(.main(.warning))
            .padding(.bottom, 8)
            Button(duringWorkout ? "好，不练了" : "好，今天不练", action: done).buttonStyle(.main(.neutral))
        }
    }
}
