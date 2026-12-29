import Foundation

public enum Occasion: String, CaseIterable, Codable {
    case newYear = "new-year"
    case children, lunar, valentine, pi, easter, songkran, earth, ocean, stars, cat, moon, halloween, mosslet,
        christmas, anniversary

    public var title: String {
        switch self {
        case .newYear: gameText("New Year", "ปีใหม่")
        case .children: gameText("Thai Children’s Day", "วันเด็กแห่งชาติ")
        case .lunar: gameText("Lunar New Year", "ตรุษจีน")
        case .valentine: gameText("Valentine’s Day", "วันวาเลนไทน์")
        case .pi: gameText("Pi Day", "วันพาย")
        case .easter: gameText("Easter", "อีสเตอร์")
        case .songkran: gameText("Songkran", "สงกรานต์")
        case .earth: gameText("Earth Day", "วันคุ้มครองโลก")
        case .ocean: gameText("World Oceans Day", "วันมหาสมุทรโลก")
        case .stars: gameText("Star Festival", "เทศกาลดาว")
        case .cat: gameText("Cat Day", "วันแมว")
        case .moon: gameText("Mid-Autumn Festival", "เทศกาลไหว้พระจันทร์")
        case .halloween: gameText("Halloween", "ฮาโลวีน")
        case .mosslet: gameText("Mosslet Day", "วันมอสเลต")
        case .christmas: gameText("Christmas", "คริสต์มาส")
        case .anniversary: gameText("Family anniversary", "วันครบรอบครอบครัว")
        }
    }

    public var costume: String {
        switch self {
        case .newYear: gameText("Midnight crown", "มงกุฎเที่ยงคืน")
        case .children: gameText("Pinwheel cap", "หมวกกังหัน")
        case .lunar: gameText("Lion dance hood", "หมวกสิงโต")
        case .valentine: gameText("Sweetheart bow", "โบหัวใจ")
        case .pi: gameText("Pie baker’s hat", "หมวกคนอบพาย")
        case .easter: gameText("Tulip bonnet", "หมวกทิวลิป")
        case .songkran: gameText("Jasmine and floral shirt", "พวงมาลัยกับเสื้อลายดอก")
        case .earth: gameText("Sprout cape", "ผ้าคลุมต้นกล้า")
        case .ocean: gameText("Sailor suit", "ชุดกะลาสี")
        case .stars: gameText("Wishing star", "ดาวอธิษฐาน")
        case .cat: gameText("Calico ears", "หูแมวสามสี")
        case .moon: gameText("Moon rabbit", "กระต่ายจันทร์")
        case .halloween: gameText("Plum witch hat", "หมวกแม่มดสีพลัม")
        case .mosslet: gameText("Mushroom cap", "หมวกเห็ด")
        case .christmas: gameText("Holly hat and scarf", "หมวกฮอลลี่กับผ้าพันคอ")
        case .anniversary: gameText("Birthday cone", "หมวกวันเกิด")
        }
    }

    public var season: String {
        switch self {
        case .newYear: gameText("Dec 31 – Jan 1", "31 ธ.ค. – 1 ม.ค.")
        case .children: gameText("Second Saturday in January", "วันเสาร์ที่สองของมกราคม")
        case .lunar: gameText("First day of the Chinese lunar year", "วันขึ้นปีใหม่ตามปฏิทินจีน")
        case .valentine: gameText("Feb 14", "14 ก.พ.")
        case .pi: gameText("Mar 14", "14 มี.ค.")
        case .easter: gameText("Easter Sunday · March or April", "วันอาทิตย์อีสเตอร์ · มี.ค. หรือ เม.ย.")
        case .songkran: gameText("Apr 13–15", "13–15 เม.ย.")
        case .earth: gameText("Apr 22", "22 เม.ย.")
        case .ocean: gameText("Jun 8", "8 มิ.ย.")
        case .stars: gameText("Jul 7", "7 ก.ค.")
        case .cat: gameText("Aug 8", "8 ส.ค.")
        case .moon: gameText("15th day of the 8th Chinese lunar month", "ขึ้น 15 ค่ำ เดือน 8 ตามปฏิทินจีน")
        case .halloween: gameText("Oct 31", "31 ต.ค.")
        case .mosslet: gameText("Nov 24", "24 พ.ย.")
        case .christmas: gameText("Dec 24–25", "24–25 ธ.ค.")
        case .anniversary: gameText("Each year on your first egg’s birthday", "ทุกปีในวันเกิดไข่ใบแรก")
        }
    }

