import SwiftUI

/// Shown on the elder's phone before anything is shared. The preview uses their own record.
struct ConsentView: View {
    let request: ShareRequest
    let board: ElderBoard
    let decide: (Bool) -> Void

    var body: some View {
        Page(background: .porcelain) { _ in
            VStack(alignment: .leading, spacing: 0) {
                Text("\(request.requester)想看您\n哪天练过").type(38, .semibold)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader).padding(.top, 16)
                Text("\(request.requester)的手机上会这样显示：").type(23, cap: 34)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 20)
                VStack(spacing: 16) {
                    HStack(spacing: 11) {
                        MarkBadge(mark: board.elder.mark, text: board.elder.surname, size: 44)
                        Text(request.elderName).type(25, .semibold, cap: 32)
                        Spacer(minLength: 4)
                        Text("这周 \(board.weeklyCount) 次").type(24, .semibold, cap: 32)
                    }
                    .padding(.horizontal, 2)
                    WeekStrip(days: board.week, mark: board.elder.mark, size: 41)
                }
                .padding(.horizontal, 14).padding(.vertical, 18)
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 26))
                .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.enamel, lineWidth: 4) }
                .padding(.top, 12)
                promise("lock", .enamel, "哪里不舒服，不给\(request.requester)看").padding(.top, 20)
                promise("checkmark", .pine, "您随时可以停").padding(.top, 14)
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
