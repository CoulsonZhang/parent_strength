import Foundation
import SwiftData

@Model
final class Person {
    struct Role: RawRepresentable, Hashable, Codable {
        let rawValue: String
        init?(rawValue: String) {
            guard rawValue == "father" || rawValue == "mother" || UUID(uuidString: rawValue) != nil else { return nil }
            self.rawValue = rawValue
        }
        static let father = Self(rawValue: "father")!
        static let mother = Self(rawValue: "mother")!
        var title: String { "我" }
    }

    private(set) var legacyKey: String?

    func migrateKey() {
        if ["father", "mother"].contains(roleKey) { legacyKey = roleKey }
        if profileID == nil { profileID = UUID() }
        roleKey = profileID!.uuidString
    }
    private(set) var roleKey: String = ""
    var showExerciseImages: Bool = true
    var profileID: UUID? = UUID()
    @Relationship(deleteRule: .cascade, inverse: \WorkoutSession.person)
    var sessions: [WorkoutSession]?

    // Local SwiftData only. Never included in the family record or program snapshot.
    enum Screening: String, Codable { case under69, needsDoctor, doctorConfirmed }
    var screening: Screening?
    var hasAnsweredAgeQuestion: Bool { screening != nil }

    var characterID: String = "default"
    var addressForm: String = ""
    var addressPrefix: String {
        let name = addressForm.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "" : name + "\u{ff0c}"
    }

    init(role: Role? = nil) { roleKey = role?.rawValue ?? "" }
}

@Model
final class WorkoutSession {
    var person: Person?
    var sessionID: UUID? = UUID()
    var startedAt: Date = Date()
    var endedAt: Date?
    var activeSeconds: Int?
    var startTimeZoneID: String?
    enum EndReason: String, Codable { case completed, stopped, left, discomfort, expired }
    var endReason: EndReason?
    private var skippedDetails: [SkippedExercise]?
    var skippedExercises: [SkippedExercise] {
        get { skippedDetails ?? [] }
        set { skippedDetails = newValue }
    }
    var skippedCount: Int = 0
    var restedEarly: Bool = false
    @Relationship(deleteRule: .cascade, inverse: \CheckIn.session)
    var checkIn: CheckIn?

    private var programData: Data?
    var program: SessionProgram? {
        programData.flatMap { try? JSONDecoder().decode(SessionProgram.self, from: $0) }
    }

    init(person: Person, startedAt: Date = .now, program: SessionProgram? = nil) {
        if let program { programData = try! JSONEncoder().encode(program) }
        self.person = person
        self.startedAt = startedAt
        startTimeZoneID = TimeZone.current.identifier
    }
}

@Model
final class CheckIn {
    enum Difficulty: String, Codable { case easy, moderate, challenging, tooHard }
    enum Discomfort: String, Codable { case none, knee, lowerBack, shoulder, dizziness, other }
    enum Completion: String, Codable { case full, partial, stopped }

    var session: WorkoutSession?
    var difficulty: Difficulty?
    var completion: Completion?
    var recordedAt: Date? = Date()

    // Preserve the original single selection when opening a round-one store.
    private var discomfort: Discomfort?
    private var selectedKeys: String?

    var discomforts: Set<Discomfort> {
        get {
            guard let selectedKeys else { return [discomfort ?? .none] }
            return Set(selectedKeys.split(separator: ",").compactMap { Discomfort(rawValue: String($0)) })
        }
        set {
            let symptoms = newValue.subtracting([.none])
            let choices: Set<Discomfort> = symptoms.isEmpty ? [.none] : symptoms
            selectedKeys = choices.map(\.rawValue).sorted().joined(separator: ",")
        }
    }

    init(difficulty: Difficulty, discomforts: Set<Discomfort>, completion: Completion) {
        self.difficulty = difficulty
        self.completion = completion
        self.discomforts = discomforts
    }

    init(difficulty: Difficulty, discomfort: Discomfort, completion: Completion) {
        self.difficulty = difficulty
        self.discomfort = discomfort
        self.completion = completion
    }
}
