import CloudKit
import CoreImage.CIFilterBuiltins
import SwiftUI

/// The QR carries only Apple's private invitation URL. CloudKit checks the
/// invited account and current permissions when the system opens the URL.
@MainActor
struct PairingToken {
    let profileID: UUID
    let url: URL

    init?(share: CKShare, elderID: UUID) {
        guard CloudFamilyStore.validInvitation(container: CloudFamilyStore.identifier, share: share),
              CloudFamilyStore.profile(in: share.recordID.zoneID) == elderID,
              let url = share.url, url.scheme == "https" else { return nil }
        self.profileID = elderID
        self.url = url
    }

    var qr: UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(url.absoluteString.utf8)
        guard let output = filter.outputImage,
              let image = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: image)
    }
}

struct InvitationView: View {
    let person: Person
    let back: () -> Void
    @EnvironmentObject private var sharing: FamilySharing
    @StateObject private var delegate = ShareDelegate()
    @State private var presenting = false
    @State private var busy = false
    @State private var token: PairingToken?

    var body: some View {
        Page(back: back) { _ in
            VStack(spacing: 16) {
                Heading("邀请家人")
                Note("请先通过 iCloud 邀请家人。受邀家人可以用相机扫码打开邀请。")
                if let image = token?.qr {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
                        .frame(width: 240, height: 240).padding().background(.white)
                }
                if !delegate.error.isEmpty { Note(delegate.error) }
            }
        } footer: {
            Button("管理邀请") {
                busy = true
                delegate.error = ""
                token = nil
                Task {
                    defer { busy = false }
                    do {
                        delegate.controller = try await sharing.invitation(for: person, delegate: delegate)
                        presenting = true
                    } catch { delegate.error = "无法打开邀请，请检查 iCloud。" }
                }
            }.buttonStyle(.main(.neutral)).disabled(busy)
        }
        .sheet(isPresented: $presenting, onDismiss: {
            if let share = delegate.controller?.share, let id = person.profileID {
                token = PairingToken(share: share, elderID: id)
            }
            delegate.controller = nil
        }) {
            if let controller = delegate.controller { ShareSheet(controller: controller) }
        }
    }
}
final class ShareDelegate: NSObject, ObservableObject, UICloudSharingControllerDelegate {
    @Published var error = ""
    var controller: UICloudSharingController?
    func itemTitle(for csc: UICloudSharingController) -> String? { "训练记录" }
    func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: Error) {
        self.error = error.localizedDescription
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let controller: UICloudSharingController
    func makeUIViewController(context: Context) -> UICloudSharingController { controller }
    func updateUIViewController(_ controller: UICloudSharingController, context: Context) {}
}
