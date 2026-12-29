import Foundation

extension Board {
    mutating func orchard() {
        let title = gameText("Garden", "สวน")
        let climate = weather
        let t = now
        if let crop = land.plot {
            let ready = wait(crop)
            let n = (perk == .bloom ? 2 : 1) * (crop.kind == "fruit" ? 3 : 2)
            page("garden", title, "\(item(crop.kind))  ·  \(ready ?? gameText("Ripe!","สุกแล้ว"))")
            if !crop.boosted && ready != nil {
                offer(
                    "water", gameText("Water the soil", "รดน้ำ"),
                    gameText("Halve the remaining time once", "ลดเวลาที่เหลือครึ่งหนึ่งได้ครั้งเดียว")
                ) { s, _ in
                    s.plot?.boosted = true
                    s.plot?.ready = t.addingTimeInterval(crop.ready.timeIntervalSince(t) / 2)
                    return gameText("Fresh green shoots appeared.", "ต้นอ่อนงอกแล้ว")
                }
            }
            offer("harvest", gameText("Pick \(n) × \(item(crop.kind))", "เก็บ \(item(crop.kind)) × \(n)"), lock: ready) {
                s, p in
                s.plot = nil
                s.grant(crop.kind, n)
                s.grant("seed")
                p.practice(.bloom)
                return gameText(
                    "Harvested \(n) × \(item(crop.kind)) and a seed.", "ได้ \(item(crop.kind)) × \(n) และเมล็ด")
            }
        } else {
            page(
                "garden", title,
                gameText(
                    "Rain and the windmill shorten growth. Ripe fruit never spoils.", "ฝนและกังหันช่วยให้โตเร็ว ผลไม้ไม่เน่า"))
            for rare in [false, true] {
                let fruit = rare ? "moonfruit" : "fruit"
                let minutes = (rare ? 60 : 10) * (climate == "rain" || land.decor.values.contains("mill") ? 1 : 2) / 2
                offer(
                    rare ? "plant-moon" : "plant", gameText("Plant \(item(fruit))", "ปลูก\(item(fruit))"),
                    gameText("\(minutes) min", "\(minutes) นาที"), cost: [rare ? "moonseed" : "seed": 1]
                ) { s, _ in
                    s.plot = TimedJob(kind: fruit, ready: t.addingTimeInterval(Double(minutes * 60)))
                    return gameText(
                        "Planted \(item(fruit)). Water it to speed things up.", "ปลูก\(item(fruit))แล้ว รดน้ำให้โตเร็วขึ้น")
                }
            }
        }
        let slot = Int(t.timeIntervalSince1970 / 900)
        let bonus = perk == .wild || land.companion == "puff" ? 2 : 1
        offer(
            "forage", gameText("Gather mint and wood", "เก็บมินต์และไม้"), gameText("Once per quarter hour", "ทุก 15 นาที"),
            lock: land.dates["forage"] == slot ? gameText("Next quarter hour", "รอรอบถัดไป") : nil
        ) { s, _ in
            s.dates["forage"] = slot
            s.grant("herb", bonus)
            s.grant("wood", bonus)
            return gameText("+\(bonus) mint · +\(bonus) wood", "+มินต์ \(bonus) · +ไม้ \(bonus)")
        }
    }

    mutating func kitchen() {
        page(
            "kitchen", gameText("Kitchen", "ครัว"),
            gameText(
                "Cook now, serve later. Meals fill Fullness. Medicine goes to the clinic.",
                "ทำอาหารเก็บไว้ให้กินจนอิ่มได้ ยาใช้ที่คลินิก"))
        let tip = perk == .ember ? 4 : 0
        for (key, cost) in [("pie", ["fruit": 2]), ("soup", ["fish": 1, "herb": 1]), ("tonic", ["herb": 2])] {
            offer("cook-" + key, gameText("Make \(item(key))", "ทำ\(item(key))"), cost: cost) { s, p in
                s.grant(key)
                s.coins += tip
                p.practice(.ember)
                return gameText("\(item(key)) ready!", "\(item(key))พร้อมแล้ว")
            }
        }
        for (key, food, path) in [
            ("fruit", Food.berry, Path.bloom), ("moonfruit", .leaf, .lunar), ("pie", .berry, .ember),
            ("soup", .leaf, .tide), ("jam", .berry, .lunar),
        ] {
            offer(
                "eat-" + key, gameText("Serve \(item(key))", "ให้กิน\(item(key))"), "\(food.title) · +2 \(path.title)",
                cost: [key: 1], lock: hatch
            ) { _, p in
                p.feed(food)
                p.practice(path, points: 2)
                p.bond()
                if key == "soup" || key == "pie" { p.play() }
                return gameText("Ate \(item(key)) · \(food.title)", "กิน\(item(key))แล้ว · \(food.title)")
            }
        }
    }

