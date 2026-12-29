import SwiftUI

/// Shown to whoever trains, before anything is shared. The preview uses their own record.
struct ConsentView: View {
    let request: ShareRequest
    let board: MemberBoard
    let decide: (Bool) -> Void

    private var one: Bool { request.audience.count == 1 }

    var body: some View {
        Page(background: .porcelain) { height in
            // iPhone SE: every promise must be readable before "同意", without scrolling.
            let small = height < 520
            VStack(alignment: .leading, spacing: 0) {
                Text(one ? "\(request.names)想看您\n练习的情况" : "家里 \(request.audience.count) 个人\n想看您练习的情况").type(small ? 34 : 38, .semibold)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader).padding(.top, small ? 0 : 16)
                Text("同意以后，\(request.names)能知道您\(ShareConsent.summary)。").type(25, .semibold, cap: 36)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, small ? 8 : 14)
                Text(one ? "\(request.names)的手机上会这样显示：" : "他们的手机上会这样显示：").type(23, cap: 34)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, small ? 10 : 20)
                VStack(spacing: small ? 10 : 16) {
                    HStack(spacing: 11) {
                        MarkBadge(mark: board.member.mark, text: board.member.surname, size: 44)
                        Text(request.memberName).type(25, .semibold, cap: 32)
                        Spacer(minLength: 4)
                        Text("这周 \(board.weeklyCount) 次").type(24, .semibold, cap: 32)
                    }
                    .padding(.horizontal, 2)
                    WeekStrip(days: board.week, mark: board.member.mark, size: 41)
                }
                .padding(.horizontal, 14).padding(.vertical, small ? 12 : 18)
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 26))
                .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.enamel, lineWidth: 4) }
                .padding(.top, small ? 8 : 12)
                promise("lock", .enamel, "哪里不舒服，谁也看不到").padding(.top, small ? 12 : 20)
                promise("checkmark", .pine, "您随时可以停").padding(.top, small ? 6 : 14)
            }
            .foregroundStyle(Color.enamelInk)
        } footer: {
            Button("同意") { decide(true) }.buttonStyle(.enamel())
            Button("先不用") { decide(false) }.buttonStyle(.enamelSecond())
        }
    }

    private func promise(_ icon: String, _ color: Color, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: icon).font(.system(size: 23, weight: .bold)).foregroundStyle(color).frame(width: 28).accessibilityHidden(true)
            Text(text).type(24, cap: 36).fixedSize(horizontal: false, vertical: true)
        }
    }
}
