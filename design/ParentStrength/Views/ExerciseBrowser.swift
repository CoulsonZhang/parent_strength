import SwiftUI

struct ExerciseBrowser: View {
    var localPerson: Person? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var area = "全部"

    var body: some View {
        let matches = LibraryCatalog.items.filter { $0.matches(query, area: area) }
        let names = matches.filter { $0.guide == nil }
        NavigationStack {
            List {
                NavigationLink("本机反馈") { FeedbackHistory(person: localPerson) }
                Section {
                    Text("只看动作讲解，不会改动练习计划。").font(.subheadline)
                    Picker("练哪里", selection: $area) {
                        ForEach(LibraryCatalog.areas, id: \.self) { Text($0) }
                    }
                }
                if matches.isEmpty {
                    Button("没找到，清空搜索并看全部") { query = ""; area = "全部" }
                }
                if matches.count > names.count {
                    Section("有讲解 · \(matches.count - names.count)") {
                        ForEach(matches) { item in
                            if let guide = item.guide {
                                GuideLink(guide: guide, supervised: item.supervised)
                            }
                        }
                    }
                }
                if !names.isEmpty {
                    Section("只列名称，暂无讲解") {
                        ForEach(names) { Text($0.entry.name).foregroundStyle(.secondary) }
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("动作库")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "试试提菜、起身、墙边")
            .toolbar { Button("关闭") { dismiss() } }
        }
    }
}

/// Page 72 has no person, private destinations or name-only entries.
struct PublicMovementGuides: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(LibraryCatalog.items) { item in
                    if let guide = item.guide {
                        GuideLink(guide: guide, supervised: item.supervised)
                    }
                }
            }
            .navigationTitle("动作库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("关闭") { dismiss() } }
        }
    }
}

private struct GuideLink: View {
    let guide: LibraryCatalog.Guide
    let supervised: Bool

    var body: some View {
        NavigationLink {
            LibraryDetail(guide: guide, supervised: supervised)
        } label: {
            HStack {
                Image(guide.image(at: 0)).resizable().scaledToFit()
                    .frame(width: 60, height: 76).background(Color.porcelain, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text(guide.title).font(.headline)
                    Text(guide.area + " · " + guide.place).font(.subheadline)
                    if supervised { Text("要有人陪").bold() }
                }
            }
        }
    }
}

private struct LibraryDetail: View {
    let guide: LibraryCatalog.Guide
    let supervised: Bool
    @State private var started: Date?
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(guide.area + " · " + guide.place).font(.headline)
                if supervised { Text("要有人在旁边，伸手就能扶到。").bold() }
                Text("讲解还没有请专业人员看过。仅供了解，请按原计划练。")
                    .padding().background(.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
                block("什么时候别做", [guide.skip])
                VStack {
                    TimelineView(.animation(minimumInterval: 1/12, paused: started == nil || reduced)) { tick in
                        let time = reduced ? 0 : max(0, started.map { tick.date.timeIntervalSince($0) } ?? 0)
                        Image(guide.image(at: time)).resizable().scaledToFit().frame(height: 180).accessibilityHidden(true)
                    }
                    if !reduced {
                        Button(started == nil ? "看动作示意" : "停止示意") {
                            started = started == nil ? Date.now : nil
                        }.frame(minHeight: 44)
                    }
                }
                .frame(maxWidth: .infinity).background(Color.porcelain, in: RoundedRectangle(cornerRadius: 18))
                .foregroundStyle(Color.enamelInk)
                block("怎么做", guide.steps.enumerated().map { "\($0.offset + 1). \($0.element)" })
                block("陪着练时看什么", guide.care)
                block("觉得难", [guide.easy])
                block("想加难", [guide.hard])
            }.padding()
        }
        .navigationTitle(guide.title).navigationBarTitleDisplayMode(.inline)
        .onChange(of: reduced) { started = nil }
        .onDisappear { started = nil }
    }

    private func block(_ title: String, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(lines, id: \.self) { Text($0) }
        }
    }
}
