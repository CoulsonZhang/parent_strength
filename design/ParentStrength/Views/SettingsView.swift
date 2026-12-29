import SwiftData
import SwiftUI

struct SettingsView: View {
    let person: Person
    let watchers: [String]
    let back: () -> Void
    let pickCompanion: () -> Void
    let editAddress: () -> Void
    let openSharing: () -> Void
    let switchPerson: () -> Void
    @Environment(\.modelContext) private var context
    @State private var saveFailed = false

    var body: some View {
        Page(background: .porcelain, back: back) { _ in
            VStack(alignment: .leading, spacing: 14) {
                Text("设置").type(38, .semibold).accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    row("陪您练的人", person.companion.look, action: pickCompanion) {
                        Image(person.companion.selectedPortrait).resizable().scaledToFill()
                    }
                    line
                    row("怎么叫您", person.addressForm.isEmpty ? "只说“您”" : person.addressForm, action: editAddress) { icon("speaker.wave.2") }
                    line
                    row("动作图", person.showExerciseImages ? "现在显示" : "现在不显示", chevron: false, action: toggleImages) { icon("photo") }
                    line
                    row("家人", watchers.isEmpty ? "没有人在看" : watchers.joined(separator: "、") + "能看哪天练过", action: openSharing) { icon("person.2") }
                    line
                    row("换人练", "这部手机换一位", action: switchPerson) { icon("arrow.left.arrow.right") }
                }
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 26))
                .clipShape(RoundedRectangle(cornerRadius: 26))
                .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(Color.enamel, lineWidth: 3) }
                if saveFailed { Text("没能保存，请再点一次").type(22, .semibold, cap: 30).foregroundStyle(Color.warning) }
            }
            .foregroundStyle(Color.enamelInk)
        } footer: { EmptyView() }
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
    let person: Person
    let done: () -> Void
    @Environment(\.modelContext) private var context
    @State private var choice: AddressChoice
    @State private var custom: String
    @State private var saveFailed = false

    init(person: Person, done: @escaping () -> Void) {
        self.person = person
        self.done = done
        _choice = State(initialValue: AddressChoice(address: person.addressForm, name: ""))
        _custom = State(initialValue: person.addressForm)
    }

    var body: some View {
        Page(background: .porcelain, back: done) { _ in
            VStack(alignment: .leading, spacing: 16) {
                Text("怎么叫您").type(38, .semibold).accessibilityAddTraits(.isHeader)
                AddressPicker(name: "", choice: $choice, custom: $custom, large: true)
                if saveFailed { Text("没能保存，请再点一次").type(22, .semibold, cap: 30).foregroundStyle(Color.warning) }
            }
            .foregroundStyle(Color.enamelInk)
        } footer: {
            Button("就这样叫", action: save).buttonStyle(.enamel())
                .disabled(choice == .custom && custom.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func save() {
        let previous = person.addressForm
        person.addressForm = choice.address(custom: custom)
        do { try context.save(); done() } catch {
            person.addressForm = previous
            saveFailed = true
        }
    }
}
