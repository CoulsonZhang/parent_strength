import SwiftUI

struct RetryPage: View {
    let retry: () -> Void
    let home: () -> Void
    @State private var retried = false

    var body: some View {
        WindowPage(id:retried ? 97 : 87) { key in
            if key == "先回首页" { home() }
            else { retried = true; retry() }
        }
    }
}

extension View {
    func saveRecovery(_ failed: Binding<Bool>, retry: @escaping () -> Void, home: @escaping () -> Void) -> some View {
        self.disabled(failed.wrappedValue).accessibilityHidden(failed.wrappedValue)
            .overlay {
                if failed.wrappedValue {
                    RetryPage(retry: { failed.wrappedValue = false; retry() },
                              home: { failed.wrappedValue = false; home() })
                }
            }
    }
}

struct OfflineFamily: View {
    let boards: [MemberBoard]
    let back: () -> Void
    let refresh: () async -> Void
    @State private var loading = false

    var body: some View {
        var words = [Int:String]()
        for (i,board) in boards.prefix(2).enumerated() {
            words[3+i*2] = board.member.label
            words[4+i*2] = board.lastSeen.map { "上次看到：" + $0 } ?? board.status
        }
        // Nothing older to show: do not point at it.
        if boards.allSatisfy({ $0.lastSeen == nil }) { words[2] = "过一会儿再试" }
        return WindowPage(id:95,words:words,disabled:loading ? ["再试一次"] : [],hides:{
            guard $0.key == nil else { return false }
            if let name = $0.name, name.hasPrefix("scene_95") {
                return boards.count <= (name.hasSuffix("_1") ? 1 : 0)
            }
            return ($0.index ?? 0) >= 3 + 2 * boards.count
        }) { key in
            if key == "返回" { back() } else {
                loading = true
                Task { await refresh(); loading = false }
            }
        }
    }
}
