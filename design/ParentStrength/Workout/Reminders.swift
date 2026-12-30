import UserNotifications

@MainActor
enum Reminders {
    private static let returnID = "returnToWorkout"

    /// Tuesday and Friday at 9:00. Asks for permission, so call it only after the user agrees.
    static func enable(hour: Int = 9) async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        for weekday in [3, 6] {
            let content = UNMutableNotificationContent()
            content.title = "\u{4eca}\u{5929}\u{7ec3}\u{4e00}\u{7ec3}\u{ff1f}"
            content.body = "\u{51c6}\u{5907}\u{597d}\u{4e86}\u{ff0c}\u{5c31}\u{70b9}\u{8fd9}\u{91cc}\u{5f00}\u{59cb}\u{3002}"
            if !WorkoutSpeech.muted { content.sound = .default }
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: DateComponents(hour: hour, minute: 0, weekday: weekday), repeats: true)
            try? await center.add(UNNotificationRequest(identifier: "training\(weekday)", content: content,
                                                        trigger: trigger))
        }
    }

    static func disable() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["training3","training6"])
    }

    /// Does nothing visible if notifications were never allowed.
    static func scheduleReturn() {
        let content = UNMutableNotificationContent()
        content.title = "\u{8bad}\u{7ec3}\u{505c}\u{5728}\u{8fd9}\u{91cc}\u{4e86}"
        content.body = "\u{70b9}\u{4e00}\u{4e0b}\u{63a5}\u{7740}\u{7ec3}\u{3002}"
        if !WorkoutSpeech.muted { content.sound = .default }
        UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: returnID, content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false)))
    }

    static func cancelReturn() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [returnID])
        center.removeDeliveredNotifications(withIdentifiers: [returnID])
    }
}
