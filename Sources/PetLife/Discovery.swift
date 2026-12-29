import Foundation

extension Board {
    mutating func journey() {
        let t = now
        let skill = perk
        let title = gameText("Expeditions", "ออกสำรวจ")
        if let trip = land.trip {
            let remaining = wait(trip)
            page(
                "trips", title, item(trip.kind) + " · " + (remaining ?? gameText("Back with treasure", "กลับมาพร้อมสมบัติ"))
            )
            offer("return", gameText("Unpack discoveries", "เปิดกระเป๋า"), lock: remaining) { s, p in
                s.trip = nil
                let loot = ["grove": "moonseed", "reef": "shell", "peak": "gem", "moon": "egg"][trip.kind] ?? "seed"
                s.grant(loot)
                s.grant("wood", 2)
                s.coins += 6
                s.total["trips-" + trip.kind, default: 0] += 1
                if skill == .lunar { s.grant("moonseed") }
                p.practice(.comet)
                let bonus = Int.random(in: 0..<5) == 0
                if bonus { s.grant("egg") }
                if trip.kind == "reef" && !trip.boosted && p.ailment(at: t) == nil {
                    p.life.illness = "chill"
                    p.life.scanned = false
                }
                let find = trip.detour.map { s.archive($0) } ?? ""
                return gameText("Found \(item(loot)), 2 wood and 6 coins.", "พบ\(item(loot)) ไม้ 2 และ 6 เหรียญ")
                    + (bonus ? gameText(" A mystery egg too!", " และไข่ปริศนา") : "") + find
            }
            detour(trip)
            return
        }
        page(
            "trips", title,
            gameText(
                "Pick a route. You can still care for your pet. A friend or a companion protects against reef chills.",
                "เลือกเส้นทาง ยังดูแลน้องได้ระหว่างเดินทาง เพื่อนช่วยกันไข้จากแนวปะการัง"))
        let routes: [(String, Int, String, String?)] = [
            ("grove", 5, "moonseed", nil),
            ("reef", 20, "shell", land.owned.contains("boat") ? nil : gameText("Craft a boat", "สร้างเรือ")),
            (
                "peak", 30, "gem",
                pet.life.courage >= 2 ? nil : gameText("Reach 2 courage in training", "ฝึกจนมีความกล้า 2")
            ),
            ("moon", 60, "egg", land.owned.contains("lens") ? nil : gameText("Craft a telescope", "สร้างกล้องดูดาว")),
        ]
        let escort = land.visit(at: t) != nil || land.companion != nil
        for (key, minutes, reward, gate) in routes {
            let wary = pet.life.courage < 3 && pet.fear == pet.habitat && !escort
            let fast = skill == .comet || weather == "wind" || land.companion == "minnow"
            let time = (fast ? (minutes + 1) / 2 : minutes) + (wary ? 2 : 0)
            let danger =
                (key == "reef" && !escort ? gameText(" · chills", " · อาจป่วย") : "")
                + (wary ? gameText(" · nervous +2 min", " · กังวล +2 นาที") : "")
            offer(
                "go-" + key, item(key), gameText("\(time) min", "\(time) นาที") + " · " + item(reward) + danger,
                cost: key == "moon" ? ["fuel": 1] : [:],
                lock: hatch ?? (sick != nil ? gameText("Visit the clinic", "ไปคลินิก") : gate)
            ) { s, _ in
                s.trip = TimedJob(kind: key, ready: t.addingTimeInterval(Double(time * 60)), boosted: escort)
                return gameText("Off to \(item(key))!", "ไป\(item(key))แล้ว")
            }
        }
    }

