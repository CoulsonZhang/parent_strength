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
        if boards.isEmpty && directory.joined.isEmpty {
            WindowPage(id:93,who:person.companion.rawValue,
                       words:source.invites.isAvailable ? [:] : [2:"现在还接不上，练习照常",3:"好的"]) { key in
                if key == "返回" || !source.invites.isAvailable { back() } else { join() }
            }
        } else {
            ElderWindows(own:.own(person,now:source.clock()),boards:boards,back:back,openSharing:openSharing)
        }
    }
}

struct ElderWindows: View {
    let own: MemberBoard
    let boards: [MemberBoard]
    let back: () -> Void
    let openSharing: () -> Void

    var body: some View {
        WindowStage(id:92) { se in
            let top: CGFloat = se ? 86 : 137
            let bottom: CGFloat = se ? 580 : 741
            WindowPage(id:92,hides:{ $0.y >= top-6 && $0.y < bottom }) { key in
                if key == "返回" { back() } else { openSharing() }
            }
            ScrollView {
                VStack(spacing:se ? 4 : 8) {
                    row(own, "您自己", se)
                    ForEach(boards) { row($0, $0.member.label, se) }
                }
            }.frame(height:bottom-top).offset(y:top)
        }
    }

    private func row(_ board:MemberBoard, _ title:String, _ se:Bool) -> some View {
        let index = board.state == .notSharing ? 2 : board.day(board.now) == .trained ? 0 : 1
        let name = "scene_92_elder_family_" + (se ? "se_" : "pro_") + String(index)
        return VStack(spacing:4) {
            WindowPicture.image(name).resizable().frame(width:se ? 327 : 345,height:se ? 100 : 142)
                .overlay(alignment:.bottom) {
                    // The window ledge sticks out past the frame, and the baked picture ends there.
                    VStack(spacing:0) {
                        Color(hex:0xFFFEFA).frame(height:10).padding(.horizontal,-5)
                        Color(hex:0x8FA6AC).frame(height:4).padding(.horizontal,-3)
                    }
                }
                .overlay(alignment:.topLeading) {
                    if index == 0 {
                        Image(String(format:"seal_term_%02d_32",SolarTerm.index(on:board.now)))
                            .resizable().frame(width:36,height:58).padding(.top,15).padding(.leading,17)
                    }
                }
            HStack {
                Text(title).windowText(se ? 26 : 28,bold:true)
                Spacer()
                Text(index == 0 ? "今天练过了" : board.elderStatus).windowText(22)
            }.lineLimit(1).minimumScaleFactor(0.65).frame(height:se ? 40 : 50)
        }.frame(width:se ? 335 : 353).padding(.horizontal,20).foregroundStyle(Color.enamelInk)
    }
}
