import Foundation

extension Board {
    mutating func games() {
        let title = gameText("Games", "เกม")
        guard let r = land.round else {
            page(
                "games", title,
                gameText(
                    "Play at your own pace. A round survives closing the app. Wins fill Happiness and build skills.",
                    "เล่นได้ตามสบาย ปิดเกมแล้วกลับมาเล่นต่อได้ ชนะเพิ่มความสุขและทักษะ"))
            let level = min(6, 3 + land.total["trainWins", default: 0] / 3)
            offer(
                "fish", gameText("Cast a line", "ตกปลา"),
                gameText("Manage line tension · fish + 4 coins", "คุมแรงดึง · ปลาและ 4 เหรียญ"), lock: hatch
            ) { s, _ in
                let pattern = [[1, 2, 1, 1, 2, 1], [2, 1, 2, 1, 1, 1], [1, 1, 2, 2, 1, 1], [2, 2, 1, 1, 2, 1]]
                    .randomElement()!
                s.round = Round(kind: "fish", pattern: pattern)
                return gameText("A fish took the bait!", "ปลากินเบ็ดแล้ว")
            }
            offer(
                "dig", gameText("Hunt for treasure", "หาสมบัติ"),
                gameText("Four digs on a hidden map · crystals + 6 coins", "ขุดได้ 4 ครั้ง · ผลึกและ 6 เหรียญ"), lock: hatch
            ) { s, _ in
                s.round = Round(kind: "dig", pattern: [Int.random(in: 1...9)])
                return gameText("Try the center or a corner.", "ลองตรงกลางหรือมุม")
            }
            offer(
                "train", gameText("Echo training", "ฝึกจำเสียง"),
                gameText("Remember \(level) notes · courage + 5 coins", "จำ \(level) ตัว · ความกล้าและ 5 เหรียญ"),
                lock: hatch
            ) { s, _ in
                s.round = Round(kind: "train", pattern: (0..<level).map { _ in Int.random(in: 1...3) })
                return gameText("Memorize the notes before hiding them.", "จำลำดับก่อนซ่อน")
            }
            offer(
                "jam", gameText("Cook moon jam", "ทำแยมจันทร์"),
                gameText("Three turns · match the heat", "คุมความร้อน 3 ตา"), cost: ["fruit": 1, "moonfruit": 1],
                lock: hatch
            ) { s, _ in
                s.round = Round(kind: "jam", pattern: [[4, 6, 7, 8, 9, 11].randomElement()!], tension: 4)
                return gameText("The pot is bubbling.", "หม้อเริ่มเดือด")
            }
            return
        }
        let skill = perk
        switch r.kind {
        case "jam": pot(r)
        case "fish":
            let limit = land.owned.contains("net") ? 5 : 4
            let pulls = r.moves.filter { $0 > 0 }.count
            let force = r.pattern[r.moves.count]
            page(
                "games", gameText("Fishing", "ตกปลา"),
                gameText(
                    "Pull 3 times in 6 turns. Over \(limit) snaps the line. Rest removes 2 tension.\nTurn \(r.moves.count+1)/6   •   Tension \(r.tension)/\(limit)   •   Pulls \(pulls)/3",
                    "ดึง 3 ครั้งใน 6 ตา เกิน \(limit) สายขาด พักลดแรง 2\nตา \(r.moves.count+1)/6  ·  แรง \(r.tension)/\(limit)  ·  ดึง \(pulls)/3"
                ))
            for pull in [true, false] {
                offer(
                    pull ? "reel" : "slack",
                    pull ? gameText("Pull +\(force)", "ดึง +\(force)") : gameText("Rest −2", "พัก −2")
                ) { s, p in
                    var next = r
                    next.tension = max(0, r.tension + (pull ? force : -2))
                    next.moves.append(pull ? force : 0)
                    if next.tension > limit {
                        s.round = nil
                        return gameText("Snap! Let out line sooner next time.", "สายขาด ลองพักเร็วขึ้น")
                    }
                    if pull && pulls == 2 {
                        let n = skill == .tide ? 2 : 1
                        let coins = next.moves.count == 3 ? 7 : 4
                        s.win("fish", coins)
                        p.play()
                        p.practice(.tide)
                        s.grant("fish", n)
                        return gameText("Landed \(n) fish! +\(coins) coins.", "ได้ปลา \(n) ตัว +\(coins) เหรียญ")
                    }
                    if next.moves.count == 6 {
                        s.round = nil
                        return gameText("It swam away. Cast again!", "ปลาหนีไปแล้ว ลองใหม่")
                    }
                    s.round = next
                    return gameText("Line tension \(next.tension)/\(limit)", "แรงดึง \(next.tension)/\(limit)")
                }
            }
        case "train":
            let notes = r.pattern.map(String.init).joined(separator: "   •   ")
            page(
                "games", gameText("Echo training", "ฝึกจำเสียง"),
                r.revealed
                    ? gameText(
                        "Repeat the sequence. \(r.moves.count) of \(r.pattern.count) correct.",
                        "กดตามลำดับ ถูกแล้ว \(r.moves.count)/\(r.pattern.count)")
                    : gameText("Remember this sequence, then hide it.\n\(notes)", "จำลำดับแล้วกดซ่อน\n\(notes)"))
            if !r.revealed {
                offer("hide", gameText("Hide notes", "ซ่อนลำดับ")) { s, _ in
                    s.round?.revealed = true
                    return gameText("Your turn.", "ตาคุณแล้ว")
                }
            } else {
                for n in 1...3 {
                    offer("note\(n)", "\(n)") { s, p in
                        guard r.pattern[r.moves.count] == n else {
                            s.round = nil
                            return gameText("Almost! It was \(notes)", "เกือบแล้ว ลำดับคือ \(notes)")
                        }
                        if r.moves.count + 1 == r.pattern.count {
                            let coins = skill == .echo ? 10 : 5
                            s.win("train", coins)
                            p.play()
                            p.practice(.echo)
                            p.life.courage = min(10, p.life.courage + 1)
                            return gameText(
                                "Perfect! +1 courage · +\(coins) coins", "ถูกทุกตัว +1 ความกล้า · +\(coins) เหรียญ")
                        }
                        s.round?.moves.append(n)
                        return gameText("Correct. What comes next?", "ถูกแล้ว ต่อไปคืออะไร")
                    }
                }
            }
        default:
            let target = r.pattern[0]
            func distance(_ cell: Int) -> Int {
                abs((cell - 1) / 3 - (target - 1) / 3) + abs((cell - 1) % 3 - (target - 1) % 3)
            }
            let hints = r.moves.map { "\($0) → \(distance($0))" }.joined(separator: "    ")
            page(
                "games", gameText("Treasure map", "แผนที่สมบัติ"),
                gameText(
                    "Find a crystal in \(4-r.moves.count) digs. Cells run 1–3, 4–6, 7–9. Clues count steps across and down.\n\(hints)",
                    "ขุดได้อีก \(4-r.moves.count) ครั้ง เรียงช่อง 1–3, 4–6, 7–9 คำใบ้คือระยะตามแนวตั้งบวกแนวนอน\n\(hints)"))
            for cell in 1...9 {
                let used = r.moves.contains(cell)
                offer("dig\(cell)", used ? "\(cell) → \(distance(cell))" : "\(cell)", lock: used ? "–" : nil) { s, p in
                    if cell == target {
                        let n = skill == .prism ? 2 : 1
                        s.win("dig", 6)
                        p.play()
                        p.practice(.prism)
                        s.grant("gem", n)
                        s.grant("wood")
                        return gameText("Dug up \(n) crystal, wood and 6 coins!", "พบผลึก \(n) ชิ้น ไม้ และ 6 เหรียญ")
                    }
                    if r.moves.count == 3 {
                        s.round = nil
                        return gameText("The crystal was in \(target).", "ผลึกอยู่ช่อง \(target)")
                    }
                    s.round?.moves.append(cell)
                    return gameText("Look at the distance clue.", "ดูระยะทางตามคำใบ้")
                }
            }
        }
        offer("quit-round", gameText("Leave round", "ออกจากรอบ")) { s, _ in
            if r.kind == "jam" {
                s.grant("fruit")
                s.grant("moonfruit")
            }
            s.round = nil
            return gameText("Round ended.", "จบรอบแล้ว")
        }
    }
}

extension Estate {
    mutating func win(_ game: String, _ amount: Int) {
        round = nil
        coins += amount
        total[game + "Wins", default: 0] += 1
        total["wins", default: 0] += 1
    }
}
