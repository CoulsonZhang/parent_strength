import AVFoundation
import Combine

@MainActor
final class WorkoutSpeech: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    static var muted: Bool {
        let process = ProcessInfo.processInfo
        return UserDefaults.standard.bool(forKey:"silentCoach") || process.environment["XCTestConfigurationFilePath"] != nil ||
            NSClassFromString("XCTestCase") != nil || process.arguments.contains("-mute") ||
            process.arguments.contains("-demo")
    }

    private let synth = AVSpeechSynthesizer()
    private let audio = AVAudioSession.sharedInstance()
    private var latest: AVSpeechUtterance?
    private var priority = CuePlanner.Priority.normal
    private var pending: CuePlanner.Event?
    private var pendingPrefix = ""
    private var active = false

    override init() {
        super.init()
        synth.delegate = self
    }

    func speak(_ event: CuePlanner.Event, second: Int = 0, prefix: String = "") {
        guard !Self.muted, let text = CuePlanner.cue(event, second: second) else { return }
        let incoming = CuePlanner.priority(event, second: second)
        if latest != nil && incoming < priority {
            // Keep only the latest control or phase entry during a safety warning.
            if priority == .safety && second == 0 {
                pending = event
                pendingPrefix = prefix
            }
            return
        }
        pending = nil
        priority = incoming
        let utterance = AVSpeechUtterance(string: prefix + text)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.84
        // Replace stale instructions immediately, including for safety and stop.
        latest = utterance
        synth.stopSpeaking(at: .immediate)
        do {
            if !active {
                try audio.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
                try audio.setActive(true)
                active = true
            }
            synth.speak(utterance)
        } catch {
            latest = nil
            print("Audio session unavailable: \(error)")
        }
    }

    func silence() {
        pending = nil
        latest = nil
        synth.stopSpeaking(at: .immediate)
        releaseAudio()
    }

    private func releaseAudio() {
        guard active else { return }
        try? audio.setActive(false, options: .notifyOthersOnDeactivation)
        active = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        ended(utterance)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        ended(utterance)
    }

    private nonisolated func ended(_ utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard let latest, ObjectIdentifier(latest) == id else { return }
            self.latest = nil
            if let pending {
                speak(pending, prefix: pendingPrefix)
            } else {
                releaseAudio()
            }
        }
    }
}
