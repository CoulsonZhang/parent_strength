extension WorkoutTimer {
    /// Replay only the display value. The script owns the cue text and its exact onset.
    func previewTip(muted: Bool) -> String? {
        guard muted, change == .watch, let exercise = upcoming,
              ["chairStand", "wallPush", "wallHinge", "hinge", "heelRaise", "tandem",
               "toeTaps", "sideSteps"].contains(exercise.id) else { return nil }
        // Stay inside this watch interval, including after a pause or a skipped frame.
        for second in stride(from: elapsed, through: max(0, elapsed - (13 - countdown)), by: -1) {
            if let cue = VoiceScript.line(self, second), cue.id?.hasSuffix(".tip") == true {
                return cue.text
            }
        }
        return nil
    }
}
