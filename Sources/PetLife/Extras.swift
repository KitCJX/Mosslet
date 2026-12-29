import Foundation

extension Board {
    // The pot has three turns. Only temperatures reachable with the displayed utensils are chosen.
    mutating func pot(_ round: Round) {
        let heat = round.tension
        let goal = round.pattern[0]
        let left = 3 - round.moves.count
        page(
            "games", gameText("Moon jam", "แยมจันทร์"),
            gameText(
                "Finish at exactly \(goal) heat. Use all \(left) remaining turns. A miss still makes a pie.\nHeat \(heat) → \(goal)",
                "ปรุงให้อุณหภูมิถึง \(goal) พอดี ใช้ให้ครบอีก \(left) ตา พลาดยังได้พาย\nความร้อน \(heat) → \(goal)"))
        for (id, title, delta) in [
            ("stir", gameText("Stir", "คน"), 1), ("stoke", gameText("Stoke", "เติมไฟ"), 3),
            ("cool", gameText("Cool", "พักไฟ"), -2),
        ] {
            offer(id, title + " " + (delta > 0 ? "+" : "") + String(delta)) { s, p in
                let result = heat + delta
                if left == 1 {
                    s.round = nil
                    if result == goal {
                        s.win("jam", 12)
                        p.practice(.ember, points: 2)
                        p.play()
                        s.grant("jam")
                        return gameText("Perfect moon jam! +12 coins.", "แยมจันทร์สมบูรณ์แบบ +12 เหรียญ")
                    }
                    s.grant("pie")
                    return gameText("The jam didn’t set. Baked a pie instead.", "แยมไม่เซ็ตตัว จึงทำเป็นพาย")
                }
                s.round?.moves.append(delta)
                s.round?.tension = result
                return gameText("Heat changed to \(result).", "ความร้อนตอนนี้ \(result)")
            }
        }
    }

    mutating func detour(_ job: TimedJob) {
        guard job.ready <= now && job.detour == nil else { return }
        let date = now
        let choices: [String: (String, String, String)] = [
            "grove": ("acorn", "fruit", gameText("Follow a squirrel into a hollow tree", "ตามกระรอกเข้าต้นไม้กลวง")),
            "reef": ("pearl", "fish", gameText("Dive for a singing pearl", "ดำน้ำหาไข่มุกร้องเพลง")),
            "peak": ("kite", "wood", gameText("Repair a stranded kite", "ซ่อมว่าวที่ค้างบนยอดเขา")),
            "moon": ("meteor", "gem", gameText("Trace a meteor trail", "ตามรอยดาวตก")),
        ]
        guard let (relic, supply, story) = choices[job.kind] else { return }
        offer(
            "detour", story, gameText("Stay 5 more min · \(item(relic))", "อยู่ต่อ 5 นาที · \(item(relic))"),
            cost: [supply: 1]
        ) { s, _ in
            s.trip?.detour = relic
            s.trip?.ready = date.addingTimeInterval(300)
            return gameText("Following a new trail…", "กำลังตามเส้นทางใหม่")
        }
    }
}

extension Estate {
    mutating func archive(_ relic: String) -> String {
        if seen.contains(relic) {
            grant("gem")
            return gameText(" Duplicate traded for a crystal.", " แลกของซ้ำเป็นผลึก")
        }
        grant(relic)
        if ["acorn", "pearl", "kite", "meteor"].allSatisfy(seen.contains) {
            grant("egg")
            grant("moonseed", 3)
            return gameText(" All four relics! An egg and 3 moonseeds.", " ครบสี่ชิ้น รับไข่และเมล็ดจันทร์ 3 เมล็ด")
        }
        return " + " + item(relic)
    }
}

extension Round {
    var valid: Bool {
        switch kind {
        case "fish":
            return moves.count < 6 && pattern.count == 6 && pattern.allSatisfy { (1...2).contains($0) }
                && (0...5).contains(tension)
        case "train":
            return moves.count < pattern.count && (3...6).contains(pattern.count)
                && pattern.allSatisfy { (1...3).contains($0) }
        case "dig":
            return moves.count < 4 && pattern.count == 1 && (pattern + moves).allSatisfy { (1...9).contains($0) }
        case "jam":
            return moves.count < 3 && pattern.count == 1 && (0...10).contains(tension)
        default: return false
        }
    }
}
