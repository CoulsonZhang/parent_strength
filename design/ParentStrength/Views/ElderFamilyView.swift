import SwiftUI

/// The family circle on an elder's phone: same facts as the family's phones, in the elder's text sizes.
struct ElderFamilyView: View {
    let person: Person
    let source: FamilySource
    let back: () -> Void
    let openSharing: () -> Void
    let join: () -> Void
    @EnvironmentObject private var directory: FamilyDirectory
    @EnvironmentObject private var sharing: FamilySharing

    var body: some View {
        let boards = source.boards(directory, sharing)
        Page(background: .porcelain, back: back) { _ in
            VStack(alignment: .leading, spacing: 14) {
                Text("家里人").type(38, .semibold).accessibilityAddTraits(.isHeader)
                if source.failed(sharing) { note("现在读不到消息，稍后再看。") }
                card("您自己", .own(person, now: source.clock())) {
                    Image(person.companion.selectedPortrait).resizable().scaledToFill()
                        .frame(width: 56, height: 56).clipShape(Circle())
                }
                ForEach(boards) { board in
                    card(board.member.label, board) { MarkBadge(mark: board.member.mark, text: board.member.surname, size: 56) }
                }
                if boards.isEmpty {
                    note(source.invites.isAvailable ? "接上以后，家里人练没练，这里都能看到。" : "扫码接上家里人的功能还在做。您照常练就好。")
                }
            }
            .foregroundStyle(Color.enamelInk)
        } footer: {
            if directory.joined.isEmpty {
                if source.invites.isAvailable { Button("接上家里人", action: join).buttonStyle(.enamel()) }
            } else {
                Button("谁能看我练没练", action: openSharing).buttonStyle(.enamelSecond())
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).type(24, cap: 36).foregroundStyle(Color.enamelSoft).fixedSize(horizontal: false, vertical: true)
    }

    private func card(_ name: String, _ board: MemberBoard, @ViewBuilder badge: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                badge().accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).type(28, .semibold, cap: 40)
                    Text(board.status).type(22, cap: 32).foregroundStyle(Color.enamelSoft)
                }
                Spacer(minLength: 0)
            }
            if board.state == .active { WeekStrip(days: board.week, mark: board.member.mark, size: 40) }
        }
        .padding(16)
        .background(Color.paper, in: RoundedRectangle(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.hairline, lineWidth: 2) }
        .accessibilityElement(children: .combine)
    }
}
