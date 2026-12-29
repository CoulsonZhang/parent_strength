enum CuePlanner {
    enum Event {
        case phase(Interval.Phase), pause, resume, skip, stop, finish
        /// A line supplied by CoachScript, delivered with the existing priority rules.
        case line(String, Priority)
    }

    enum Priority: Int, Comparable {
        case normal, safety, stop
        static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    static func priority(_ event: Event, second: Int = 0) -> Priority {
        switch (event, second) {
        case let (.line(_, priority), _): priority
        case (.stop, _): .stop
        case (.phase(.preparation), 30): .safety
        default: .normal
        }
    }

    // Whole seconds elapsed since phase entry. Control events fire once at zero.
    static func cue(_ event: Event, second: Int = 0) -> String? {
        switch (event, second) {
        case let (.line(text, _), 0): text
        case (.phase(.preparation), 0): "准备开始。椅子靠墙，穿好防滑鞋。身体不舒服，今天就不练。"
        case (.phase(.preparation), 30): "胸痛、气短、头晕或关节刺痛，请立即停止训练。"
        case (.phase(.warmup), 0): "开始热身。扶稳椅背，慢慢原地踏步。"
        case (.phase(.warmup), 90): "放松肩膀，保持自然呼吸。"
        case let (.phase(.work(round, exercise)), 0): "第\(round)轮，\(exercise.name)。慢慢来。"
        case (.phase(.work), 20): "自然呼吸，保持能说话的速度。"
        case (.phase(.transition), 0): "换动作。先站稳，再准备下一个动作。"
        case (.phase(.rest), 0): "第一轮结束，休息四十五秒。"
        case (.phase(.rest), 35): "准备第二轮。"
        case (.phase(.cooldown), 0): "开始放松，慢慢调整呼吸。"
        case (.pause, 0): "已暂停，请站稳。"
        case (.resume, 0): "继续训练。"
        case (.skip, 0): "已跳过。"
        case (.stop, 0): "请立即停止训练，在安全的地方休息。"
        case (.finish, 0): "今天的训练结束了。"
        default: nil
        }
    }
}
