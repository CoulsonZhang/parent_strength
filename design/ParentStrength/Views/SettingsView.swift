import SwiftData
import SwiftUI

struct SettingsView: View {
    let person: Person
    /// How many people may look.
    let watching: Int
    let back: () -> Void
    let pickCompanion: () -> Void
    let editAddress: () -> Void
    let openSharing: () -> Void
    let editAge: () -> Void
    @Environment(\.modelContext) private var context
    @State private var saveFailed = false

    var body: some View {
        Page(background: .porcelain, back: back) { _ in
            VStack(alignment: .leading, spacing: 14) {
                Text("设置").type(38, .semibold).accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    row("您的人物", person.companion.look, action: pickCompanion) {
                        Image(person.companion.selectedPortrait).resizable().scaledToFill()
                    }
                    line
                    row("怎么叫您", person.addressForm.isEmpty ? "只说“您”" : person.addressForm, action: editAddress) { icon("speaker.wave.2") }
                    line
                    row("动作图", person.showExerciseImages ? "现在显示" : "现在不显示", chevron: false, action: toggleImages) { icon("photo") }
                    line
                    row("谁能看我练没练", watching == 0 ? "没有人在看" : "\(watching) 位家里人能看", action: openSharing) { icon("person.2") }
                    line
                    row("年龄", age, action: editAge) { icon("person.text.rectangle") }
                }
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 26))
                .clipShape(RoundedRectangle(cornerRadius: 26))
                .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.enamel, lineWidth: 3) }
                if saveFailed { Text("没能保存，请再点一次").type(22, .semibold, cap: 30).foregroundStyle(Color.warning) }
            }
            .foregroundStyle(Color.enamelInk)
        } footer: { EmptyView() }
    }

    private var age: String {
        switch person.screening {
        case nil: "还没回答"
        case .under69: "还没满 69 岁"
        case .needsDoctor, .doctorConfirmed: "已满 69 岁"
        }
    }

    private var line: some View { Rectangle().fill(Color.hairline).frame(height: 2) }

    private func icon(_ name: String) -> some View {
        Color.sky.overlay { Image(systemName: name).font(.system(size: 25, weight: .semibold)).foregroundStyle(Color.enamel) }
    }

    private func row(_ title: String, _ value: String, chevron: Bool = true, action: @escaping () -> Void,
                     @ViewBuilder art: () -> some View) -> some View {
        Button(action: action) {
            HStack(spacing: 15) {
                art().frame(width: 62, height: 62).clipShape(RoundedRectangle(cornerRadius: 18)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).type(25, .semibold, cap: 36)
                    Text(value).type(21, cap: 30).foregroundStyle(Color.enamelSoft)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if chevron { Image(systemName: "chevron.right").font(.system(size: 20, weight: .bold)).foregroundStyle(Color.enamel) }
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(minHeight: 88)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggleImages() {
        person.showExerciseImages.toggle()
        do { try context.save(); saveFailed = false } catch {
            person.showExerciseImages.toggle()
            saveFailed = true
        }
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

    var body: some View {
        Page(background: .porcelain, back: back) { _ in
            VStack(alignment: .leading, spacing: 16) {
                Text("怎么叫您").type(38, .semibold).accessibilityAddTraits(.isHeader)
                AddressPicker(name: "", choice: $choice, custom: $custom, large: true)
                if saveFailed { Text("没能保存，请再点一次").type(22, .semibold, cap: 30).foregroundStyle(Color.warning) }
            }
            .foregroundStyle(Color.enamelInk)
        } footer: {
            Button("就这样叫") {
                do { try save(choice.address(custom: custom)) } catch { saveFailed = true }
            }
            .buttonStyle(.enamel())
            .disabled(choice == .custom && custom.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }
}

/// Who may see this person's days. Each member is agreed to one by one, and can be turned off any time.
struct SharingView: View {
    let person: Person
    let members: [FamilyMember]
    let back: () -> Void
    @State private var granted: Set<UUID> = []

    var body: some View {
        Page(background: .porcelain, back: back) { _ in
            VStack(alignment: .leading, spacing: 16) {
                Text(members.isEmpty ? "现在没有人在看" : "谁能看我练没练").type(36, .semibold)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                if !members.isEmpty {
                    Text("打开以后，TA能知道您\(ShareConsent.summary)。").type(24, cap: 36).fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: 0) {
                        ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                            if index > 0 { Rectangle().fill(Color.hairline).frame(height: 2) }
                            row(member)
                        }
                    }
                    .background(Color.paper, in: RoundedRectangle(cornerRadius: 26))
                    .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.enamel, lineWidth: 3) }
                }
                Label("哪里不舒服、累不累，谁也看不到，只留在这部手机上。", systemImage: "lock").type(24, cap: 36)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(Color.enamelInk)
        } footer: { EmptyView() }
            .onAppear(perform: reload)
    }

    private func row(_ member: FamilyMember) -> some View {
        let on = granted.contains(member.id)
        return Toggle(isOn: Binding(get: { on }, set: { set(member, $0) })) {
            VStack(alignment: .leading, spacing: 2) {
                Text(member.label).type(27, .semibold, cap: 38)
                Text(on ? "能看" : "看不到").type(21, cap: 30).foregroundStyle(Color.enamelSoft)
            }
        }
        .tint(.enamel)
        .padding(.horizontal, 18).padding(.vertical, 12)
        .frame(minHeight: 88)
    }

    private func set(_ member: FamilyMember, _ on: Bool) {
        guard let profile = person.profileID else { return }
        ConsentLog().record(on ? .granted : .withdrawn, for: [CircleContact(id: member.id, name: member.name, role: member.role)], profile: profile)
        reload()
    }

    private func reload() { granted = person.profileID.map { ConsentLog().granted($0) } ?? [] }
}