    mutating func market() {
        page(
            "market", gameText("Market", "ตลาด"),
            gameText("Earn coins in Games. Tools last across generations.", "เล่นเกมสะสมเหรียญ เครื่องมือเก็บไว้ได้ข้ามรุ่น"))
        for (key, n) in [
            ("seed", 2), ("herb", 2), ("wood", 3), ("fish", 5), ("moonseed", 18), ("lamp", 12), ("net", 20),
        ] {
            let durable = ["lamp", "net"].contains(key)
            if durable && land.owned.contains(key) { continue }
            let note =
                key == "net"
                ? gameText("Line holds 5 tension", "รองรับแรงดึง 5")
                : key == "lamp" ? gameText("Attract guests", "ดึงดูดแขก") : ""
            offer("buy-" + key, gameText("Buy \(item(key))", "ซื้อ\(item(key))"), note, cost: ["coin": n]) { s, _ in
                if durable { s.owned.append(key) } else { s.grant(key) }
                return gameText("Bought \(item(key)).", "ซื้อ\(item(key))แล้ว")
            }
        }
        for (key, value) in [
            ("fruit", 2), ("moonfruit", 7), ("pie", 7), ("soup", 9), ("fish", 3), ("gem", 8), ("shell", 5), ("jam", 16),
        ] where land.count(key) > 0 {
            offer(
                "sell-" + key, gameText("Sell \(item(key))", "ขาย\(item(key))"), "+\(value) \(item("coin"))",
                cost: [key: 1]
            ) { s, _ in
                s.coins += value
                return gameText("Sold \(item(key)) for \(value) coins.", "ขาย\(item(key)) ได้ \(value) เหรียญ")
            }
        }

        page(
            "workshop", gameText("Workshop", "โรงช่าง"),
            gameText(
                "Craft tools and furnish each habitat. Place an object to activate it.",
                "สร้างของและวางในแต่ละถิ่นเพื่อใช้ความสามารถ"))
        let plans: [(String, [String: Int], String)] = [
            ("bench", ["wood": 3], gameText("Longer visits", "แขกอยู่นานขึ้น")),
            ("mill", ["wood": 4, "gem": 1], gameText("Faster crops", "พืชโตเร็ว")),
            ("boat", ["wood": 3, "fish": 1], gameText("Open Glass Reef", "ปลดล็อกแนวปะการัง")),
            ("lens", ["gem": 2, "shell": 1], gameText("Reach the moon", "ไปดวงจันทร์")),
            ("fuel", ["gem": 1, "wood": 1], gameText("Fuel a moon trip", "ใช้เดินทางไปดวงจันทร์")),
        ]
        for (key, cost, hint) in plans where !land.owned.contains(key) {
            offer("craft-" + key, gameText("Craft \(item(key))", "สร้าง\(item(key))"), hint, cost: cost) { s, _ in
                if key == "fuel" { s.grant(key) } else { s.owned.append(key) }
                return gameText("Made \(item(key))!", "สร้าง\(item(key))แล้ว")
            }
        }
        let place = pet.habitat
        for key in land.owned where ["bench", "lamp", "mill"].contains(key) && land.decor[place.rawValue] != key {
            offer(
                "place-" + key, gameText("Move \(item(key)) to \(place.title)", "ย้าย\(item(key))ไป\(place.title)"),
                gameText("Replaces current decor", "แทนของตกแต่งเดิม")
            ) { s, _ in
                s.decor = s.decor.filter { $0.value != key }
                s.decor[place.rawValue] = key
                return gameText("Decorated \(place.title).", "ตกแต่ง\(place.title)แล้ว")
            }
        }
        if land.decor[place.rawValue] != nil {
            offer("store", gameText("Put decoration away", "เก็บของตกแต่ง")) { s, _ in
                s.decor[place.rawValue] = nil
                return gameText("Back in the workshop.", "เก็บไว้ในโรงช่างแล้ว")
            }
        }
    }
}
