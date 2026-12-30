import SwiftData
import SwiftUI

/// Opens the phone for whoever it belongs to. A new phone belongs to the person who trains, see MVP.asksRole.
struct PhoneView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var sharing: FamilySharing
    @StateObject private var directory = FamilyDirectory()
    @State private var destination: DeviceIdentity.Destination?
    @State private var source = FamilySource()
    @State private var retryWrite: (() -> Void)?
    @State private var failed = false
    @State private var saveFailed = false
    @State private var startingToTrain = false
    /// The same setup, but the phone becomes the elder's.
    @State private var becomingElder = false
    /// Setup just finished, so pairing comes next.
    @State private var isNew = false

    var body: some View {
        #if DEBUG
        if Demo.name == "motion" { MotionReview() }
        else { phone }
        #else
        phone
        #endif
    }

    private var phone: some View {
        Group {
            switch destination {
            case let .phone(role, person?):
                RootView(person: person, role: role, source: source, pairFirst: isNew) { change(to: $0) }
                    .id("\(role) \(person.profileID?.uuidString ?? "")")
            case .phone(_, nil):
                if startingToTrain || becomingElder {
                    SetupView(step: .pick, cancel: { startingToTrain = false; becomingElder = false }) { _, companion, address in
                        save {
                            becomingElder ? try DeviceIdentity.change(to: .elder, adding: newPerson(companion, address), in: context)
                                : try DeviceIdentity.startTraining(newPerson(companion, address), in: context)
                        }
                    }
                } else {
                    FamilyView(source: source, train: { startingToTrain = true }, becomeElder: { becomingElder = true })
                }
            case .setup:
                SetupView(step: setupStep) { role, companion, address in
                    save { try DeviceIdentity.bind(role, companion.map { newPerson($0, address) }, in: context) }
                }
            case nil:
                if failed {
                    WindowPage(id:90) { _ in load() }
                } else { Color.porcelain.ignoresSafeArea() }
            }
        }
        .environmentObject(directory)
        .preferredColorScheme(.light)
        .saveRecovery($saveFailed, retry: { retryWrite?() }, home: { retryWrite = nil; load() })
        .onAppear { if destination == nil { load() } }
    }

    private var setupStep: SetupView.Step {
        #if DEBUG
        Demo.setupStep
        #else
        .welcome
        #endif
    }

    private func load() {
        #if DEBUG
        if Demo.isActive {
            destination = Demo.phone(context: context, directory: directory)
            source = Demo.offlineSource ?? Demo.source
            return
        }
        #endif
        do {
            destination = try DeviceIdentity.resolve(in: context, legacy: .init(AppDefaults.store))
            failed = false
        } catch { failed = true }
    }

    private func newPerson(_ companion: Companion?, _ address: String) -> Person {
        let person = Person()
        if let companion { person.characterID = companion.rawValue }
        person.addressForm = address
        return person
    }

    private func change(to role: DeviceIdentity.Role) {
        save(isNew: false) { try DeviceIdentity.change(to: role, in: context) }
    }

    private func save(isNew new: Bool = true, _ write: @escaping () throws -> DeviceIdentity.Destination) {
        do {
            let next = try write()
            retryWrite = nil
            isNew = new
            startingToTrain = false
            becomingElder = false
            destination = next
        } catch { retryWrite = { save(isNew: new, write) }; saveFailed = true }
    }
}

/// First launch: a welcome, a companion, then the voice. Nothing makes a sound before 听一听 is pressed.
/// The companion is kept in memory until the last step, so leaving halfway simply starts over.
struct SetupView: View {
    @StateObject private var voice = WorkoutSpeech()
    enum Step { case welcome, who, pick, offer, heard, volume, address }

    @State var step = Step.welcome
    /// Only when a family member decides to train later on.
    var cancel: (() -> Void)?
    let finish: (DeviceIdentity.Role, Companion?, String) -> Void
    @State private var companion: Companion?

