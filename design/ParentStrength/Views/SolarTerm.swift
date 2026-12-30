import Foundation

/// Which of the 24 solar terms a day belongs to. It only changes the view through the window, never the training.
/// Sun's apparent longitude after Meeus, chapter 25. It runs 3 to 12 minutes early, so a term that falls within
/// minutes of midnight could show a day off. Same method as tools/v18/solar_terms.py.
enum SolarTerm {
    static let names = ["小寒", "大寒", "立春", "雨水", "惊蛰", "春分", "清明", "谷雨", "立夏", "小满", "芒种", "夏至",
                        "小暑", "大暑", "立秋", "处暑", "白露", "秋分", "寒露", "霜降", "立冬", "小雪", "大雪", "冬至"]

    /// Terms are defined on the Beijing date, wherever the phone is.
    static let beijing: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        return calendar
    }()

    static func index(on date: Date) -> Int { index(endOfDay: beijing.startOfDay(for: date).addingTimeInterval(86400)) }

    static func startsToday(_ date: Date) -> Bool { index(on: date) != index(on: date.addingTimeInterval(-86400)) }

    static func line(_ date: Date) -> String {
        let name = names[index(on: date)]
        return startsToday(date) ? "今天" + name : name + "时节"
    }

    static func image(_ date: Date) -> String { String(format: "term_%02d", index(on: date)) }

    private static func index(endOfDay date: Date) -> Int {
        Int((longitude(date) - 285 + 360).truncatingRemainder(dividingBy: 360) / 15) % 24
    }

    private static func longitude(_ date: Date) -> Double {
        let t = (date.timeIntervalSince1970 - 946_728_000 + 70) / 86400 / 36525
        let rad = Double.pi / 180, m = (357.52911 + 35999.05029 * t) * rad
        let c = (1.914602 - 0.004817 * t) * sin(m) + (0.019993 - 0.000101 * t) * sin(2 * m) + 0.000289 * sin(3 * m)
        let raw = 280.46646 + 36000.76983 * t + 0.0003032 * t * t + c - 0.00569 - 0.00478 * sin((125.04 - 1934.136 * t) * rad)
        let turn = raw.truncatingRemainder(dividingBy: 360)
        return turn < 0 ? turn + 360 : turn
    }
}
