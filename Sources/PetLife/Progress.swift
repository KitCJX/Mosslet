import Foundation

extension Board {
    mutating func today() {
        let date = day
        let hour = Calendar.current.component(.hour, from: now)
        let skies = weather
        let quarter = season
        let extra = land.companion == "glowbug" ? 5 : 0
        let dayDone = gameText("Tomorrow", "พรุ่งนี้")
        let tasks = [
            ("wins", 1, gameText("Win a round in Games", "ชนะเกมหนึ่งครั้ง")),
            ("harvest", 1, gameText("Grow and pick a crop in Garden", "ปลูกและเก็บเกี่ยวในสวน")),
            ("cook-pie", 1, gameText("Bake a pear pie in Kitchen", "ทำพายสาลี่ในครัว")),
            ("return", 1, gameText("Complete an expedition", "กลับจากสำรวจ")),
            ("gift", 1, gameText("Bring a visitor their favorite gift", "ให้ของขวัญแขก")),
            ("trips-reef", 1, gameText("Build a boat and return from Glass Reef", "ต่อเรือและกลับจากแนวปะการัง")),
            ("trips-peak", 1, gameText("Train twice and explore Kite Peak", "ฝึกสองครั้งแล้วไปยอดเขา")),
            ("trips-moon", 1, gameText("Craft a telescope and visit Honey Moon", "สร้างกล้องแล้วเดินทางไปดวงจันทร์")),
            ("hatch", 1, gameText("Hatch a companion in Visitors", "ฟักไข่เพื่อนในหน้าแขก")),
        ]
        let level = land.chapter
        let mission =
            level < tasks.count
            ? tasks[level]
            : ("wins", 10 * (level - tasks.count + 1), gameText("Win more games for a star chest", "เล่นเกมสะสมหีบดาว"))
        let credit = land.total[mission.0, default: 0]
        let target = mission.1
        let desc =
            gameText("Chapter \(level+1)", "บทที่ \(level+1)") + "  ·  " + mission.2
            + "   \(min(credit,target))/\(target)"
        let status = [item(season), item(weather), pet.personality, item(mood)].joined(separator: " · ")
        let prompt = sick != nil ? gameText("Visit Cell clinic to help your pet.", "ไปคลินิกเพื่อรักษาน้อง") : desc
        page(
            "today", gameText("Today", "วันนี้"),
            "\(prompt)\n\(status)\n"
                + gameText(
                    "Likes \(pet.favorite.title) · \(pet.habit) · Bond \(pet.life.trust) · Courage \(pet.life.courage)",
                    "ชอบ\(pet.favorite.title) · \(pet.habit) · สนิท \(pet.life.trust) · กล้า \(pet.life.courage)"))
        if !festivals.active.isEmpty {
            pages[pages.count - 1].description += "\n" + festivals.hints
        }
        if pet.life.trust >= 5 && land.dates["favor"] != date {
            let prefersMorning = pet.life.mornings >= pet.life.evenings
            let awake = prefersMorning ? hour < 12 : hour >= 12
            offer(
                "favor", gameText("A gift from your pet", "ของขวัญจากน้อง"), pet.habit,
                lock: awake
                    ? nil
                    : (prefersMorning
                        ? gameText("Visit before noon", "มาก่อนเที่ยง") : gameText("Visit after noon", "มาหลังเที่ยง"))
            ) { s, p in
                s.dates["favor"] = date
                let good = p.gift
                s.grant(good, 2)
                return gameText("Your pet brought two gifts!", "น้องนำของมาฝากสองชิ้น") + " · " + item(good)
            }
        }
        if credit >= target {
            offer("reward", gameText("Collect chapter reward", "รับรางวัลบทนี้"), mission.2) { s, _ in
                s.chapter += 1
                s.coins += 10
                let prize = ["seed", "herb", "wood", "gem", "fish", "gem", "fuel", "egg", "moonseed"][min(8, level)]
                s.grant(prize)
                return gameText("Chapter cleared! 10 coins + \(item(prize))", "ผ่านบทนี้แล้ว ได้ 10 เหรียญและ\(item(prize))")
            }
        }
        if land.dates["parcel"] != date {
            let key =
                ["sun": "seed", "rain": "herb", "mist": "moonseed", "wind": "wood", "stars": "gem"][skies] ?? "seed"
            offer("parcel", gameText("Open today’s parcel", "เปิดพัสดุวันนี้"), item(key) + " · +\(3+extra) " + item("coin"))
            { s, _ in
                s.dates["parcel"] = date
                s.grant(key)
                s.coins += 3 + extra
                return gameText("Found \(item(key)) and \(3+extra) coins.", "พบ\(item(key))และ \(3+extra) เหรียญ")
            }
        }
        let morning = Calendar.current.startOfDay(for: now)
        let night = Int(morning.timeIntervalSince1970 / 3600)
        if hour >= 7 && pet.born < morning && land.dates["morning"] != night {
            offer(
                "dawn", gameText("Check the doorstep", "ดูหน้าประตู"),
                gameText("Something was left overnight", "เมื่อคืนมีใครมาฝากของ")
            ) { s, _ in
                s.dates["morning"] = night
                let prize = Int.random(in: 0..<7) == 0 ? "egg" : "moonseed"
                s.grant(prize)
                return gameText("A night visitor left a \(item(prize))!", "แขกยามดึกฝาก\(item(prize))ไว้")
            }
        }
        if skies == "stars" {
            let name =
                ["spring": "Petal Fair", "summer": "Sun Parade", "autumn": "Lantern Night", "winter": "Snow Carnival"][
                    quarter] ?? ""
            offer(
                "festival", gameText(name, "เทศกาล" + item(quarter)),
                gameText("Win a seasonal medal and a companion egg", "คว้าเหรียญประจำฤดูและไข่เพื่อน"), cost: ["pie": 1],
                lock: land.dates["festival"] == date ? dayDone : nil
            ) { s, p in
                s.dates["festival"] = date
                if !s.medals.contains(quarter) { s.medals.append(quarter) }
                s.grant("egg")
                s.grant("fuel")
                p.bond()
                return gameText("A winning pie! You received an egg and stardust.", "พายชนะรางวัล ได้ไข่และฝุ่นดาว")
            }
        }
        if pet.life.courage < 3 {
            offer(
                "comfort", gameText("Practice near \(pet.fear.title)", "ฝึกที่\(pet.fear.title)"),
                gameText(
                    "Afraid of \(pet.fear.title) · +1 courage once a day", "กลัว\(pet.fear.title) · เพิ่มความกล้าวันละครั้ง"),
                lock: hatch
                    ?? (land.dates["comfort"] == date
                        ? dayDone : pet.habitat == pet.fear ? nil : gameText("Move there in Home", "ย้ายถิ่นที่บ้านก่อน"))
            ) { s, p in
                p.life.courage += 1
                p.bond()
                s.dates["comfort"] = date
                return gameText("Braver together!", "กล้าขึ้นแล้ว")
            }
        }
        let challenge = ["fishWins", "digWins", "trainWins"][max(0, date) % 3]
        let key = "goal-\(challenge)"
        let label =
            [
                "fishWins": gameText("Fishing", "ตกปลา"), "digWins": gameText("Treasure", "ขุดสมบัติ"),
                "trainWins": gameText("Echo", "ฝึกจำ"),
            ][challenge] ?? ""
        if land.dates["challenge"] != date {
            let done = land.dates[key] == date
            offer(
                "challenge", gameText("Daily challenge · ", "ภารกิจวันนี้ · ") + label,
                gameText("8 coins + stardust", "8 เหรียญและฝุ่นดาว"),
                lock: done ? nil : gameText("Win today", "ชนะวันนี้")
            ) { s, _ in
                s.dates["challenge"] = date
                s.coins += 8
                s.grant("fuel")
                return gameText("Daily challenge cleared.", "ผ่านภารกิจประจำวัน")
            }
        }
    }

