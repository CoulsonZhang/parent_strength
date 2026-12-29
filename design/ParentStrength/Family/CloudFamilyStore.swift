import SwiftData
import CloudKit
import UIKit

enum FamilyError: Error {
    case unavailable, invalidSession, invalidShare, invalidIdentity, otherCircle
}

@MainActor
final class CloudFamilyStore: FamilyStore {
    static let identifier = "iCloud.com.coulsonz.ParentStrength"
    private lazy var container = CKContainer(identifier: Self.identifier)
    private var database: CKDatabase { container.privateCloudDatabase }
    private static let prefix = "ParentStrength-"
    private static let type = "FamilySession"

    func account() async throws -> String {
        guard try await container.accountStatus() == .available else { throw FamilyError.unavailable }
        return try await container.userRecordID().recordName
    }

    private func zone(_ profile: UUID) -> CKRecordZone.ID {
        CKRecordZone.ID(zoneName: Self.prefix + profile.uuidString, ownerName: CKCurrentUserDefaultName)
    }

    static func profile(in zone: CKRecordZone.ID) -> UUID? {
        guard zone.zoneName.hasPrefix(prefix) else { return nil }
        return UUID(uuidString: String(zone.zoneName.dropFirst(prefix.count)))
    }

    static func validInvitation(container: String, share: CKShare) -> Bool {
        container == identifier && share.publicPermission == .none &&
        share.recordID.recordName == CKRecordNameZoneWideShare &&
        profile(in: share.recordID.zoneID) != nil
    }

    static func decode(_ record: CKRecord) -> SessionSummary? {
        guard record.recordType == type, let data = record["summary"] as? Data,
              let row = SessionSummary.decodeV2(data),
              row.profileID == profile(in: record.recordID.zoneID),
              row.id.uuidString == record.recordID.recordName else { return nil }
        return row
    }

    /// Dates and durations are treated as health data. Uploads stay off in shipped builds until the privacy review.
    /// Withdrawals still go through. Debug builds reach this only from FamilyLab, with synthetic rows.
    static var uploadsAllowed: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    func write(_ publication: Publication) async throws {
        guard publication.summary == nil || Self.uploadsAllowed else { throw FamilyError.unavailable }
        let zoneID = zone(publication.profileID)
        let id = CKRecord.ID(recordName: publication.sessionID.uuidString, zoneID: zoneID)
        guard let summary = publication.summary else {
            do { _ = try await database.deleteRecord(withID: id) }
            catch let error as CKError where [.unknownItem, .zoneNotFound, .userDeletedZone].contains(error.code) {
                return
            }
            return
        }
        _ = try await database.save(CKRecordZone(zoneID: zoneID))
        let record = CKRecord(recordType: Self.type, recordID: id)
        record["summary"] = try JSONEncoder().encode(summary) as NSData
        let result = try await database.modifyRecords(saving: [record], deleting: [], savePolicy: .allKeys)
        guard let saved = result.saveResults[id] else { throw FamilyError.unavailable }
        _ = try saved.get()
    }

    func invitation(profile: UUID, delegate: UICloudSharingControllerDelegate) async throws -> UICloudSharingController {
        guard Self.uploadsAllowed else { throw FamilyError.unavailable }
        let zoneID = zone(profile)
        _ = try await database.save(CKRecordZone(zoneID: zoneID))
        let id = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
        let record: CKRecord
        do {
            record = try await database.record(for: id)
        } catch let error as CKError where error.code == .unknownItem {
            let share = CKShare(recordZoneID: zoneID)
            share.publicPermission = .none
            share[CKShare.SystemFieldKey.title] = "\u{8bad}\u{7ec3}\u{8bb0}\u{5f55}" as NSString
            record = try await database.save(share)
        }
        guard let share = record as? CKShare, share.publicPermission == .none else {
            throw FamilyError.invalidShare
        }
        let controller = UICloudSharingController(share: share, container: container)
        controller.availablePermissions = [.allowPrivate, .allowReadOnly]
        controller.delegate = delegate
        return controller
    }

    func accept(_ metadata: CKShare.Metadata) async throws {
        guard Self.validInvitation(container: metadata.containerIdentifier, share: metadata.share) else { throw FamilyError.invalidShare }
        let result = try await container.accept([metadata])
        guard let accepted = result[metadata] else { throw FamilyError.invalidShare }
        _ = try accepted.get()
    }

    func snapshot() async throws -> FamilyCache {
        let shared = container.sharedCloudDatabase
        var cache = FamilyCache()
        for zone in try await shared.allRecordZones() {
            let id = zone.zoneID
            guard let profile = Self.profile(in: id) else { continue }
            var token: CKServerChangeToken?
            var rows = [String: SessionSummary]()
            while true {
                let page = try await shared.recordZoneChanges(inZoneWith: id, since: token)
                for (key, result) in page.modificationResultsByID {
                    let record = try result.get().record
                    rows[key.recordName] = Self.decode(record)
                }
                for deletion in page.deletions { rows.removeValue(forKey: deletion.recordID.recordName) }
                guard page.moreComing else { break }
                token = page.changeToken
            }
            cache[FamilyProfile(owner: id.ownerName, profileID: profile)] = Array(rows.values)
        }
        return cache
    }
}

// Explicit owner-only preference transfer. Never place this in a shared zone.
extension CloudFamilyStore {
    static func characterRecordID(_ profile: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: "Character-" + profile.uuidString)
    }

    func syncCharacter(for person: Person, owner: String, upload: Bool) async throws {
        guard let profile = person.profileID, try await account() == owner else {
            throw FamilyError.unavailable
        }
        let id = Self.characterRecordID(profile)
        let record: CKRecord
        do {
            record = try await database.record(for: id)
        } catch let error as CKError where error.code == .unknownItem && upload {
            record = CKRecord(recordType: "CharacterPreference", recordID: id)
        }
        guard record.recordType == "CharacterPreference", try await account() == owner,
              person.profileID == profile else { throw FamilyError.unavailable }
        if upload {
            record["characterID"] = person.characterID as NSString
            _ = try await database.save(record)
        } else if let value = record["characterID"] as? String, !value.isEmpty {
            person.characterID = value
            try person.modelContext?.save()
        }
    }
}
