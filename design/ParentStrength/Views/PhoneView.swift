import SwiftData
import SwiftUI

/// Opens the phone for whoever it belongs to. Asked once, on first launch.
struct PhoneView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var sharing: FamilySharing
    @StateObject private var directory = FamilyDirectory()
    @State private var destination: DeviceIdentity.Destination?
    @State private var source = FamilySource()
    @State private var failed = false
    @State private var saveFailed = false
    @State private var startingToTrain = false
    /// Setup just finished, so pairing comes next.
    @State private var isNew = false

    var body: some View {
        Group {
            switch destination {
            case let .phone(role, person?):
                RootView(person: person, role: role, source: source, pairFirst: isNew)
                    .id(person.profileID)
            case .phone(_, nil):
                if startingToTrain {
                    SetupView(step: .pick, cancel: { startingToTrain = false }) { _, companion, address in
                        save { try DeviceIdentity.startTraining(newPerson(companion, address), in: context) }
                    }
                } else {
                    FamilyView(source: source, train: { startingToTrain = true })
                }
            case .setup:
                SetupView(step: setupStep) { role, companion, address in
                    save { try DeviceIdentity.bind(role, companion.map { newPerson($0, address) }, in: context) }
                }
            case nil:
                if failed {
                    MessagePage(title: "暂时打不开练习记录", text: "记录还在，没有丢。请再试一次，还不行就请家里人看看。") {
                        Button("再试一次", action: load).buttonStyle(.main(.enamel))
                    }
                } else { Color.porcelain.ignoresSafeArea() }
            }
        }
        .environmentObject(directory)
        .preferredColorScheme(.light)
        .alert("没能保存，请再试一次", isPresented: $saveFailed) { Button("好的") {} }
        .onAppear { if destination == nil { load() } }
    }

    private var setupStep: SetupView.Step {
        #if DEBUG
        Demo.setupStep
        #else
        .who
        #endif
    }

    private func load() {
        #if DEBUG
        if Demo.isActive {
            destination = Demo.phone(context: context, directory: directory)
            source = Demo.source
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

    private func save(_ write: () throws -> DeviceIdentity.Destination) {
        do {
            let next = try write()
            isNew = true
            destination = next
        } catch { saveFailed = true }
    }
}

/// First launch. Someone who trains picks a companion and a form of address; a family member goes straight in.
struct SetupView: View {
    enum Step { case who, pick, address }

    @State var step = Step.who
    /// Only when a family member decides to train later on.
    var cancel: (() -> Void)?
    let finish: (DeviceIdentity.Role, Companion?, String) -> Void
    @State private var companion: Companion?

    var body: some View {
        Group {
            switch step {
            case .who:
                WhoView(elder: { step = .pick }, family: { finish(.family, nil, "") })
            case .pick:
                CharacterPickView(selected: companion, firstTime: true, back: cancel ?? { step = .who }) {
                    companion = $0
                    step = .address
                }
            case .address:
                AddressView(address: "", back: { step = .pick }) { finish(.elder, companion ?? Companion(id: ""), $0) }
            }
        }
        .modifier(TapGuard())
        .id(step)
    }
}

struct WhoView: View {
    let elder: () -> Void
    let family: () -> Void

    var body: some View {
        Page(background: .porcelain) { _ in
            VStack(alignment: .leading, spacing: 18) {
                Text("您是哪一位？").type(38, .bold).accessibilityAddTraits(.isHeader)
                Text("只问这一次。").type(24, cap: 34).foregroundStyle(Color.enamelSoft)
                card("我是长辈", "这是我的手机，我来练", "figure.strengthtraining.functional", primary: true, action: elder)
                    .padding(.top, 8)
                card("我是家人", "看看家里人练没练，也能一起练", "person.2.fill", primary: false, action: family)
            }
            .foregroundStyle(Color.enamelInk)
            .padding(.top, 12)
        } footer: { EmptyView() }
    }

    private func card(_ title: String, _ note: String, _ icon: String, primary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 18) {
                Image(systemName: icon).font(.system(size: 38, weight: .semibold)).frame(width: 60).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).type(36, .bold, cap: 50)
                    Text(note).type(22, .medium, cap: 32)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
        }
        .buttonStyle(EnamelButton(primary: primary, height: 150, radius: 28))
    }
}

/// Pairing, seen from the invited phone. The code gives this phone its place in the family circle.
struct JoinView: View {
    let invites: InviteService
    let skipTitle: String
    let skip: () -> Void
    let joined: (ShareRequest) -> Void
    @State private var code = ""
    @State private var message = ""
    @State private var working = false

    var body: some View {
        Page(background: .porcelain) { _ in
            VStack(alignment: .leading, spacing: 16) {
                Text("接上家里人").type(38, .semibold).accessibilityAddTraits(.isHeader)
                Text("请家里人在他们手机上点“添加成员”，再用这部手机的相机，对准出来的码。").type(24, cap: 36)
                    .fixedSize(horizontal: false, vertical: true)
                Text("扫不了，就输入码下面的 6 位数字：").type(24, .semibold, cap: 36)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 8)
                TextField("6 位数字", text: $code)
                    .keyboardType(.numberPad)
                    .font(.custom("DINAlternate-Bold", fixedSize: 44))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 84)
                    .background(Color.paper, in: RoundedRectangle(cornerRadius: 22))
                    .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Color.enamel, lineWidth: 3) }
                    .accessibilityLabel("6 位数字")
                    .onChange(of: code) { _, text in
                        let digits = String(text.filter { ("0"..."9").contains($0) }.prefix(6))
                        if digits != text { code = digits }
                        message = ""
                    }
                if !message.isEmpty { Text(message).type(24, .semibold, cap: 34).foregroundStyle(Color.warning) }
            }
            .foregroundStyle(Color.enamelInk)
            .padding(.top, 8)
        } footer: {
            Button(working ? "正在接" : "接上", action: redeem).buttonStyle(.enamel()).disabled(code.count < 6 || working)
            Button(skipTitle, action: skip).buttonStyle(.enamelSecond())
        }
    }

    private func redeem() {
        working = true
        Task {
            defer { working = false }
            do { joined(try await invites.redeem(code: code)) } catch FamilyError.invalidShare {
                message = "这个数字不对，或者过期了"
            } catch { message = "没接上，请检查网络再试" }
        }
    }
}
