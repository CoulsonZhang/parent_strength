import UserNotifications

enum Reminders {
    private static let returnID = "returnToWorkout"

    /// Tuesday and Friday at 9:00. Asks for permission, so call it only after the user agrees.
    static func enable() async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        for weekday in [3, 6] {
            let content = UNMutableNotificationContent()
            content.title = "今天练一练？"
            content.body = "准备好了，就点这里开始。"
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: DateComponents(hour: 9, minute: 0, weekday: weekday), repeats: true)
            try? await center.add(UNNotificationRequest(identifier: "training\(weekday)", content: content,
                                                        trigger: trigger))
        }
    }

    /// Does nothing visible if notifications were never allowed.
    static func scheduleReturn() {
        let content = UNMutableNotificationContent()
        content.title = "训练停在这里了"
        content.body = "点一下接着练。"
        content.sound = .default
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
