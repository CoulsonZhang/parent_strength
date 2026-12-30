import Foundation

enum LibraryCatalog {
    struct Beat {
        let stem: String
        let start, end: Int
        let duration: Double
        init(_ stem: String, _ start: Int, _ end: Int, _ duration: Double) {
            self.stem = stem
            self.start = start
            self.end = end
            self.duration = duration
        }
        func image(_ frame: Int) -> String { "window_min_\(stem)_\(frame)" }
    }

    struct Guide {
        let title, area, place, words: String
        let steps, care: [String]
        let skip, easy, hard: String
        let track: [Beat]

        func image(at seconds: Double) -> String {
            var offset = seconds.truncatingRemainder(dividingBy: track.reduce(0) { $0 + $1.duration })
            for beat in track {
                if offset < beat.duration {
                    let t = offset / beat.duration
                    let amount = t * t * (3 - 2 * t)
                    return beat.image(beat.start + Int((Double(beat.end - beat.start) * amount).rounded()))
                }
                offset -= beat.duration
            }
            return track[0].image(track[0].start)
        }
    }

    struct Item: Identifiable {
        let entry: ExerciseLibrary.Entry
        var id: String { entry.id }
        var supervised: Bool { entry.status == .supervised }
        var guide: Guide? {
            switch entry.status {
            case .regular, .supplemental, .supervised: guides[id]
            default: nil
            }
        }
        func matches(_ query: String, area: String) -> Bool {
            guard area == "全部" || guide?.area == area else { return false }
            let term = query.filter { !$0.isWhitespace }
            return term.isEmpty || [entry.name, guide?.title, guide?.area, guide?.words, guide?.place]
                .compactMap { $0 }.contains { $0.contains(term) }
        }
    }

