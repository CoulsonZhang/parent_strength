#if DEBUG
import SwiftData
import SwiftUI

/// Walks every designed screen once, presses its real buttons to reach the state in the mockup, and saves what the
/// window drew. Launch with -demo tour. Pictures land in Documents/tour, without the status bar.
/// tools/v26/tour.sh runs it and compares the result with the design.
struct DesignTour: View {
    struct Step {
        let file: String
        let demo: String
        var options: [String: String] = [:]
        var taps: [String] = []
        /// Moves the workout to the moment in the mockup: the words, the number and the picture.
        var moment: (cue: String, number: Int, pose: String?)?

        @MainActor static var missed: [String] = []

        @MainActor func seek(_ workout: WorkoutController) {
            guard let moment else { return }
            for _ in 0..<12_000 where workout.outcome == nil {
                let scene = PlayerScene(workout.timer)
                let window = TrainingWindow(timer: workout.timer, scene: scene, showCoach: true, volumeLow: false)
                if window.cue == moment.cue, (scene.rep ?? workout.timer.visibleCountdown) == moment.number,
                   moment.pose == nil || window.pose == moment.pose { return }
                workout.advance(by: .milliseconds(125))
            }
            Self.missed.append(file)
        }
    }

    static let steps: [Step] = {
        let today = ["demoToday": "1"]
        func train(_ file: String, _ cue: String, _ number: Int, _ pose: String? = nil, _ demo: String = "workout", _ taps: [String] = []) -> Step {
            Step(file: file, demo: demo, taps: taps, moment: (cue, number, pose))
        }
        func at(_ file:String, _ seconds:Int, _ taps:[String] = [], demo:String = "workout") -> Step {
            Step(file:file,demo:demo,options:["demoAt":String(seconds)],taps:taps)
        }
        return [
            Step(file:"94_live",demo:"familyExpired"),
            Step(file:"95_live",demo:"familyOffline"),
            Step(file:"91_live",demo:"wrongCode"),
            Step(file:"88_join_offline",demo:"joinOffline"),
            Step(file:"88_live",demo:"offlineVideo"),
            Step(file:"92_live",demo:"elderFamily",options:today),
            Step(file:"93_live",demo:"home",taps:["设置","家里人"]),
            Step(file:"87_second_failure",demo:"retry",taps:["再点一次"]),
            Step(file:"86_live",demo:"checkin",taps:["正好","下一步","有","头晕","下一步"]),
            Step(file:"86_to_32",demo:"checkin",taps:["正好","下一步","有","头晕","下一步","还是不舒服"]),
            Step(file:"86_to_32_back",demo:"checkin",taps:["正好","下一步","有","头晕","下一步","还是不舒服","点错了，回去"]),
            Step(file:"42_to_32_back",demo:"checkin",taps:["正好","下一步","有","膝盖","胸口痛\n喘不上气","下一步","点错了，回去"]),
            Step(file:"42_to_32_guo",demo:"checkin",options:["demoCompanion":"guo"],taps:["正好","下一步","有","胸口痛\n喘不上气","下一步"]),
            Step(file:"65_to_33",demo:"previousStop",taps:["胸口痛过，或者头晕过"]),
            Step(file:"33_to_32",demo:"previousStop",taps:["胸口痛过，或者头晕过","还是不舒服"]),
            Step(file:"89_live",demo:"video"),
            Step(file:"31f_end",demo:"workout",options:["demoAt":"311"],taps:["暂停","不练了","今天都不练了"]),
            at("12b_rising",15),
            at("12b_stood",17),
            at("18a_right",191),
            at("18e_left",211),
            at("21h_table",174),
            at("21i_chair",229),
            at("21j_seated",242),
            at("21k_wall",435),
            at("21l_heel",485),
            // The week-five plan: rowing 425 to 529, the change 529 to 551, free hinge 551 to 599.
            Step(file:"21m_free_hinge",demo:"workout",options:["demoLong":"1","demoAt":"565"]),
            Step(file:"21n_free_hinge_watch",demo:"workout",options:["demoLong":"1","demoAt":"541"]),
            at("31g_choice_unwell",311,["暂停","不练了","身体不舒服"]),
            at("37a_right",966),
            at("37c_left",996),
            at("37d_ham",1027),
            at("18b_tandem_seconds",196),
            at("18c_switch",207),
            at("18d_left",216),
            at("20b_first_watch",22),
            at("20c_first_go",25),
            at("20d_finger_watch",52),
            at("20e_shift_watch",82),
            at("20f_hinge_watch",112),
            at("20g_stand_watch",142),
            at("20h_finger_go",57),
            at("20h2_finger_climb",59),
            at("20i_shift_go",85),
            at("20i2_shift_right",86),
            at("20j_shift_middle",90),
            at("20j2_shift_left",92),
            at("20k_hinge_go",115),
            at("20k2_hinge_back",120),
            at("20l_stand_go",145),
            at("20l2_stand_rising",149),
            at("20l3_stand_up",150),
            at("20l4_stand_down",153),
            at("37e_calf_setup",962),
            at("21a_finish",281),
            at("21b_breathe",285),
            Step(file:"21c_watch",demo:"workout",options:["demoAt":"290"],moment:("先看，别跟",10,"push_6")),
            at("21d_ready",297),
            at("21e_row_setup",344),
            at("21f_putdown",431),
            at("21g_cooldown",952),
            at("31b_stop_choice",311,["暂停","不练了"]),
            at("31d_undo",311,["暂停","不练了","只是这个动作","退回去，还是做吧"]),
            at("31e_resume",311,["暂停","接着练"]),
            at("37b_stretch_seconds",973),
            Step(file:"21g_cooldown_seated",demo:"workout",options:["demoLong":"1","demoPlanB":"1","demoAt":"1252"]),
            at("31e_resume_push",303,["暂停","接着练"]),
            at("31e_resume_row",368,["暂停","接着练"]),
            at("31e_resume_tandem",196,["暂停","接着练"]),
            at("31e_resume_stretch",973,["暂停","接着练"]),
            Step(file:"40_unanswered",demo:"checkin"),
            Step(file:"42_unanswered",demo:"checkin",taps:["正好","下一步","有"]),
            Step(file:"43_unanswered",demo:"checkin",taps:["正好","下一步","没有"]),
            Step(file:"46_unanswered",demo:"reminder"),
            Step(file:"42_chest_selected",demo:"checkin",taps:["正好","下一步","有","胸口痛\n喘不上气"]),
            Step(file:"42_chest_to_120",demo:"checkin",taps:["正好","下一步","有","胸口痛\n喘不上气","下一步"]),
            Step(file:"60_settings_no_service",demo:"home",options:["demoNoInvites":"1"],taps:["设置"]),
            Step(file: "01_welcome", demo: "setup"),
            Step(file: "04_character_pick", demo: "setup", taps: ["开始"]),
            Step(file: "05_voice_offer", demo: "setup", taps: ["开始", "就选这位"]),
            Step(file: "05b_other_companion", demo: "setup", taps: ["开始", "bo", "就选这位"]),
            Step(file: "06_voice_heard", demo: "setup", taps: ["开始", "就选这位", "听一听"]),
            Step(file: "02_volume", demo: "setup", taps: ["开始", "就选这位", "听一听", "声音太小"]),
            Step(file: "03_identity", demo: "identity"),
            Step(file: "10_home", demo: "home"),
            Step(file: "11_prepare_things", demo: "home", taps: ["开始练"]),
            train("12_get_ready", "坐好，马上开始", 14),
            Step(file: "13_home_after", demo: "after"),
            train("20_warmup", "原地踏步", 23, "marchStep_left_8"),
            at("21_change",235),
            train("22_chair_stand", "慢慢坐下", 3, "stand_4"),
            train("23_wall_push", "慢慢靠近", 2, "push_6"),
            train("24_row", "右手往后拉", 4, "row_7"),
            train("25_wall_hinge", "屁股向后", 1, "hinge_8"),
            train("26_heel_raise", "慢慢踮起", 5, "heel_8"),
            Step(file: "27_hold", demo: "carry"),
            train("28_rest", "坐下歇一歇", 30),
            train("29_low_volume", "站起来", 4, "stand_7", "low"),
            train("30_pause", "慢慢靠近", 2, nil, "workout", ["暂停"]),
            train("31_pause_skipped", "慢慢靠近", 2, nil, "workout", ["暂停", "不练了", "只是这个动作"]),
            train("32_unwell", "慢慢靠近", 2, nil, "workout", ["暂停", "身体不舒服"]),
            train("33_unwell_rest", "慢慢靠近", 2, nil, "workout", ["暂停", "身体不舒服", "不练了，歇着"]),
            Step(file: "40_checkin_1", demo: "checkin", taps: ["正好"]),
            Step(file: "41_checkin_2", demo: "checkin", taps: ["正好", "下一步"]),
            Step(file: "42_checkin_where", demo: "checkin", taps: ["正好", "下一步", "有", "膝盖"]),
            Step(file: "43_checkin_3", demo: "checkin", taps: ["正好", "下一步", "没有", "全都做了"]),
            Step(file: "44_done_seal", demo: "checkin", taps: ["正好", "下一步", "没有", "全都做了", "好了"]),
            Step(file: "45_done_part", demo: "checkin", taps: ["正好", "下一步", "没有", "做了大半", "好了"]),
            Step(file: "46_reminder", demo: "reminder", taps: ["上午 9 点"]),
            Step(file: "50_calendar", demo: "home", options: today, taps: ["日历"]),
            Step(file: "51_calendar_empty", demo: "calendarEmpty"),
            Step(file: "60_settings", demo: "home", options: ["demoReminder": "9"], taps: ["设置"]),
            Step(file: "61_address", demo: "home", taps: ["设置", "怎么叫您\n只说“您”"]),
            Step(file: "62_role", demo: "role"),
            Step(file: "63_again_today", demo: "home", options: today, taps: ["还想练"]),
            train("64_resume", "慢慢靠近", 2, nil, "resume"),
            Step(file: "65_last_time", demo: "previousStop"),
            Step(file: "70_family", demo: "family"),
            Step(file: "71_family_one", demo: "familyDetail"),
            Step(file: "72_family_empty", demo: "familyEmpty"),
            Step(file: "73_family_add", demo: "familySetup"),
            Step(file: "74_family_invite", demo: "familyInvite"),
            Step(file: "75_join", demo: "join", taps: ["4", "8", "2", "9"]),
            Step(file: "76_consent", demo: "oneConsent", options: today),
            Step(file: "77_who_can_see", demo: "sharing", options: today),
            Step(file: "80_companion_ask", demo: "gate"),
            Step(file: "81_companion_after", demo: "stable"),
            Step(file: "82_table_length", demo: "gate2", taps: ["有人陪着"]),
            Step(file: "83_companion_settings", demo: "support", taps: ["要人陪的动作"])
        ] + (84...95).map { Step(file:"\($0)_window",demo:"window\($0)") }
    }()

