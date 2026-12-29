import SwiftData
import SwiftUI

/// The eight round 8 companions. Raw values are stored in Person.characterID, so never rename them.
enum Companion: String, CaseIterable {
    case lan, guo, min, qiang, yue, song, zhen, bo

    /// "default" (never chosen) and unknown IDs both show the third companion.
    init(id: String) { self = Companion(rawValue: id) ?? .min }

    /// Describes looks only, never an age or a role.
    var look: String {
        switch self {
        case .lan: "银色卷发，豆绿开衫"
        case .guo: "白短发，蓝外套"
        case .min: "齐耳短发，柿红毛衣"
        case .qiang: "黑短发，橄榄绿衫"
        case .yue: "低马尾，杏黄运动衫"
        case .song: "运动帽，藏蓝背心"
        case .zhen: "发髻，藕紫夹背心"
        case .bo: "光头白须，黛绿对襟衫"
        }
    }
    var portrait: String { "v3_\(rawValue)_pick" }
    var selectedPortrait: String { "v3_\(rawValue)_pick_on" }
    var home: String { "v3_\(rawValue)_home" }
}

extension Person {
    var companion: Companion { Companion(id: characterID) }
    var hasChosenCompanion: Bool { Companion(rawValue: characterID) != nil }
}

struct CharacterPickView: View {
    let person: Person
    var back: (() -> Void)?
    let done: () -> Void
    @Environment(\.modelContext) private var context
    @State private var selected: Companion?
    @State private var saveFailed = false

    init(person: Person, back: (() -> Void)? = nil, done: @escaping () -> Void) {
        self.person = person
        self.back = back
        self.done = done
        // Nothing is preselected the first time.
        _selected = State(initialValue: person.hasChosenCompanion ? person.companion : nil)
    }

    var body: some View {
        Page(background: .porcelain, back: back) { height in
            VStack(alignment: .leading, spacing: 0) {
                Text("选一位陪您练").type(36, .semibold).accessibilityAddTraits(.isHeader)
                if !person.hasChosenCompanion { Text("以后在“设置”里可以换").type(22, cap: 32).padding(.top, 2) }
                let tile = min(128, max(92, (height - 100) / 4 - 14))
                LazyVGrid(columns: [GridItem(spacing: 14), GridItem()], spacing: 14) {
                    ForEach(Companion.allCases, id: \.self) { portrait($0, height: tile) }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 12)
            }
            .foregroundStyle(Color.enamelInk)
        } footer: {
            if saveFailed { Text("没能保存，请再点一次").type(22, .semibold, cap: 30).foregroundStyle(Color.warning) }
            Button(selected == nil ? "先选一位" : "就选这位", action: save).buttonStyle(.enamel(height: 82)).disabled(selected == nil)
        }
    }

    private func portrait(_ companion: Companion, height: CGFloat) -> some View {
        let on = selected == companion
        let shape = RoundedRectangle(cornerRadius: 22)
        return Button { selected = companion } label: {
            Color.clear.frame(height: height)
                .overlay(alignment: .top) {
                    Image(on ? companion.selectedPortrait : companion.portrait).resizable().scaledToFill()
                }
                .clipShape(shape)
                .overlay { shape.strokeBorder(Color.hairline, lineWidth: on ? 0 : 1.5) }
                .overlay { if on { shape.inset(by: -3).stroke(Color.enamel, lineWidth: 6) } }
                .overlay(alignment: .topTrailing) {
                    if on {
                        Image(systemName: "checkmark").font(.system(size: 19, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 38, height: 38).background(Color.enamel, in: Circle()).padding(8)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(companion.look)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func save() {
        guard let selected else { return }
        do {
            try person.choose(selected, in: context)
            done()
        } catch { saveFailed = true }
    }
}

extension Person {
    @MainActor
    func choose(_ companion: Companion, in context: ModelContext) throws {
        let previous = characterID
        characterID = companion.rawValue
        do { try context.save() } catch {
            characterID = previous
            throw error
        }
    }
}
