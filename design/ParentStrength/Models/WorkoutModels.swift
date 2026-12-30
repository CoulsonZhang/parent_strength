import Foundation
import SwiftData

@Model
final class Person {
    /// "father" or "mother" in stores written before round 16. Never shown. Only matches their unfinished workouts.
    private(set) var roleKey: String = ""
    var showExerciseImages: Bool = true
    var profileID: UUID? = UUID()
    @Relationship(deleteRule: .cascade, inverse: \WorkoutSession.person)
    var sessions: [WorkoutSession]?

    // Local SwiftData only. Never included in the family record or program snapshot.
    enum Screening: String, Codable { case under69, needsDoctor, doctorConfirmed }
    var screening: Screening?
    var screenedAt: Date?
    // Before round one there is no training day to count.
    var stoppedBeforeTrainingAt: Date?
    var hasAnsweredAgeQuestion: Bool { screening != nil }
    /// The only gate the workout itself checks.
    var mayTrain: Bool { !MVP.healthScreening || hasAnsweredAgeQuestion }

    /// Once a year, not before every workout. Answers from before round 16 carry no date and are asked once more.
    func needsAgeCheck(now: Date = .now, calendar: Calendar = .current) -> Bool {
        guard screening != nil, let screenedAt,
              let due = calendar.date(byAdding: .year, value: 1, to: screenedAt) else { return true }
        return now >= due || screenedAt > now
    }

    var characterID: String = "default"
    var addressForm: String = ""
    var addressPrefix: String {
        let name = addressForm.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "" : name + "，"
    }

    init(legacyKey: String = "") { roleKey = legacyKey }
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

    // A suspended, unconfirmed trial can only resume on the original balance move.
    func restoreStandardBalance(_ fallback: SessionProgram) throws {
        guard endedAt == nil, let move = program?.supported, fallback.replacingBalance(move) == program else { return }
        programData = try JSONEncoder().encode(fallback)
    }

    /// Under half of the exercises were done, so nobody is told they finished.
    var mostlySkipped: Bool {
        let work = (program ?? BeginnerV1.program).intervals.filter { if case .work = $0.phase { true } else { false } }.count
        return (work - skippedExercises.count) * 2 < work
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
    enum Discomfort: String, Codable { case none, knee, lowerBack, shoulder, dizziness, other
        case chest // chest pain or breathlessness, added in round 20

        /// Only these send someone to a doctor before the next workout. An ordinary ache is asked about instead.
        static let redFlags: Set<Discomfort> = [.dizziness, .chest]
        var name: String {
            switch self {
            case .none: ""
            case .knee: "膝盖"
            case .lowerBack: "腰"
            case .shoulder: "肩膀"
            case .dizziness: "头晕"
            case .other: "有地方"
            case .chest: "胸口痛或喘不上气"
            }
        }
    }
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

    init(difficulty: Difficulty, discomforts: Set<Discomfort>, completion: Completion?) {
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

extension WorkoutSession {
    func recordFeedback(_ difficulty: CheckIn.Difficulty, _ discomforts: Set<CheckIn.Discomfort>,
                        completion: CheckIn.Completion?) {
        if let checkIn {
            checkIn.difficulty = difficulty
            checkIn.discomforts = discomforts
            checkIn.completion = completion
            checkIn.recordedAt = .now
        } else {
            checkIn = CheckIn(difficulty: difficulty, discomforts: discomforts, completion: completion)
        }
    }
}
