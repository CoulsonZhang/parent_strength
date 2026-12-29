import Foundation
import SwiftData

@Model
final class Person {
    enum Role: String, Codable { case father, mother }
    private(set) var roleKey: String = ""
    var showExerciseImages: Bool = true
    var profileID: UUID? = UUID()
    @Relationship(deleteRule: .cascade, inverse: \WorkoutSession.person)
    var sessions: [WorkoutSession]?

    init(role: Role) { roleKey = role.rawValue }
}

@Model
final class WorkoutSession {
    var person: Person?
    var sessionID: UUID? = UUID()
    var startedAt: Date = Date()
    var endedAt: Date?
    enum EndReason: String, Codable { case completed, stopped, left, discomfort, expired }
    var endReason: EndReason?
    private var skippedDetails: [SkippedExercise]?
    var skippedExercises: [SkippedExercise] {
        get { skippedDetails ?? [] }
        set { skippedDetails = newValue }
    }
    var skippedCount: Int = 0
    @Relationship(deleteRule: .cascade, inverse: \CheckIn.session)
    var checkIn: CheckIn?

    init(person: Person, startedAt: Date = .now) {
        self.person = person
        self.startedAt = startedAt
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