    mutating func collection(_ world: World) {
        let forms = Set(world.records(at: now).compactMap(\.adultName)).sorted()
        let records =
            forms.isEmpty ? gameText("First adult at 72 hours.", "พบร่างแรกใน 72 ชั่วโมง") : forms.joined(separator: " · ")
        let goal = pet.form == nil ? gameText("Forecast", "แนวโน้ม") : gameText("Adult", "โตเต็มวัย")
        let line = gameText(
            "Reach 2 points before 72 hours. Highest wins, ties follow this list. Inherited talent adds 1. Adult perks follow each skill.",
            "สะสม 2 แต้มก่อน 72 ชม. แต้มสูงสุดชนะ เสมอใช้ลำดับนี้ พรสวรรค์จากพ่อแม่บวกหนึ่ง แต่ละทางมีโบนัสเมื่อโต")
        let list = Path.allCases.map { path in
            let n = pet.life.skills[path.rawValue, default: 0] + (pet.life.affinity == path && path != .wild ? 1 : 0)
            return "\(path.title) \(n)   \(path.hint)"
        }
        page(
            "atlas", gameText("Field notes", "บันทึก"),
            "\(goal) · \(pet.life.leading.title) · \(pet.life.mark.title)\n\(forms.count)/54 · \(records)\n\n\(line)\n\n"
                + list.joined(separator: "\n"))
    }
}