    /// The mockups' family: 妈妈 trained today, 爸爸 on Sunday, 外婆 shares nothing.
    static func fill(_ directory: FamilyDirectory, _ person: Person) {
        directory.requester = "张敏"
        let elders = FamilyFixture.elders
        if ["family", "familyDetail", "familyOffline"].contains(Demo.name) {
            directory.save(elders[0]); directory.save(elders[1])
            var silent = elders[2]
            (silent.owner, silent.profileID) = (nil, nil)
            directory.save(silent)
        }
        if Demo.name == "elderFamily" {
            var partner = elders[1]
            partner.relation = "老伴"
            directory.save(partner)
            directory.save(FamilyMember(name:"小敏",relation:"",role:.family,joined:true))
        }
        if Demo.name == "sharing" {
            directory.save(FamilyMember(name: "张敏", relation: "", role: .family, joined: true))
            directory.save(FamilyMember(name: "张强", relation: "", role: .family, joined: true))
            if let id = person.profileID, let first = directory.joined.first {
                ConsentLog().record(.granted, for: [CircleContact(id: first.id, name: first.name, role: first.role)], profile: id)
            }
        }
    }
    static let cache: FamilyCache = {
        @MainActor func days(_ list: [Int]) -> [Date] { list.map { FamilyFixture.date(2026, 12, $0) } }
        return [FamilyFixture.mother: FamilyFixture.rows(FamilyFixture.mother, days([1, 4, 8, 15, 18, 22, 29])),
                FamilyFixture.father: FamilyFixture.rows(FamilyFixture.father, days([6, 13, 23, 27]))]
    }()

