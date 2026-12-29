enum ExerciseLibrary {
    // Frozen for progress written before session snapshots.
    static let original: [Exercise] = [
        Exercise(id: "chairStand", version: 1, name: "\u{6905}\u{5b50}\u{8d77}\u{7acb}", target: "8\u{2013}12 \u{6b21}",
                 pattern: .squat, equipment: [.chair], contraindications: [.knee],
                 easier: "higher-chair", harder: "slow-descent",
                 guide: ExerciseGuide(name: "\u{6905}\u{5b50}\u{8d77}\u{7acb}", amount: "8-12 \u{6b21}", hint: "\u{811a}\u{8e29}\u{7a33}\u{ff0c}\u{6162}\u{6162}\u{5750}\u{4e0b}",
                      setup: "\u{5750}\u{5230}\u{6905}\u{5b50}\u{524d}\u{534a}\u{8fb9}\u{ff0c}\u{811a}\u{8e29}\u{7a33}",
                      spokenAmount: "\u{505a}\u{516b}\u{5230}\u{5341}\u{4e8c}\u{6b21}\u{ff0c}\u{6162}\u{6162}\u{6765}\u{3002}", spokenHint: "\u{7ad9}\u{8d77}\u{6765}\u{547c}\u{6c14}\u{ff0c}\u{6162}\u{6162}\u{5750}\u{4e0b}\u{3002}",
                      spokenSetup: "\u{5750}\u{5230}\u{6905}\u{5b50}\u{524d}\u{534a}\u{8fb9}\u{ff0c}\u{811a}\u{8e29}\u{7a33}\u{3002}", image: "01_chair_stand")),
        Exercise(id: "wallPush", version: 1, name: "\u{5899}\u{9762}/\u{684c}\u{9762}\u{659c}\u{677f}\u{4fef}\u{5367}\u{6491}", target: "8\u{2013}12 \u{6b21}",
                 pattern: .push, equipment: [.wall], contraindications: [.shoulder],
                 easier: "closer-to-wall", harder: "fixed-counter",
                 guide: ExerciseGuide(name: "\u{63a8}\u{5899}\u{4fef}\u{5367}\u{6491}", amount: "8-12 \u{6b21}", hint: "\u{8eab}\u{4f53}\u{633a}\u{76f4}\u{ff0c}\u{6162}\u{6162}\u{63a8}",
                      setup: "\u{9762}\u{5bf9}\u{5899}\u{ff0c}\u{53cc}\u{624b}\u{6276}\u{5899}",
                      spokenAmount: "\u{505a}\u{516b}\u{5230}\u{5341}\u{4e8c}\u{6b21}\u{ff0c}\u{6162}\u{6162}\u{6765}\u{3002}", spokenHint: "\u{8eab}\u{4f53}\u{633a}\u{76f4}\u{ff0c}\u{6162}\u{6162}\u{9760}\u{8fd1}\u{ff0c}\u{518d}\u{63a8}\u{5f00}\u{3002}",
                      spokenSetup: "\u{9762}\u{5bf9}\u{5899}\u{ff0c}\u{53cc}\u{624b}\u{6276}\u{5899}\u{3002}", image: "02_wall_pushup")),
        Exercise(id: "row", version: 1, name: "\u{6276}\u{684c}\u{5355}\u{81c2}\u{54d1}\u{94c3}\u{5212}\u{8239}", target: "\u{6bcf}\u{4fa7} 8\u{2013}12 \u{6b21}",
                 pattern: .pull, equipment: [.table, .dumbbell], contraindications: [.shoulder, .lowerBack],
                 easier: "lighter", harder: "paused-row",
                 guide: ExerciseGuide(name: "\u{5355}\u{624b}\u{5212}\u{8239}", amount: "\u{6bcf}\u{8fb9}\u{7ea6} 8 \u{6b21}", hint: "\u{6276}\u{7a33}\u{684c}\u{5b50}\u{ff0c}\u{624b}\u{8098}\u{5f80}\u{540e}\u{62c9}",
                      setup: "\u{62ff}\u{4e00}\u{53ea}\u{54d1}\u{94c3}\u{ff0c}\u{7ad9}\u{5230}\u{684c}\u{8fb9}",
                      spokenAmount: "\u{6bcf}\u{8fb9}\u{7ea6}\u{516b}\u{6b21}\u{ff0c}\u{6162}\u{6162}\u{6765}\u{3002}", spokenHint: "\u{624b}\u{8098}\u{5f80}\u{540e}\u{62c9}\u{ff0c}\u{522b}\u{8038}\u{80a9}\u{3002}",
                      spokenSetup: "\u{5de6}\u{624b}\u{6276}\u{684c}\u{ff0c}\u{53f3}\u{624b}\u{62ff}\u{54d1}\u{94c3}\u{3002}", image: "03_dumbbell_row", bothSides: true)),
        Exercise(id: "hinge", version: 1, name: "\u{9acb}\u{94f0}\u{94fe}/\u{8f7b}\u{54d1}\u{94c3}\u{7f57}\u{9a6c}\u{5c3c}\u{4e9a}\u{786c}\u{62c9}", target: "8\u{2013}12 \u{6b21}",
                 pattern: .hinge, equipment: [.dumbbell], contraindications: [.lowerBack],
                 easier: "unloaded", harder: "short-range-loaded",
                 guide: ExerciseGuide(name: "\u{5c41}\u{80a1}\u{5411}\u{540e}\u{63a8}", amount: "8-12 \u{6b21}", hint: "\u{80cc}\u{633a}\u{76f4}\u{ff0c}\u{819d}\u{76d6}\u{5fae}\u{5f2f}",
                      setup: "\u{53cc}\u{624b}\u{62ff}\u{54d1}\u{94c3}\u{ff0c}\u{4e24}\u{811a}\u{5206}\u{5f00}",
                      spokenAmount: "\u{505a}\u{516b}\u{5230}\u{5341}\u{4e8c}\u{6b21}\u{ff0c}\u{6162}\u{6162}\u{6765}\u{3002}", spokenHint: "\u{80cc}\u{633a}\u{76f4}\u{ff0c}\u{819d}\u{76d6}\u{5fae}\u{5fae}\u{5f2f}\u{3002}",
                      spokenSetup: "\u{53cc}\u{624b}\u{62ff}\u{54d1}\u{94c3}\u{ff0c}\u{4e24}\u{811a}\u{5206}\u{5f00}\u{3002}", image: "04_hip_hinge")),
        Exercise(id: "heelRaise", version: 1, name: "\u{6276}\u{6905}\u{53cc}\u{811a}\u{63d0}\u{8e35}", target: "10\u{2013}15 \u{6b21}",
                 pattern: .ankle, equipment: [.table], contraindications: [],
                 easier: "smaller-rise", harder: "pause-at-top",
                 guide: ExerciseGuide(name: "\u{6276}\u{7a33}\u{8e2e}\u{811a}", amount: "10-15 \u{6b21}", hint: "\u{6276}\u{4f4f}\u{684c}\u{8fb9}\u{ff0c}\u{6162}\u{8d77}\u{6162}\u{843d}",
                      setup: "\u{653e}\u{4e0b}\u{54d1}\u{94c3}\u{ff0c}\u{6276}\u{4f4f}\u{684c}\u{8fb9}",
                      spokenAmount: "\u{505a}\u{5341}\u{5230}\u{5341}\u{4e94}\u{6b21}\u{ff0c}\u{6162}\u{6162}\u{6765}\u{3002}", spokenHint: "\u{6162}\u{6162}\u{8e2e}\u{8d77}\u{6765}\u{ff0c}\u{6162}\u{6162}\u{843d}\u{4e0b}\u{3002}",
                      spokenSetup: "\u{653e}\u{4e0b}\u{54d1}\u{94c3}\u{ff0c}\u{6276}\u{4f4f}\u{684c}\u{8fb9}\u{3002}", image: "05_heel_raise")),
        Exercise(id: "suitcase", version: 1, name: "\u{5355}\u{4fa7}\u{6301}\u{91cd}\u{7ad9}\u{7acb}", target: "\u{6bcf}\u{4fa7} 20\u{2013}30 \u{79d2}",
                 pattern: .carry, equipment: [.table, .dumbbell], contraindications: [.lowerBack, .shoulder],
                 easier: "shorter-hold", harder: "light-hold",
                 guide: ExerciseGuide(name: "\u{63d0}\u{91cd}\u{7ad9}\u{7acb}", amount: "\u{6bcf}\u{8fb9} 20 \u{79d2}", hint: "\u{7ad9}\u{76f4}\u{ff0c}\u{522b}\u{5f80}\u{4e00}\u{8fb9}\u{6b6a}",
                      setup: "\u{9760}\u{8fd1}\u{684c}\u{5b50}\u{ff0c}\u{53f3}\u{624b}\u{63d0}\u{54d1}\u{94c3}",
                      spokenAmount: "\u{6bcf}\u{8fb9}\u{4e8c}\u{5341}\u{79d2}\u{3002}", spokenHint: "\u{7ad9}\u{76f4}\u{ff0c}\u{522b}\u{5f80}\u{4e00}\u{8fb9}\u{6b6a}\u{3002}",
                      spokenSetup: "\u{9760}\u{8fd1}\u{684c}\u{5b50}\u{ff0c}\u{53f3}\u{624b}\u{63d0}\u{54d1}\u{94c3}\u{3002}", image: "06_weighted_stand", bothSides: true)),
    ]

    static let current = practice(.introduction)

    static func practice(_ stage: PracticeStage) -> [Exercise] {
        original.map { source in
            let movement: Dose.Movement
            var guide = source.guide
            var id = source.id
            var equipment = source.equipment
            switch id {
            case "chairStand": movement = .stand
            case "wallPush": movement = .push
            case "row":
                movement = .row
                guide.mirrorOnSwitch = false
                guide.spokenSetup = "左手扶稳桌子，右手拿哑铃。先练右边。"
            case "hinge":
                movement = .hinge
                id = stage.hinge
                let wall = id == "wallHinge"
                equipment = wall ? [.wall] : []
                let setup = wall ? "空手背对墙，离墙一小步" : "空手站稳，膝盖微弯"
                let hint = wall ? "背挺直，臀部轻碰墙" : "背挺直，臀部稍向后"
                guide = ExerciseGuide(name: wall ? "碰墙弯髋" : "空手弯髋", amount: "", hint: hint,
                                      setup: setup, spokenAmount: "", spokenHint: hint,
                                      spokenSetup: setup + "。" + hint + "。", image: nil)
            case "heelRaise":
                movement = .raise
                guide.spokenSetup = "双手扶稳桌边，脚掌贴地。"
            case "suitcase":
                movement = .stationary
                guide.spokenSetup = "靠近桌子，右手提哑铃，原地站好，不走动。"
            default: preconditionFailure("Missing practice dose")
            }
            let dose = Dose(movement, stage: stage)
            guide.amount = dose.target
            guide.spokenAmount = dose.target + "，累了就歇。"
            return Exercise(id: id, version: 3, name: guide.name, target: dose.target,
                            pattern: source.pattern, equipment: equipment,
                            contraindications: source.contraindications, easier: source.easier,
                            harder: "review", guide: guide, dose: dose)
        }
    }

    // Drafts cannot be scheduled. Promote only after cue and safety review.
    struct Draft {
        let number: Int
        let id: String
        let pattern: Pattern
        let name: String
    }

    static let pending = [
        Draft(number: 7, id: "supportedSquat", pattern: .squat, name: "\u{6276}\u{684c}\u{6d45}\u{8e72}"),
        Draft(number: 8, id: "splitSquat", pattern: .squat, name: "\u{6276}\u{684c}\u{524d}\u{540e}\u{8e72}"),
        Draft(number: 10, id: "kickback", pattern: .hinge, name: "\u{6276}\u{684c}\u{540e}\u{62ac}\u{817f}"),
        Draft(number: 11, id: "counterPush", pattern: .push, name: "\u{63a8}\u{684c}\u{4fef}\u{5367}\u{6491}"),
        Draft(number: 12, id: "seatedPress", pattern: .push, name: "\u{5750}\u{7740}\u{63a8}\u{4e3e}"),
        Draft(number: 13, id: "seatedRow", pattern: .pull, name: "\u{5750}\u{7740}\u{5212}\u{8239}"),
        Draft(number: 14, id: "seatedCurl", pattern: .pull, name: "\u{5750}\u{7740}\u{5f2f}\u{4e3e}"),
        Draft(number: 16, id: "seatedHeel", pattern: .ankle, name: "\u{5750}\u{7740}\u{8e2e}\u{811a}"),
        Draft(number: 17, id: "toeRaise", pattern: .ankle, name: "\u{6276}\u{684c}\u{52fe}\u{811a}\u{5c16}"),
        Draft(number: 18, id: "tandem", pattern: .balance, name: "\u{524d}\u{540e}\u{811a}\u{7ad9}"),
        Draft(number: 19, id: "singleLeg", pattern: .balance, name: "\u{6276}\u{684c}\u{5355}\u{811a}\u{7ad9}"),
        Draft(number: 20, id: "sideRaise", pattern: .balance, name: "\u{6276}\u{684c}\u{4fa7}\u{62ac}\u{817f}"),
        Draft(number: 21, id: "seatedMarch", pattern: .core, name: "\u{5750}\u{7740}\u{62ac}\u{819d}"),
        Draft(number: 22, id: "wallPlank", pattern: .core, name: "\u{6276}\u{5899}\u{6491}\u{4f4f}"),
        Draft(number: 23, id: "wallReach", pattern: .mobility, name: "\u{6276}\u{5899}\u{62ac}\u{624b}"),
        Draft(number: 24, id: "kneeExtension", pattern: .mobility, name: "\u{5750}\u{7740}\u{4f38}\u{817f}"),
    ]
}
