import SwiftUI

/// Shown to whoever trains, before anything is shared. The preview uses their own record.
struct ConsentView: View {
    let request: ShareRequest
    let board: MemberBoard
    let decide: (Set<UUID>?) -> Void
    @State private var selected = Set<UUID>()

    private var one: Bool { request.audience.count == 1 }
    private var preview: MemberBoard {
        #if DEBUG
        if Demo.reference {
            // v22 draws a day that was trained.
            let day = board.calendar.startOfDay(for: Demo.referenceDay)
            return MemberBoard(member: board.member, state: .active, weeklyCount: 1, days: [day], recent: [],
                               heardThrough: day, now: Demo.referenceDay, calendar: board.calendar)
        }
        #endif
        return board
    }

    var body: some View {
        if one, let contact = request.audience.first {
            WindowPage(id:76,date:preview.now,words:[1:contact.name+"想看您练没练",4:"给"+contact.name+"看"],board:preview) { key in
                if key == "返回" { decide(nil) }
                else if key == "先不给看" { decide([]) }
                else { decide([contact.id]) }
            }
        } else { multiple }
    }
    private var multiple: some View {
        Page(background: .porcelain) { height in
            let small = height < 520
            VStack(alignment: .leading, spacing: 0) {
                Text(one ? "\(request.names)想看您\n练习的情况" : "家里 \(request.audience.count) 个人\n想看您练习的情况").type(small ? 34 : 38, .semibold)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader).padding(.top, small ? 0 : 16)
                Text("只有您选的人，能看\(ShareConsent.summary)。以后再有人来，也要您点头。").type(25, .semibold, cap: 36)
                ForEach(request.audience, id: \.id) { contact in
                    Toggle(contact.name, isOn: Binding(get: { selected.contains(contact.id) }, set: { on in
                        if on { selected.insert(contact.id) } else { selected.remove(contact.id) }
                    })).type(24, .semibold)
                }
                // Before the preview, so a small phone shows both without scrolling.
                promise("lock", .enamel, "哪里不舒服，不会给家里人看").padding(.top, small ? 8 : 20)
                promise("checkmark", .pine, "哪天不想给看了，随时能关").padding(.top, small ? 4 : 14)
                Text(one ? "\(request.names)的手机上会这样显示：" : "他们的手机上会这样显示：").type(23, cap: 34)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, small ? 10 : 20)
                VStack(spacing: small ? 10 : 16) {
                    HStack(spacing: 11) {
                        MarkBadge(mark: board.member.mark, text: board.member.surname, size: 44)
                        Text(request.memberName).type(25, .semibold, cap: 32)
                        Spacer(minLength: 4)
                        // The same words the family gets, so never 0 次.
                        Text(board.countText).type(24, .semibold, cap: 32)
                    }
                    .padding(.horizontal, 2)
                    WeekStrip(days: board.week, mark: board.member.mark, size: 41)
                }
                .padding(.horizontal, 14).padding(.vertical, small ? 12 : 18)
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 26))
                .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.enamel, lineWidth: 4) }
                .padding(.top, small ? 8 : 12)
            }
            .foregroundStyle(Color.enamelInk)
        } footer: {
            Button(selected.isEmpty ? "先接上，不给看" : "只给选中的人看") { decide(selected) }.buttonStyle(.enamel())
            Button("先不用") { decide(nil) }.buttonStyle(.enamelSecond())
        }
    }

    private func promise(_ icon: String, _ color: Color, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: icon).font(.system(size: 23, weight: .bold)).foregroundStyle(color).frame(width: 28).accessibilityHidden(true)
            Text(text).type(24, cap: 36).fixedSize(horizontal: false, vertical: true)
        }
    }
}
