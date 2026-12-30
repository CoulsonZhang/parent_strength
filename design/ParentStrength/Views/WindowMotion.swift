import Foundation

enum WindowMotion {
    struct Segment: Decodable {
        let side: String
        let from, to, seconds: Int

        init(from decoder: Decoder) throws {
            var fields = try decoder.unkeyedContainer()
            side = try fields.decode(String.self)
            from = try fields.decode(Int.self)
            to = try fields.decode(Int.self)
            seconds = try fields.decode(Int.self)
        }
    }

    private struct Sheet: Decodable { let motion: [String: [Segment]] }
    static let tracks: [String: [Segment]] = {
        guard let url = Bundle.main.url(forResource: "WindowMotion", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let sheet = try? JSONDecoder().decode(Sheet.self, from: data) else { return [:] }
        return sheet.motion
    }()

    static func pose(_ key: String, at time: Double, reduced: Bool) -> String? {
        guard let segments = tracks[key], let id = key.split(separator: ".").first else { return nil }
        var offset = max(0, time)
        for segment in segments {
            let duration = Double(segment.seconds)
            if offset < duration {
                let t = offset / duration
                let amount = t * t * (3 - 2 * t)
                let frame = Double(segment.from) + Double(segment.to - segment.from) * amount
                let side = segment.side.isEmpty ? "" : "_" + segment.side
                return String(id) + side + "_" + String(reduced ? segment.to : Int(frame.rounded()))
            }
            offset -= duration
        }
        return nil
    }
}