    mutating func neighbors() {
        let t = now
        let who = visitor
        let index = Self.neighbors.firstIndex(of: who) ?? 0
        let point = land.friends[who, default: 0]
        let gifts = ["fruit", "fish", "herb", "wood"]
        let gift = gifts[index]
        let date = day
        let says = [
            gameText("Pears make the flakiest pies. Bring me one?", "ขอสาลี่สักผลไปทำพายได้ไหม"),
            gameText("My boat needs a lucky fish.", "อยากได้ปลานำโชคไว้บนเรือ"),
            gameText("I brew mint for chilly travelers.", "ฉันชงมินต์ให้คนเดินทางแก้หนาว"),
            gameText("One more log for the festival bonfire!", "ขอไม้เพิ่มสำหรับกองไฟเทศกาล"),
        ]
        let greeting = point >= 3 ? gameText("Good to see you again! ", "ดีใจที่ได้เจออีก ") : ""
        page("friends", gameText("Visitors", "แขกมาเยือน"), "\(who)  ♥ \(point)/10   ·   \(greeting)\(says[index])")
        let done = gameText("Come back tomorrow", "กลับมาพรุ่งนี้")
        offer(
            "greet", gameText("Say hello to \(who)", "ทักทาย \(who)"), "+1 ♥",
            lock: land.dates["greet"] == date ? done : nil
        ) { s, p in
            s.dates["greet"] = date
            s.friends[who] = min(10, point + 1)
            p.bond()
            s.grant("herb")
            return gameText("\(who) shared fresh mint.", "\(who) แบ่งมินต์ให้")
        }
        let hearts = perk == .hearth ? 3 : 2
        offer(
            "gift", gameText("Give \(item(gift))", "ให้\(item(gift))"), "+\(hearts) ♥", cost: [gift: 1],
            lock: land.dates["gift"] == date ? done : nil
        ) { s, p in
            s.dates["gift"] = date
            s.friends[who] = min(10, point + hearts)
            p.bond()
            p.practice(.hearth)
            s.grant("moonseed")
            if point < 3 && point + hearts >= 3 { s.grant("egg") }
            return gameText("\(who) gave you a moonseed!", "\(who) ให้เมล็ดจันทร์")
                + (point < 3 && point + hearts >= 3 ? gameText(" You also found an egg.", " ได้ไข่ด้วย") : "")
        }
        let duration: Double = land.decor.values.contains("bench") ? 7200 : 3600
        for pal in Self.neighbors {
            let score = land.friends[pal, default: 0]
            if land.visit(at: t) == pal { continue }
            let lamp = land.decor.values.contains("lamp")
            offer(
                "invite-" + pal.lowercased(), gameText("Invite \(pal)", "เชิญ \(pal)"),
                "♥ \(score) · " + gameText("Travel together", "เดินทางด้วยกัน"),
                lock: score >= 3 || lamp ? nil : gameText("Reach 3 hearts or place a lamp", "สะสม 3 ใจหรือวางโคมไฟ")
            ) { s, p in
                s.guest = pal
                s.guestUntil = t.addingTimeInterval(duration)
                p.play()
                return gameText("\(pal) came to visit!", "\(pal) มาเยี่ยมแล้ว")
            }
        }
        if let job = land.nest {
            offer("hatch", gameText("Meet your companion", "พบเพื่อนตัวน้อย"), lock: wait(job)) { s, p in
                if !s.companions.contains(job.kind) { s.companions.append(job.kind) } else { s.grant("gem", 2) }
                s.companion = job.kind
                s.nest = nil
                p.practice(.lunar, points: 2)
                return gameText("A \(item(job.kind)) hatched!", "\(item(job.kind))ออกจากไข่แล้ว")
            }
        } else {
            offer(
                "nest", gameText("Incubate a mystery egg", "ฟักไข่ปริศนา"),
                gameText("10 min · separate from your family", "10 นาที · เป็นเพื่อน ไม่เปลี่ยนรุ่น"), cost: ["egg": 1]
            ) { s, _ in
                let all = ["glowbug", "puff", "minnow"]
                let kind = all.filter { !s.companions.contains($0) }.randomElement() ?? all.randomElement()!
                s.nest = TimedJob(kind: kind, ready: t.addingTimeInterval(600))
                return gameText("A tiny heartbeat inside the egg.", "ได้ยินเสียงหัวใจเล็ก ๆ")
            }
        }
        for key in land.companions where land.companion != key {
            offer("call-" + key, item(key)) { s, _ in
                s.companion = key
                return gameText("Joined by ", "มากับ ") + item(key)
            }
        }
        if land.companion != nil {
            offer("rest-pal", gameText("Let companion rest", "ให้เพื่อนพัก")) { s, _ in
                s.companion = nil
                return gameText("Back in the nest.", "กลับรังแล้ว")
            }
        }
    }

    mutating func clinic() {
        let t = now
        let title = gameText("Cell clinic", "คลินิกเซลล์")
        guard let condition = sick else {
            page(
                "clinic", title,
                gameText(
                    "Healthy. Clean regularly to prevent dust spots. There’s no permanent harm if you’re away.",
                    "แข็งแรงดี หมั่นทำความสะอาดเพื่อป้องกันฝุ่น หากไม่อยู่ก็ปลอดภัย"))
            return
        }
        let cell = 1 + Int(pet.id.uuid.4) % 9
        let scanned = pet.life.scanned
        let code = (1...9).map { $0 == cell ? "◆" : "○" }
        let grid = stride(from: 0, to: 9, by: 3).map { code[$0...$0 + 2].joined(separator: "  ") }.joined(
            separator: "\n")
        page(
            "clinic", title,
            scanned
                ? item(condition) + " · "
                    + gameText(
                        "Treat the cell marked ◆. Count 1 to 9 from the top left.", "รักษาช่อง ◆ นับ 1 ถึง 9 จากซ้ายบน")
                    + "\n" + grid : gameText("A cell looks cloudy. Scan for a remedy.", "มีเซลล์ขุ่น ลองตรวจหาวิธีรักษา"))
        if !scanned {
            offer("scan", gameText("Examine cells", "ตรวจเซลล์")) { _, p in
                p.life.illness = condition
                p.life.scanned = true
                return gameText("Diagnosis · ", "ผลตรวจ · ") + item(condition)
            }
        } else {
            let medicine = condition == "dust" ? "herb" : "tonic"
            for n in 1...9 {
                offer("heal\(n)", "\(n)", item(medicine), cost: [medicine: 1]) { s, p in
                    if n != cell {
                        s.grant(medicine)
                        return gameText("Healthy cell. Medicine saved.", "เซลล์ปกติ เก็บยาไว้")
                    }
                    p.life.illness = nil
                    p.life.scanned = false
                    p.life.rested = t
                    p.bond()
                    p.clean()
                    s.total["cures", default: 0] += 1
                    return gameText("Recovered! The cells are clear.", "หายแล้ว เซลล์สดใส")
                }
            }
        }
    }
}
