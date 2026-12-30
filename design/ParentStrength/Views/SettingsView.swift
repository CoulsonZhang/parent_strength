import SwiftData
import SwiftUI

struct SettingsView: View {
    let person: Person
    let role: DeviceIdentity.Role
    /// Only once somebody is really connected, so it never leads to an unfinished feature.
    let showsSharing: Bool
    /// Hidden while phones cannot be connected yet.
    let canInvite: Bool
    /// How many people may look.
    let watching: Int
    let back: () -> Void
    let pickCompanion: () -> Void
    let editAddress: () -> Void
    let openSharing: () -> Void
    let openFamily: () -> Void
    let editAge: () -> Void
    let editRole: () -> Void

    @AppStorage("silentCoach") private var silent = false
    @AppStorage("reminderHour") private var hour = 0
    @StateObject private var speech = WorkoutSpeech()
    @State private var panel = 60
    @State private var gate = CompanionGate()
    private var defaults: UserDefaults {
        #if DEBUG
        if Demo.isActive { return Demo.defaults }
        #endif
        return .standard
    }

    var body: some View {
        Group {
            switch panel {
            case 46: ReminderPage { panel = 60 }
            case 2:
                WindowPage(id:2) { key in
                    if key == "返回" { panel = 60 }
                    else if key.hasPrefix("不用") { silent = true; panel = 60 }
                    else { silent = false; speech.speak(.line(VoiceScript.hello,.normal),id:"hello") }
                }.onDisappear { speech.silence() }
            case 83:
                WindowPage(id:83,who:person.companion.rawValue,
                           words:[6:gate.steps == nil ? "先练稳上面这个" : "家人陪过了",7:gate.steps == nil ? "先不做" : "会做"],
                           disabled:gate.steps == nil ? ["先不做"] : []) { key in
                    if key != "返回" {
                        gate.revoke(key == "会做" ? .toeTaps : .sideSteps)
                        gate.save(person,defaults:defaults)
                    }
                    panel = 60
                }
            default:
                SettingsPage(who: person.companion.rawValue, rows: [
                    .init(title: "陪您练的人", value: String(person.companion.look.split(separator: "，")[0]), action: pickCompanion),
                    .init(title: "声音", value: silent ? "不用声音" : "听一听，调大小") { panel = 2 },
                    .init(title: "提醒", value: hour == 0 ? "不用提醒" : hour < 12 ? "周二、周五 \(hour) 点" : "周二、周五下午 \(hour - 12) 点") { panel = 46 },
                    .init(title: "怎么叫您", value: person.addressForm.isEmpty ? "只说“您”" : person.addressForm, action: editAddress)
                ] + (MVP.asksRole ? [.init(title: "这部手机给谁用", value: role == .elder ? "长辈自己练" : "我是家人", action: editRole)] : []), extra: extra, back: back)
            }
        }.id(panel).modifier(TapGuard()).onAppear { gate = .read(person,defaults:defaults)
            #if DEBUG
            if Demo.name == "support" && !Demo.touring { panel = 83 }
            #endif
        }
    }

    /// Rows that appear only when they lead somewhere.
    private var extra: [SettingsPage.Row] {
        var rows: [SettingsPage.Row] = []
        if gate.taps != nil { rows.append(.init(title: "要人陪的动作", value: gate.steps == nil ? "1 个" : "2 个") { panel = 83 }) }
        if role == .elder, canInvite || showsSharing { rows.append(.init(title:"家里人",value:showsSharing ? "看看谁练过了" : "接上家里人",action:openFamily)) }
        if showsSharing { rows.append(.init(title: "谁能看我练没练", value: watching == 0 ? "没有人" : "\(watching) 位", action: openSharing)) }
        if MVP.healthScreening { rows.append(.init(title: "年龄", value: "", action: editAge)) }
        return rows
    }
}

struct ReminderPage: View {
    let done: () -> Void
    @State private var answer: String? = {
        #if DEBUG
        if Demo.reference { return "上午 9 点" }
        #endif
        return nil
    }()
    @AppStorage("reminderHour") private var hour = 0
    var body: some View {
        WindowPage(id:46,selected:answer.map { [$0] } ?? [],disabled:answer == nil ? ["就这样"] : []) { key in
            guard key == "就这样", let answer else { self.answer = key; return }
            hour = answer == "不用提醒" ? 0 : answer.hasPrefix("上午") ? 9 : 15
            if hour == 0 { Reminders.disable() } else { Task { await Reminders.enable(hour:hour) } }
            done()
        }.modifier(TapGuard(seconds: TapGuard.careful))
    }
}

struct AddressView: View {
    let back: () -> Void
    let save: (String) throws -> Void
    @State private var choice: AddressChoice
    @State private var custom: String
    @State private var saveFailed = false

    init(address: String, back: @escaping () -> Void, save: @escaping (String) throws -> Void) {
        self.back = back
        self.save = save
        _choice = State(initialValue: AddressChoice(address: address, name: ""))
        _custom = State(initialValue: address)
    }

    @State private var writing = false
    var body: some View {
        let text = choice.address(custom:custom)
        WindowPage(id:61,words:[3:text.isEmpty ? "自己写" : text],selected:[choice == .you ? "只说“您”" : "自己写"],
                   disabled:choice == .custom && text.isEmpty ? ["就这样叫"] : []) { key in
            switch key {
            case "返回":back()
            case "只说“您”":choice = .you
            case "自己写":writing = true
            default:do { try save(text) } catch { saveFailed = true }
            }
        }.alert("怎么叫您",isPresented:$writing) {
            TextField("最多六个字",text:$custom)
            Button("取消",role:.cancel) {}
            Button("好的") { choice = .custom }
        }.saveRecovery($saveFailed, retry: { do { try save(text) } catch { saveFailed = true } }, home: { back() })
    }

}

/// Who may see this person's days. Each member is agreed to one by one, and can be turned off any time.
struct SharingView: View {
    let person: Person
    let members: [FamilyMember]
    let date: Date
    let back: () -> Void
    @State private var granted: Set<UUID>

    init(person: Person, members: [FamilyMember], date: Date = .now, back: @escaping () -> Void) {
        self.person = person
        self.members = members
        #if DEBUG
        self.date = Demo.reference ? Demo.referenceDay : date
        #else
        self.date = date
        #endif
        self.back = back
        // Read before the first frame, so a curtain only moves when somebody moves it.
        _granted = State(initialValue: person.profileID.map { ConsentLog().granted($0) } ?? [])
    }

    var body: some View {
        CurtainsPage(viewers: members.map { .init(id: $0.id, name: $0.name.isEmpty ? $0.label : $0.name, open: granted.contains($0.id)) },
                     trained: TrainingLog(person).trained(on: Today.now), back: back) { id in
            if let member = members.first(where: { $0.id == id }) { set(member, !granted.contains(id)) }
        }
        .onAppear(perform: reload)
    }

    private func set(_ member: FamilyMember, _ on: Bool) {
        guard let profile = person.profileID else { return }
        ConsentLog().record(on ? .granted : .withdrawn, for: [CircleContact(id: member.id, name: member.name, role: member.role)], profile: profile)
        reload()
    }

    private func reload() { granted = person.profileID.map { ConsentLog().granted($0) } ?? [] }
}
