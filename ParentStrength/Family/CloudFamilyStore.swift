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
    private static let prefix = "ParentStrength-v3-"
    private static let type = "FamilySession"

    func account() async throws -> String {
        guard try await container.accountStatus() == .available else { throw FamilyError.unavailable }
        return try await container.userRecordID().recordName
    }

    static func zoneName(_ profile: UUID, grant: UUID) -> String {
        prefix + profile.uuidString + "." + grant.uuidString
    }

    static func profile(in zone: CKRecordZone.ID) -> UUID? {
        guard zone.zoneName.hasPrefix(prefix) else { return nil }
        let parts = zone.zoneName.dropFirst(prefix.count).components(separatedBy: ".")
        guard parts.count == 2, UUID(uuidString: parts[1]) != nil else { return nil }
        return UUID(uuidString: parts[0])
    }

    private static func matches(_ share: CKShare, viewer: String) -> Bool {
        let guests = share.participants.filter { $0.role != .owner }
        return validInvitation(container: identifier, share: share) && guests.count == 1 &&
            guests[0].permission == .readOnly && guests[0].role == .privateUser &&
            guests[0].userIdentity.userRecordID?.recordName == viewer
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
        let name = publication.recipient.map { Self.zoneName(publication.profileID, grant: $0.grant) }
            ?? "ParentStrength-" + publication.profileID.uuidString
        let zoneID = CKRecordZone.ID(zoneName: name, ownerName: CKCurrentUserDefaultName)
        let id = CKRecord.ID(recordName: publication.sessionID.uuidString, zoneID: zoneID)
        guard let summary = publication.summary else {
            do { _ = try await database.deleteRecord(withID: id) }
            catch let error as CKError where [.unknownItem, .zoneNotFound, .userDeletedZone].contains(error.code) {
                return
            }
            return
        }
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
        guard let target = publication.recipient, try await account() == target.owner,
              let share = try await database.record(for: shareID) as? CKShare,
              Self.matches(share, viewer: target.viewer),
              share.participants.contains(where: { $0.role == .privateUser && $0.acceptanceStatus == .accepted })
        else { throw FamilyError.invalidShare }
        let record = CKRecord(recordType: Self.type, recordID: id)
        record["summary"] = try JSONEncoder().encode(summary) as NSData
        let result = try await database.modifyRecords(saving: [record], deleting: [], savePolicy: .allKeys)
        guard let saved = result.saveResults[id] else { throw FamilyError.unavailable }
        _ = try saved.get()
    }

    // Never present a multi-participant editor for a populated zone.
    func invitation(profile: UUID, email: String) async throws -> (Recipient, CKShare) {
        guard Self.uploadsAllowed else { throw FamilyError.unavailable }
        let owner = try await account()
        let results = try await container.shareParticipants(forEmailAddresses: [email])
        guard let participant = try results[email]?.get(),
              let viewer = participant.userIdentity.userRecordID?.recordName,
              viewer != owner else { throw FamilyError.invalidShare }
        // Reopen this person's current invitation without changing its audience.
        for zone in try await database.allRecordZones() where Self.profile(in: zone.zoneID) == profile {
            let id = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
            do {
                guard let share = try await database.record(for: id) as? CKShare,
                      Self.matches(share, viewer: viewer),
                      let grant = UUID(uuidString: String(zone.zoneID.zoneName.suffix(36))) else { continue }
                return (Recipient(owner: owner, viewer: viewer, grant: grant), share)
            } catch let error as CKError where error.code == .unknownItem { continue }
        }
        let target = Recipient(owner: owner, viewer: viewer, grant: UUID())
        let zone = CKRecordZone(zoneName: Self.zoneName(profile, grant: target.grant))
        _ = try await database.save(zone)
        let share = CKShare(recordZoneID: zone.zoneID)
        share.publicPermission = .none
        participant.permission = .readOnly
        share.addParticipant(participant)
        share[CKShare.SystemFieldKey.title] = "训练记录" as NSString
        guard try await account() == owner, let saved = try await database.save(share) as? CKShare,
              Self.matches(saved, viewer: viewer) else { throw FamilyError.invalidShare }
        return (target, saved)
    }

    func revoke(profile: UUID, recipient: Recipient) async throws {
        guard try await account() == recipient.owner else { throw FamilyError.invalidShare }
        let zone = CKRecordZone.ID(zoneName: Self.zoneName(profile, grant: recipient.grant),
                                   ownerName: CKCurrentUserDefaultName)
        do { _ = try await database.deleteRecordZone(withID: zone) }
        catch let error as CKError where [.zoneNotFound, .userDeletedZone].contains(error.code) { return }
    }

    func accept(_ metadata: CKShare.Metadata) async throws {
        guard Self.validInvitation(container: metadata.containerIdentifier, share: metadata.share) else { throw FamilyError.invalidShare }
        let result = try await container.accept([metadata])
        guard let accepted = result[metadata] else { throw FamilyError.invalidShare }
        _ = try accepted.get()
    }

    func snapshot() async throws -> FamilyCache {
        let viewer = try await account()
        let shared = container.sharedCloudDatabase
        var cache = FamilyCache()
        for zone in try await shared.allRecordZones() {
            let id = zone.zoneID
            guard let profile = Self.profile(in: id) else { continue }
            let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: id)
            guard let share = try await shared.record(for: shareID) as? CKShare,
                  Self.matches(share, viewer: viewer) else { continue }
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