    var body: some View {
        Group {
            switch step {
            case .welcome:
                WindowPage(id:1) { _ in step = MVP.asksRole ? .who : .pick }
            case .offer:
                WindowPage(id:5,who:who) { key in
                    if key == "返回" { step = .pick }
                    // 先不听 only skips the sample. The coach still speaks during a workout.
                    else if key == "先不听" { done() }
                    else { sample() }
                }
            case .heard:
                WindowPage(id:6,who:who) { key in
                    voice.silence()
                    if key == "返回" { step = .offer }
                    else if key == "声音太小" { step = .volume }
                    else { done() }
                }
            case .volume:
                WindowPage(id:2) { key in
                    if key == "返回" { step = .heard }
                    else if key.hasPrefix("不用") { UserDefaults.standard.set(true,forKey:"silentCoach"); done() }
                    else { sample() }
                }
            case .who:
                WindowPage(id:3) { key in
                    if key == "返回" { step = .welcome }
                    else if key.hasPrefix("我是长辈") { step = .pick }
                    else { finish(.family,nil,"") }
                }
            case .pick:
                CharacterPickView(selected: companion, firstTime: true, back: cancel ?? { step = MVP.asksRole ? .who : .welcome }) {
                    companion = $0
                    if cancel == nil { step = .offer } else { finish(.elder, $0, "") }
                }
            case .address:
                AddressView(address: "", back: { step = .pick }) { finish(.elder, companion ?? Companion(id: ""), $0) }
            }
        }
        .modifier(TapGuard())
        .id(step)
        .onDisappear { voice.silence() }
    }

    private var who: String { (companion ?? .min).rawValue }
    private func done() { finish(.elder, companion ?? .min, "") }
    /// The only place in setup that speaks, and only from a button.
    private func sample() {
        step = .heard
        voice.speak(.line(VoiceScript.hello, .normal), id: "hello")
    }
}

struct RoleView: View {
    let current: DeviceIdentity.Role
    let back: () -> Void
    let save: (DeviceIdentity.Role) -> Void
    @State private var chosen: DeviceIdentity.Role

    init(current: DeviceIdentity.Role, back: @escaping () -> Void, save: @escaping (DeviceIdentity.Role) -> Void) {
        self.current = current
        self.back = back
        self.save = save
        _chosen = State(initialValue: current)
    }

    var body: some View {
        WindowPage(id:62,words:[5:chosen == current ? "不用改" : "就这样改"],
                   selected:[chosen == .elder ? "我是长辈" : "我是家人"]) { key in
            switch key {
            case "返回":back()
            case "我是长辈":chosen = .elder
            case "我是家人":chosen = .family
            default:if chosen == current { back() } else { save(chosen) }
            }
        }
    }

}

/// Pairing, seen from the invited phone. The code gives this phone its place in the family circle.
struct JoinView: View {
    let invites: InviteService
    let skipTitle: String
    let skip: () -> Void
    let joined: (ShareRequest) -> Void
    @State private var code = Self.firstCode
    @State private var message: String = {
        #if DEBUG
        if Demo.name == "wrongCode" { return "invalid" }
        if Demo.name == "joinOffline" { return Self.offline }
        #endif
        return ""
    }()
    @State private var working = false

    static let offline = "看看有没有网，再点一次"
    private static var firstCode: String {
        #if DEBUG
        Demo.reference ? "4829" : ""
        #else
        ""
        #endif
    }
    private var date: Date {
        #if DEBUG
        if Demo.reference { return Demo.referenceDay }
        #endif
        return .now
    }

    var body: some View {
        var digits = [Int:String]()
        for i in 0..<6 { digits[2+i] = i < code.count ? String(Array(code)[i]) : "" }
        let failed = !message.isEmpty && message != "invalid"
        // 88 has other words in the places where 75 and 91 have the digits.
        return WindowPage(id:message.isEmpty ? 75 : failed ? 88 : 91,date:date,words:failed ? [1:"没接上",2:message] : digits,disabled:code.count == 6 ? [] : ["接上"]) { key in
            if key == "好的" { message = "" }
            else if key == "返回" { skip() }
            else if key == "删除" { if !code.isEmpty { code.removeLast() } }
            else if key == "接上" { if code.count == 6 { redeem() } }
            else if code.count < 6 { message = ""; code += key }
        }.disabled(working)

    }

    private func redeem() {
        working = true
        Task {
            defer { working = false }
            do { joined(try await invites.redeem(code: code)) } catch FamilyError.invalidShare {
                code = ""; message = "invalid"
            } catch { message = Self.offline }
        }
    }
}