    @State private var index = -1
    @State private var containers: [ModelContainer] = []

    var body: some View {
        ZStack {
            Color.white
            if index >= 0, let container = containers.last {
                if Demo.name == "retry" {
                    RetryPage(retry:{},home:{}).id(index)
                } else if let name = Demo.name, name.hasPrefix("window"), let id = Int(name.dropFirst(6)) {
                    WindowPage(id:id,disabled:id == 91 ? ["接上"] : []) { _ in }.id(index)
                } else { PhoneView().modelContainer(container).id(index) }
            }
        }
        .ignoresSafeArea()
        .task { await run() }
    }

    private func run() async {
        let folder = URL.documentsDirectory.appending(path: "tour")
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let only = UserDefaults.standard.string(forKey: "only")?.split(separator: ",").map(String.init)
        let screen = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first
        for (i, step) in Self.steps.enumerated() where only == nil || only!.contains(where: step.file.hasPrefix) {
            guard let window = screen else { continue }
            Demo.step = step
            guard let container = Demo.container() else { continue }
            UserDefaults.standard.set(Int(step.options["demoReminder"] ?? "0"), forKey: "reminderHour")
            UserDefaults.standard.set(false, forKey: "reminderAsked")
            containers.append(container)
            index = i
            try? await Task.sleep(for: .milliseconds(550))
            for tap in step.taps {
                Demo.press?(tap)
                try? await Task.sleep(for: .milliseconds(550))
            }
            try? await Task.sleep(for: .milliseconds(150))
            let picture = UIGraphicsImageRenderer(bounds: window.bounds).pngData { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
            try? picture.write(to: folder.appending(path: step.file + (window.bounds.height < 700 ? "_se" : "_pro") + ".png"))
        }
        try? Data(Step.missed.joined(separator: " ").utf8).write(to: folder.appending(path: "done"))
    }
}
#endif
