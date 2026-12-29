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
