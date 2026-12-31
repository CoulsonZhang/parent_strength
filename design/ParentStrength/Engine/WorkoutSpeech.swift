import AVFoundation
import Combine

@MainActor
final class WorkoutSpeech: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    static var muted: Bool {
        let process = ProcessInfo.processInfo
        return UserDefaults.standard.bool(forKey:"silentCoach") || process.environment["XCTestConfigurationFilePath"] != nil ||
            NSClassFromString("XCTestCase") != nil || process.arguments.contains("-mute") ||
            process.arguments.contains("-demo")
    }

    private var player: AVAudioPlayer?
    private lazy var mandarin = AVSpeechSynthesisVoice.speechVoices()
        .filter { $0.language == "zh-CN" && !$0.voiceTraits.contains(.isPersonalVoice) }
        .max { lhs, rhs in
            func rank(_ v: AVSpeechSynthesisVoice) -> Int {
                Int(v.quality.rawValue) * 10 - (v.identifier.contains("super-compact") ? 2 : v.identifier.contains("compact") ? 1 : 0)
            }
            return rank(lhs) < rank(rhs)
        } ?? AVSpeechSynthesisVoice(language:"zh-CN")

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

    /// Serena's recording of exactly this text. An id only chooses between recordings of the same words.
    nonisolated static func recording(_ text: String, id: String? = nil) -> URL? {
        let named = id.flatMap { VoiceScript.lines[$0] == text ? $0 : nil }
        guard let key = named ?? VoiceScript.lines.first(where: { $0.value == text })?.key else { return nil }
        return ["m4a", "wav", "mp3"].lazy.compactMap { Bundle.main.url(forResource: key, withExtension: $0) }.first
    }

    func speak(_ event: CuePlanner.Event, second: Int = 0, prefix: String = "", id: String? = nil) {
        guard !Self.muted, let text = CuePlanner.cue(event, second: second) else { return }
        let incoming = CuePlanner.priority(event, second: second)
        if (latest != nil || player != nil) && incoming < priority {
            // Keep only the latest control or phase entry during a safety warning.
            if priority == .safety && second == 0 && id == nil {
                pending = event
                pendingPrefix = prefix
            }
            return
        }
        pending = nil
        priority = incoming
        let utterance = AVSpeechUtterance(string: prefix + text)
        utterance.voice = mandarin
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.84
        // Replace stale instructions immediately, including for safety and stop.
        player?.stop()
        player = nil
        latest = utterance
        synth.stopSpeaking(at: .immediate)
        do {
            if !active {
                try audio.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
                try audio.setActive(true)
                active = true
            }
            if let url = Self.recording(prefix + text, id: id), let recording = try? AVAudioPlayer(contentsOf:url) {
                recording.delegate = self
                if recording.play() { player = recording; return }
            }
            // The system voice is the last resort. Round84Tests fails for any line of today's workouts that gets here.
            synth.speak(utterance)
        } catch {
            latest = nil
            print("Audio session unavailable: \(error)")
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        recordingEnded(ObjectIdentifier(player), failed: !flag)
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        recordingEnded(ObjectIdentifier(player), failed: true)
    }

    private nonisolated func recordingEnded(_ id: ObjectIdentifier, failed: Bool) {
        Task { @MainActor in
            guard let player, ObjectIdentifier(player) == id, let latest else { return }
            self.player = nil
            if failed && !Self.muted { synth.speak(latest) } else { ended(latest) }
        }
    }

    func silence() {
        player?.stop()
        player = nil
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