    static let items = ExerciseLibrary.catalog.map(Item.init)
    static let areas = ["全部", "腿", "站稳", "肩背", "胯", "胸和胳膊", "小腿和脚"]
    // Short, silent illustrations only. These beats never drive a workout.
    static let guides: [String: Guide] = [
        "chairStand": Guide(
            title: "椅子起立",
            area: "腿",
            place: "椅子",
            words: "沙发 起身 站起来 坐下 上厕所 上楼 慢慢坐站 慢起慢坐",
            steps: ["用靠墙、不会滑的稳固椅子，坐稳，双脚踩实","身子稍往前倾，再站起来","慢慢坐下，坐稳再来"],
            care: ["坐下时放慢，膝盖别往里夹","需要时借助稳固扶手"],
            skip: "起来坐下时膝盖疼，先不做。",
            easy: "借助稳固扶手",
            hard: "可请专业人员评估能否每轮多做 1 次，每轮最多 8 次。先按原计划练。",
            track: [.init("stand", 0, 8, 2), .init("stand", 8, 0, 4), .init("stand", 0, 0, 1)]),
        "wallPush": Guide(
            title: "推墙",
            area: "胸和胳膊",
            place: "墙边",
            words: "推门 撑起来 推墙俯卧撑",
            steps: ["面对墙，双手扶好","身体挺直，慢慢靠近墙","再慢慢推开"],
            care: ["腰别塌下去","别耸肩"],
            skip: "肩膀或手腕疼，先不做。",
            easy: "站得离墙近一点",
            hard: "可请专业人员评估能否离墙稍远一点。先按原计划练。",
            track: [.init("push", 0, 8, 4), .init("push", 8, 8, 1), .init("push", 8, 0, 2)]),
        "row": Guide(
            title: "单手划船",
            area: "肩背",
            place: "桌边、哑铃",
            words: "拉门 提菜 买菜 拎菜 哑铃 后背",
            steps: ["一只手扶稳桌子，一只手拿哑铃","手肘往后拉，别耸肩","慢慢放下来"],
            care: ["头别低，和背成一条线","换手前，先把哑铃放稳"],
            skip: "肩膀疼或弯腰时腰疼，先不做。",
            easy: "换轻一点的，或者空手",
            hard: "可请专业人员评估第二轮能否加半公斤。先按原计划练，别自行加重。",
            track: [.init("row", 0, 8, 2), .init("row", 8, 0, 4)]),
        "hinge": Guide(
            title: "屁股向后推",
            area: "胯",
            place: "空地方",
            words: "捡东西 弯腰 拾东西",
            steps: ["空手站稳，膝盖弯一点","背挺直，屁股慢慢往后","手到膝盖上面，就站直回来"],
            care: ["背要一直是平的","不拿哑铃"],
            skip: "还没人从侧面确认背能保持平直，先别离墙练。腰疼、腿麻或有骨质疏松，先不做。",
            easy: "换回“屁股碰墙”",
            hard: "保持原样，先不加难。",
            track: [.init("freeHingeEmpty", 0, 8, 4), .init("freeHingeEmpty", 8, 0, 2)]),
        "heelRaise": Guide(
            title: "扶稳踮脚",
            area: "小腿和脚",
            place: "桌边",
            words: "走路 踮脚尖 提踵 够高 上楼",
            steps: ["在平地上双手扶稳桌边，不站台阶","慢慢踮起来，停两秒","慢慢落下"],
            care: ["身子别往前倒","抽筋就坐下，勾勾脚尖"],
            skip: "脚后跟疼先不做。一侧小腿突然肿痛或发热，立即就医。若还胸痛或喘不上气，马上打 120。",
            easy: "踮低一点",
            hard: "可请专业人员评估能否每轮多做 1 次，每轮最多 8 次。先按原计划练。",
            track: [.init("heel", 0, 8, 2), .init("heel", 8, 8, 2), .init("heel", 8, 0, 4)]),
        "wallHinge": Guide(
            title: "屁股碰墙",
            area: "胯",
            place: "墙边",
            words: "捡东西 弯腰 拾东西",
            steps: ["空手背对墙，往前站一小步","背挺直，屁股慢慢往后，轻轻碰墙","再站直"],
            care: ["弯的是胯，不是腰","别往下蹲"],
            skip: "腰疼、腿麻，先不做。",
            easy: "站得离墙近一点",
            hard: "离墙练之前，要先有人从侧面确认背能保持平直。有骨质疏松或腰痛就不换。",
            track: [.init("hinge", 0, 8, 4), .init("hinge", 8, 0, 2)]),
        "tandem": Guide(
            title: "前后脚站",
            area: "站稳",
            place: "桌边",
            words: "转身 排队 走路 平衡",
            steps: ["双手扶稳桌子，一只脚放到前面","两脚左右留点空，不用踩成一条线","眼睛看前面，慢慢呼吸"],
            care: ["换脚的时候，手也别离开桌子","站不稳就停"],
            skip: "头晕的那天不做。",
            easy: "两脚左右再分开一点",
            hard: "保持原样，先不加难。",
            track: [.init("tandem_right", 8, 8, 6), .init("tandem_right", 8, 0, 2), .init("tandem_left", 0, 8, 2), .init("tandem_left", 8, 8, 6), .init("tandem_left", 8, 0, 2), .init("tandem_right", 0, 8, 2)]),
        "neckBackStretch": Guide(
            title: "双手往前推",
            area: "肩背",
            place: "椅子",
            words: "久坐 放松 后背",
            steps: ["坐稳，双手往前推","停住，慢慢呼吸"],
            care: ["肩膀别耸起来"],
            skip: "手指或手腕疼，先不做。",
            easy: "手少往前伸一点",
            hard: "保持原样，先不加难。",
            track: [.init("neckBackStretch", 0, 8, 5), .init("neckBackStretch", 8, 8, 5), .init("neckBackStretch", 8, 0, 3)]),
        "chestOpen": Guide(
            title: "打开胸口",
            area: "胸和胳膊",
            place: "椅子",
            words: "久坐 放松 扩胸",
            steps: ["坐稳，双手往后扶住椅背","胸往前挺一点，慢慢呼吸"],
            care: ["别用劲拉肩膀"],
            skip: "肩膀疼，先不做。",
            easy: "胸口少往前挺一点",
            hard: "保持原样，先不加难。",
            track: [.init("chestOpen", 0, 8, 5), .init("chestOpen", 8, 8, 5), .init("chestOpen", 8, 0, 3)]),
        "fingerMarch": Guide(
            title: "手指爬墙",
            area: "肩背",
            place: "墙边",
            words: "够高 拿东西 抬手 热身",
            steps: ["面对墙站稳","手指像走路一样往上爬","到顶动动手指，再爬下来"],
            care: ["爬到不疼的高度就好","眼睛看前面，别仰头"],
            skip: "抬手刺痛，先不做。",
            easy: "手指爬低一点",
            hard: "保持原样，先不加难。",
            track: [.init("fingerMarch", 0, 8, 8), .init("fingerMarch", 8, 8, 3), .init("fingerMarch", 8, 0, 8)]),
        "seatedHamstring": Guide(
            title: "拉大腿后面",
            area: "腿",
            place: "椅子",
            words: "久坐 放松 拉筋 拉拉大腿后面",
            steps: ["坐稳，一条腿伸直","背挺直，身子往前一点点","停住，慢慢呼吸"],
            care: ["别用劲往下压"],
            skip: "腿后面发麻，先不做。",
            easy: "身子少往前倾一点",
            hard: "保持原样，先不加难。",
            track: [.init("seatedHamstring_right", 0, 8, 5), .init("seatedHamstring_right", 8, 8, 5), .init("seatedHamstring_right", 8, 0, 3)]),
        "weightShift": Guide(
            title: "身子左右移",
            area: "站稳",
            place: "桌边",
            words: "转身 走路 热身 平衡 左右挪重心",
            steps: ["双手扶稳桌子","身子慢慢往一边挪，停一下","回到中间，再换一边"],
            care: ["两只脚都不离地"],
            skip: "头晕的那天不做。",
            easy: "身子少挪一点",
            hard: "保持原样，先不加难。",
            track: [.init("weightShift_right", 0, 8, 2), .init("weightShift_right", 8, 8, 2), .init("weightShift_right", 8, 0, 2), .init("weightShift_left", 0, 8, 2), .init("weightShift_left", 8, 8, 2), .init("weightShift_left", 8, 0, 2)]),
        "toeTaps": Guide(
            title: "脚尖点地",
            area: "站稳",
            place: "桌边",
            words: "迈步 平衡 让路",
            steps: ["双手扶稳桌子，一只脚站稳","另一只脚尖点一下旁边","收回来，站稳再换脚"],
            care: ["脚别伸太远","旁边要有人，伸手就能扶到"],
            skip: "没人就近陪着，先不做。头晕的那天不做。站着的腿疼，也先不做。",
            easy: "换回“前后脚站”",
            hard: "保持原样，先不加难。",
            track: [.init("toeTaps_right", 0, 8, 2), .init("toeTaps_right", 8, 8, 1), .init("toeTaps_right", 8, 0, 2), .init("toeTaps_left", 0, 8, 2), .init("toeTaps_left", 8, 8, 1), .init("toeTaps_left", 8, 0, 2)]),
        "sideSteps": Guide(
            title: "扶桌侧步",
            area: "站稳",
            place: "长桌边",
            words: "让路 绕桌子 横着走 平衡",
            steps: ["双手扶桌，脚步小一点","往旁边走两小步，停一下","再走回来"],
            care: ["双手沿固定长桌边滑动，脚别交叉","旁边要有人，伸手就能扶到"],
            skip: "没人就近陪着，先不做。头晕的那天不做。",
            easy: "换回“前后脚站”",
            hard: "保持原样，先不加难。",
            track: [.init("sideSteps", 0, 4, 4), .init("sideSteps", 4, 8, 4), .init("sideSteps", 8, 8, 2), .init("sideSteps", 8, 4, 4), .init("sideSteps", 4, 0, 4), .init("sideSteps", 0, 0, 2)]),
        "calfStretch": Guide(
            title: "拉拉小腿",
            area: "小腿和脚",
            place: "桌边",
            words: "走路 放松 拉筋",
            steps: ["双手扶稳桌子，一只脚往后","脚跟踩实，前面膝盖弯一点","停住，慢慢呼吸"],
            care: ["有点紧就好，别拉到疼"],
            skip: "脚后跟疼，先不做。",
            easy: "后脚少退一点",
            hard: "保持原样，先不加难。",
            track: [.init("calfStretch_right", 0, 8, 5), .init("calfStretch_right", 8, 8, 5), .init("calfStretch_right", 8, 0, 3)])
    ]
}