    // Keep the clue and the action it describes together. No purchases or timed inputs.
    var secret: (clue: String, action: Care, place: Habitat?) {
        switch self {
        case .newYear: (gameText("Play above the clouds to light the sky.", "เล่นเหนือเมฆให้ฟ้าสว่าง"), .play, .sky)
        case .children: (gameText("Can your little one bounce a ball?", "ลองเดาะบอลกับน้องดูสิ"), .play, nil)
        case .lunar: (gameText("Sweep out the old year.", "ปัดกวาดสิ่งเก่าต้อนรับปีใหม่"), .clean, nil)
        case .valentine: (gameText("Share a little red fruit.", "แบ่งผลไม้สีแดงลูกเล็กให้น้อง"), .feed(.berry), nil)
        case .pi: (gameText("A round ball rolls in the grass.", "ลูกบอลกลมกลิ้งในทุ่งหญ้า"), .play, .meadow)
        case .easter:
            (gameText("The meadow bunny wants a leafy snack.", "กระต่ายในทุ่งหญ้าอยากกินใบอ่อน"), .feed(.leaf), .meadow)
        case .songkran: (gameText("A splash washes the old year away.", "สาดน้ำล้างเรื่องเก่าให้สะอาด"), .clean, nil)
        case .earth: (gameText("Give your pet something green.", "ให้น้องกินอะไรสีเขียวสิ"), .feed(.leaf), nil)
        case .ocean: (gameText("Tidy the shore by the water.", "เก็บกวาดริมฝั่งให้สะอาด"), .clean, .water)
        case .stars: (gameText("Offer a red planet in the sky.", "เสิร์ฟดาวสีแดงบนฟากฟ้า"), .feed(.berry), .sky)
        case .cat: (gameText("Even a kitten loves a ball.", "ลูกแมวชอบเล่นลูกบอล"), .play, nil)
        case .moon:
            (
                gameText("Offer a green snack in the sky under the moon.", "ส่งของว่างสีเขียวจากฟากฟ้าไปให้ดวงจันทร์"),
                .feed(.leaf), .sky
            )
        case .halloween: (gameText("The little ghost wants a red treat.", "ผีน้อยอยากได้ขนมสีแดง"), .feed(.berry), nil)
        case .mosslet: (gameText("A clean meadow helps moss grow.", "ทำความสะอาดทุ่งหญ้าให้มอสโต"), .clean, .meadow)
        case .christmas: (gameText("Bounce a ball to ring the bells.", "เดาะบอลให้กระดิ่งดัง"), .play, nil)
        case .anniversary: (gameText("Play a birthday game together.", "เล่นด้วยกันฉลองวันเกิด"), .play, nil)
        }
    }

    public var stamp: String { "keepsake-" + rawValue }

    // Western Gregorian Easter, using the Meeus/Jones/Butcher computus.
    static func easterDate(_ year: Int) -> Int {
        let a = year % 19
        let b = year / 100
        let c = year % 100
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - b / 4 - g + 15) % 30
        let l = (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let value = h + l - 7 * m + 114
        return value / 31 * 100 + value % 31 + 1
    }
}

public struct FestivalDay: Encodable {
    public let active: [Occasion]
    public let unlocked: [Occasion]
    public let found: [Occasion]
    public let outfit: Occasion?
    public let pinned: Occasion?
    public var scene: Occasion? { active.first }
    private enum CodingKeys: String, CodingKey { case active, unlocked, found, outfit, pinned }
    private let year: Int
    private let newYearCycle: Int

    func cycle(for event: Occasion) -> Int { event == .newYear ? newYearCycle : year }

