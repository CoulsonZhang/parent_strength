enum ExerciseLibrary {
    // Frozen for progress written before session snapshots.
    static let original: [Exercise] = [
        Exercise(id: "chairStand", version: 1, name: "椅子起立", target: "8–12 次",
                 pattern: .squat, equipment: [.chair], contraindications: [.knee],
                 easier: "higher-chair", harder: "slow-descent",
                 guide: ExerciseGuide(name: "椅子起立", amount: "8-12 次", hint: "脚踩稳，慢慢坐下",
                      setup: "坐到椅子前半边，脚踩稳",
                      spokenAmount: "做八到十二次，慢慢来。", spokenHint: "站起来呼气，慢慢坐下。",
                      spokenSetup: "坐到椅子前半边，脚踩稳。", image: "01_chair_stand")),
        Exercise(id: "wallPush", version: 1, name: "墙面/桌面斜板俯卧撑", target: "8–12 次",
                 pattern: .push, equipment: [.wall], contraindications: [.shoulder],
                 easier: "closer-to-wall", harder: "fixed-counter",
                 guide: ExerciseGuide(name: "推墙俯卧撑", amount: "8-12 次", hint: "身体挺直，慢慢推",
                      setup: "面对墙，双手扶墙",
                      spokenAmount: "做八到十二次，慢慢来。", spokenHint: "身体挺直，慢慢靠近，再推开。",
                      spokenSetup: "面对墙，双手扶墙。", image: "02_wall_pushup")),
        Exercise(id: "row", version: 1, name: "扶桌单臂哑铃划船", target: "每侧 8–12 次",
                 pattern: .pull, equipment: [.table, .dumbbell], contraindications: [.shoulder, .lowerBack],
                 easier: "lighter", harder: "paused-row",
                 guide: ExerciseGuide(name: "单手划船", amount: "每边约 8 次", hint: "扶稳桌子，手肘往后拉",
                      setup: "拿一只哑铃，站到桌边",
                      spokenAmount: "每边约八次，慢慢来。", spokenHint: "手肘往后拉，别耸肩。",
                      spokenSetup: "左手扶桌，右手拿哑铃。", image: "03_dumbbell_row", bothSides: true)),
        Exercise(id: "hinge", version: 1, name: "髋铰链/轻哑铃罗马尼亚硬拉", target: "8–12 次",
                 pattern: .hinge, equipment: [.dumbbell], contraindications: [.lowerBack],
                 easier: "unloaded", harder: "short-range-loaded",
                 guide: ExerciseGuide(name: "屁股向后推", amount: "8-12 次", hint: "背挺直，膝盖微弯",
                      setup: "双手拿哑铃，两脚分开",
                      spokenAmount: "做八到十二次，慢慢来。", spokenHint: "背挺直，膝盖微微弯。",
                      spokenSetup: "双手拿哑铃，两脚分开。", image: "04_hip_hinge")),
        Exercise(id: "heelRaise", version: 1, name: "扶椅双脚提踵", target: "10–15 次",
                 pattern: .ankle, equipment: [.table], contraindications: [],
                 easier: "smaller-rise", harder: "pause-at-top",
                 guide: ExerciseGuide(name: "扶稳踮脚", amount: "10-15 次", hint: "扶住桌边，慢起慢落",
                      setup: "放下哑铃，扶住桌边",
                      spokenAmount: "做十到十五次，慢慢来。", spokenHint: "慢慢踮起来，慢慢落下。",
                      spokenSetup: "放下哑铃，扶住桌边。", image: "05_heel_raise")),
        Exercise(id: "suitcase", version: 1, name: "单侧持重站立", target: "每侧 20–30 秒",
                 pattern: .carry, equipment: [.table, .dumbbell], contraindications: [.lowerBack, .shoulder],
                 easier: "shorter-hold", harder: "light-hold",
                 guide: ExerciseGuide(name: "提重站立", amount: "每边 20 秒", hint: "站直，别往一边歪",
                      setup: "靠近桌子，右手提哑铃",
                      spokenAmount: "每边二十秒。", spokenHint: "站直，别往一边歪。",
                      spokenSetup: "靠近桌子，右手提哑铃。", image: "06_weighted_stand", bothSides: true)),
    ]

    static let current = practice(.introduction)

    static func practice(_ stage: PracticeStage) -> [Exercise] {
        let dose = Dose(.tandem, stage: stage)
        let setup = "双手扶稳固定的桌子，右脚放前面，两脚左右留点空"
        let hint = "双手扶稳，换脚也别松手"
        let balance = Exercise(id: "tandem", version: 3, name: "前后脚站", target: dose.target,
            pattern: .balance, equipment: [.table], contraindications: [], easier: "shorter-hold", harder: "review",
            guide: ExerciseGuide(name: "前后脚站", amount: dose.target, hint: hint, setup: setup,
                spokenAmount: "每边最多二十秒。", spokenHint: hint, spokenSetup: setup + "。站不稳就停下。",
                image: nil, bothSides: true, mirrorOnSwitch: false), dose: dose)
        return original.filter { $0.id != "suitcase" }.map { source in
            let movement: Dose.Movement
            var guide = source.guide
            var id = source.id
            var equipment = source.equipment
            switch id {
            case "chairStand":
                movement = .stand
                guide.setup = "坐稳，需要就扶住扶手"
                guide.spokenSetup = "坐稳在靠墙的椅子上，脚踩稳，需要时借助扶手。"
            case "wallPush":
                movement = .push
                guide.name = "推墙" // Shown and spoken. The stored exercise name below stays as it was.
            case "row":
                movement = .row
                guide.mirrorOnSwitch = false
                guide.setup = "左手扶稳，头和背成一条线"
                guide.spokenSetup = "左手扶稳桌子，右手拿哑铃。头和背成一条线。"
            case "hinge":
                movement = .hinge
                id = stage.hinge
                let wall = id == "wallHinge"
                equipment = wall ? [.wall] : []
                let setup = wall ? "空手背对墙，离墙一小步" : "空手站稳，膝盖微弯"
                let hint = wall ? "背挺直，屁股轻轻碰墙" : "背挺直，屁股慢慢向后"
                guide = ExerciseGuide(name: wall ? "屁股碰墙" : "屁股向后推", amount: "", hint: hint,
                                      setup: setup, spokenAmount: "", spokenHint: hint,
                                      spokenSetup: setup + "。" + hint + "。",
                                      image: wall ? "07_wall_hinge" : "08_free_hinge")
            case "heelRaise":
                movement = .raise
                guide.setup = "平地双手扶稳，抽筋就停下坐稳"
                guide.spokenSetup = "平地上双手扶稳桌边，小腿抽筋就停下，坐稳，勾脚尖。"
            default: preconditionFailure("Missing practice dose")
            }
            let dose = Dose(movement, stage: stage)
            guide.amount = dose.target
            guide.spokenAmount = dose.target + "，累了就歇。"
            return Exercise(id: id, version: 3, name: id == "wallPush" ? source.guide.name : guide.name, target: dose.target,
                            pattern: source.pattern, equipment: equipment,
                            contraindications: source.contraindications, easier: source.easier,
                            harder: "review", guide: guide, dose: dose)
        } + [balance]
    }

    enum Status { case regular, supplemental, backup, retired, supervised, parked, pending }
    struct Entry {
        let number: Int
        let id: String
        let name: String
        let status: Status
        let note: String
    }

    // IDs, never artwork prefixes or old display numbers, identify stored exercises.
    static let catalog: [Entry] = [
        Entry(number: 1, id: "chairStand", name: "椅子起立", status: .regular, note: "稳固椅可带扶手，必要时借力"),
        Entry(number: 2, id: "wallPush", name: "推墙", status: .regular, note: "只推墙，不改跪撑"),
        Entry(number: 3, id: "row", name: "单手划船", status: .regular, note: "单手支撑，头背对齐，换手前放稳重量"),
        Entry(number: 4, id: "hinge", name: "空手弯髋", status: .regular, note: "只借姿势，不据此负重"),
        Entry(number: 5, id: "heelRaise", name: "扶稳踮脚", status: .regular, note: "抽筋停止，坐稳，不在台阶练"),
        Entry(number: 6, id: "suitcase", name: "提重站立", status: .backup, note: "留作握力与躯干练习，退出两轮"),
        Entry(number: 7, id: "supportedSquat", name: "扶桌浅蹲", status: .pending, note: "控制深度，保留椅子目标"),
        Entry(number: 8, id: "splitSquat", name: "前后蹲", status: .pending, note: "不做深弓步"),
        Entry(number: 9, id: "wallHinge", name: "碰墙弯髋", status: .regular, note: "用墙提示方向，空手"),
        Entry(number: 10, id: "kickback", name: "扶桌后抬腿", status: .pending, note: "俯卧改站姿，避免腰代偿，不顶替弯髋"),
        Entry(number: 11, id: "counterPush", name: "推桌", status: .pending, note: "桌面稳定及负荷未核"),
        Entry(number: 12, id: "seatedPress", name: "坐推", status: .pending, note: "坐姿范围另审"),
        Entry(number: 13, id: "seatedRow", name: "坐姿划船", status: .pending, note: "标明改编，躯干控制仍需核实"),
        Entry(number: 14, id: "seatedCurl", name: "坐姿弯举", status: .pending, note: "只作手臂辅助"),
        Entry(number: 15, id: "suitcaseWalk", name: "提重慢走", status: .retired, note: "负重行走与甲冲突，仅留历史"),
        Entry(number: 16, id: "seatedHeel", name: "坐姿踮脚", status: .pending, note: "无站姿平衡计量"),
        Entry(number: 17, id: "toeRaise", name: "勾脚尖", status: .pending, note: "脚跟着地，和踮脚分开计"),
        Entry(number: 18, id: "tandem", name: "前后脚站", status: .regular, note: "双手扶固定台面，脚左右留距，换前脚时保持支撑"),
        Entry(number: 19, id: "singleLeg", name: "单脚站", status: .pending, note: "保留双手支撑，另一脚可点地，不自动进阶"),
        Entry(number: 20, id: "sideRaise", name: "侧抬腿", status: .pending, note: "练髋外展，不替弯髋"),
        Entry(number: 21, id: "seatedMarch", name: "坐姿交替抬膝", status: .pending, note: "坐直，左右合计，不照搬后仰"),
        Entry(number: 22, id: "wallPlank", name: "扶墙静撑", status: .pending, note: "不用力竭目标"),
        Entry(number: 23, id: "wallReach", name: "扶墙抬手", status: .retired, note: "活动度用途归32，疼痛时不自动替换"),
        Entry(number: 24, id: "kneeExtension", name: "坐姿伸膝", status: .pending, note: "去踝重，与25配对另审"),
        Entry(number: 25, id: "supportedKneeCurl", name: "扶桌屈膝", status: .pending, note: "小腿后勾，去踝重"),
        Entry(number: 26, id: "ballSqueeze", name: "握软球", status: .pending, note: "可选握力，和提重分开"),
        Entry(number: 27, id: "bedBridge", name: "床上臀桥", status: .pending, note: "不用头颈承重，床面与上下床另审"),
        Entry(number: 28, id: "railStep", name: "扶栏上阶", status: .pending, note: "需固定台阶和扶栏"),
        Entry(number: 29, id: "neckBackStretch", name: "坐姿伸上背", status: .supplemental, note: "双手前伸，保持呼吸"),
        Entry(number: 30, id: "chestOpen", name: "坐姿开胸", status: .supplemental, note: "加坐姿，不强拉肩"),
        Entry(number: 31, id: "standingHamstring", name: "站姿伸腿后侧", status: .pending, note: "站立俯身暂缓"),
        Entry(number: 32, id: "fingerMarch", name: "手指上移", status: .supplemental, note: "仅取肩活动部分，可坐姿，接替23"),
        Entry(number: 33, id: "seatedHamstring", name: "坐姿伸腿后侧", status: .supplemental, note: "固定椅前部坐稳，背伸长，轻折髋，不弹动"),
        Entry(number: 34, id: "weightShift", name: "左右重心转移", status: .supplemental, note: "双手先扶固定台面，两脚不离地，左右缓移，回中间，不主动失衡"),
        Entry(number: 35, id: "toeTaps", name: "脚尖点地", status: .supervised, note: "双手扶稳，一脚轻点侧方收回，再换脚，不悬空远探"),
        Entry(number: 36, id: "sideSteps", name: "扶桌侧步", status: .supervised, note: "双手沿连续台面滑动，小步往返，不交叉，不追速度"),
        Entry(number: 37, id: "calfStretch", name: "小腿拉伸", status: .supplemental, note: "后脚跟着地，前膝微屈，双手扶固定台面"),
        Entry(number: 38, id: "seatedTurn", name: "坐姿转体", status: .parked, note: "仅供讨论，小幅主动转动，禁止借力拧到极限"),
    ]
    static let byID = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })

    static func legacyID(number: Int) -> String? {
        switch number {
        case 25: "fingerMarch"
        case 26: "supportedKneeCurl"
        case 27: "unloadedWalk" // Preparation only. No catalog number.
        case 28: "neckBackStretch"
        case 1...24: catalog.first { $0.number == number }?.id
        default: nil
        }
    }
}

extension ExerciseLibrary {
    static func allowed(_ id: String, planVersion: Int) -> Bool {
        guard let entry = byID[id] else { return planVersion == 1 }
        return entry.status == .regular || (entry.status == .backup && planVersion < 4)
    }
}
