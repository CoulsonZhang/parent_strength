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
    /// The third companion sits in the room until another is selected.
    @State var selected: Companion?
    var firstTime = false
    var back: (() -> Void)?
    let save: (Companion) throws -> Void
    @State private var saveFailed = false

    var body: some View {
        let current = selected ?? .min
        WindowPage(id:4,who:current.rawValue,selected:[current.rawValue]) { key in
            if let option = Companion(rawValue:key) { selected = option }
            else if key == "返回" { back?() }
            else { do { try save(current) } catch { saveFailed = true } }
        }.saveRecovery($saveFailed, retry: { do { try save(current) } catch { saveFailed = true } }, home: { back?() })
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