    init(on date: Date, firstEgg: Date, land: Estate, zone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        let y = parts.year!
        let day = parts.day!
        let md = parts.month! * 100 + day
        var events = [Occasion]()
        switch md {
        case 1231, 101: events.append(.newYear)
        case 108...114 where parts.weekday == 7: events.append(.children)
        case 214: events.append(.valentine)
        case 314: events.append(.pi)
        case 413...415: events.append(.songkran)
        case 422: events.append(.earth)
        case 608: events.append(.ocean)
        case 707: events.append(.stars)
        case 808: events.append(.cat)
        case 1031: events.append(.halloween)
        case 1124: events.append(.mosslet)
        case 1224, 1225: events.append(.christmas)
        default: break
        }
        if md == Occasion.easterDate(y) { events.append(.easter) }
        // Match the calendar date printed in China, starting at the player's local midnight.
        if [1, 2, 9, 10].contains(parts.month!) {
            var civil = Calendar(identifier: .gregorian)
            var lunar = Calendar(identifier: .chinese)
            civil.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
            lunar.timeZone = civil.timeZone
            if let noon = civil.date(from: DateComponents(year: y, month: parts.month, day: day, hour: 12)) {
                let moon = lunar.dateComponents([.month, .day, .isLeapMonth], from: noon)
                if moon.isLeapMonth != true {
                    if moon.month == 1 && moon.day == 1 { events.append(.lunar) }
                    if moon.month == 8 && moon.day == 15 { events.append(.moon) }
                }
            }
        }
        let born = calendar.dateComponents([.year, .month, .day], from: firstEgg)
        let birthday = born.month! * 100 + born.day!
        if y > born.year!,
            md == birthday
                || (birthday == 229 && md == 228 && calendar.range(of: .day, in: .month, for: date)?.count == 28)
        {
            events.append(.anniversary)
        }

        // New Year's Eve and New Year's Day share a single discovery.
        let cycle = md == 1231 ? y + 1 : y
        year = y
        newYearCycle = cycle
        active = events
        unlocked = Occasion.allCases.filter { land.dates[$0.stamp] != nil }
        found = events.filter { (land.dates[$0.stamp] ?? 0) >= ($0 == .newYear ? cycle : y) }
        pinned = land.pinnedOutfit.flatMap { land.dates[$0.stamp] != nil ? $0 : nil }
        outfit = pinned ?? events.first
    }
}

extension FestivalDay {
    var hints: String {
        active.map { event in
            let clue = found.contains(event) ? gameText("Found", "พบแล้ว") + " · " + event.costume : event.secret.clue
            return "✦ " + event.title + " · " + clue
        }.joined(separator: "\n")
    }
}

extension World {
    public func festivals(at date: Date, zone: TimeZone = .current) -> FestivalDay {
        FestivalDay(on: gameTime(date), firstEgg: family.first?.parent.born ?? pet.born, land: estate, zone: zone)
    }

    mutating func discoverSurprises(_ care: Care, at date: Date) {
        guard pet.stage(at: date) != .egg else { return }
        let day = festivals(at: date)
        for event in day.active where !day.found.contains(event) {
            let secret = event.secret
            guard care == secret.action, secret.place == nil || secret.place == pet.habitat else { continue }
            estate.dates[event.stamp] = day.cycle(for: event)
            estate.remember("✦ \(event.title) · \(event.costume)")
        }
    }
}

extension Board {
    mutating func celebrations() {
        let kept = festivals.unlocked.count
        let tally = gameText("Outfits kept", "ชุดที่สะสม") + " · \(kept)/\(Occasion.allCases.count)"
        let clue =
            festivals.active.isEmpty
            ? gameText("Special days bring a new scene. Look for a clue in Today.", "วันพิเศษมีฉากใหม่ ลองหาคำใบ้ในหน้าวันนี้")
            : festivals.hints
        page("festivals", gameText("Festivals", "เทศกาล"), tally + "\n" + clue)
        if let pinned = festivals.pinned {
            offer("wear-auto", gameText("Follow the calendar", "แต่งตัวตามเทศกาล"), pinned.costume) { s, _ in
                s.pinnedOutfit = nil
                return gameText("Back to calendar outfits.", "กลับมาแต่งตัวตามเทศกาลแล้ว")
            }
        }
        for event in Occasion.allCases {
            let locked =
                !festivals.unlocked.contains(event)
                ? gameText("Undiscovered", "ยังไม่ค้นพบ")
                : festivals.pinned == event ? gameText("Wearing", "กำลังใส่") : nil
            offer(
                "wear-" + event.rawValue, gameText("Wear ", "ใส่") + event.costume,
                event.title + " · " + event.season, lock: locked
            ) { s, _ in
                s.pinnedOutfit = event
                return gameText("Wearing ", "กำลังใส่") + event.costume
            }
        }
    }
}
