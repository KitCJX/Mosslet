import PetLife
import SwiftUI

struct ExploreView: View {
    @ObservedObject var garden: Garden
    private var tab: String { garden.exploreTab }
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var preview: Occasion?
    private let icons = [
        "today": "sun.max", "garden": "leaf", "games": "gamecontroller", "market": "basket",
        "trips": "map", "friends": "heart", "clinic": "cross.case", "kitchen": "fork.knife", "workshop": "hammer",
        "atlas": "book", "festivals": "gift",
    ]

    var body: some View {
        let guide = garden.world.fieldGuide(at: garden.now)
        let page = guide.activities.first { $0.id == tab } ?? guide.activities[0]
        let showsHome = ["today", "garden", "workshop", "friends", "trips", "festivals"].contains(tab)
        HStack(alignment: .top, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(guide.activities) { part in
                        Button {
                            garden.exploreTab = part.id
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: icons[part.id] ?? "leaf").frame(width: 15)
                                Text(part.id == "games" ? gameText("Games", "เกม") : part.title).lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Spacer(minLength: 0)
                                if ready(part.id, guide) {
                                    Circle().fill(.orange).frame(width: 7, height: 7).accessibilityLabel(
                                        gameText("Ready", "พร้อม"))
                                }
                            }.frame(height: 19)
                        }.buttonStyle(GardenButton(primary: tab == part.id))
                    }
                }.padding(9)
            }.frame(width: 148)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        if !showsHome && tab != "games" {
                            LivePortrait(
                                pet: garden.pet, now: garden.now, motion: garden.motion, size: 44,
                                outfit: guide.festivals.outfit)
                        }
                        Text(page.title).font(.system(size: 23, weight: .bold, design: .serif))
                        Spacer()
                        Image(systemName: "circle.inset.filled").foregroundStyle(Color(hex: 0xd99530))
                        Text("\(guide.coins)").font(.headline.monospacedDigit()).accessibilityLabel(
                            "\(guide.coins) \(item("coin"))")
                    }
                    if tab == "festivals" {
                        HStack {
                            Picker(gameText("Preview", "ตัวอย่าง"), selection: $preview) {
                                Text(gameText("Live home", "บ้านจริง")).tag(Occasion?.none)
                                ForEach(Occasion.allCases, id: \.self) { item in
                                    Text(item.title).tag(Optional(item))
                                }
                            }
                            .onChange(of: preview) {
                                if let preview { garden.motion.play(.party(preview, preview: true)) }
                            }
                            if let preview, !reduced {
                                Button(gameText("Replay", "ดูอีกครั้ง")) {
                                    garden.motion.play(.party(preview, preview: true))
                                }.buttonStyle(GardenButton())
                            }
                        }
                    }
                    if showsHome {
                        if garden.bookVisible {
                            Landscape(
                                pet: garden.pet, estate: garden.world.estate, now: garden.now,
                                motion: garden.motion, festivals: guide.festivals, preview: preview
                            )
                            .aspectRatio(240.0 / 106, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    if garden.bookVisible, tab == "games" {
                        GameScene(guide: guide, pet: garden.pet, now: garden.now, motion: garden.motion)
                    }
                    if let preview {
                        Text("\(preview.season) · \(preview.costume)").font(.headline)
                        Text(
                            gameText(
                                "This preview won’t change your save. On the day, open Today for a clue.",
                                "ตัวอย่างนี้ไม่เปลี่ยนเซฟ เมื่อถึงวันจริงให้เปิดหน้าวันนี้เพื่อดูคำใบ้")
                        )
                        .font(.callout).foregroundStyle(Color.muted)
                        Button(gameText("Back to live home", "กลับบ้านจริง")) { self.preview = nil }
                            .buttonStyle(GardenButton())
                    } else {
                        Text(page.description).font(.callout).lineSpacing(3).fixedSize(
                            horizontal: false, vertical: true)
                        if let message = guide.log.first, tab == "today" || tab == guide.lastSection {
                            Label(message, systemImage: "sparkle").font(.callout.weight(.medium))
                                .padding(9).frame(maxWidth: .infinity, alignment: .leading).background(
                                    Color.soft, in: RoundedRectangle(cornerRadius: 8))
                        }
                        if tab == "games", guide.game == "fish" {
                            ProgressView(value: Double(guide.tension), total: guide.owned.contains("net") ? 5 : 4)
                                .tint(guide.tension >= 3 ? .orange : Color.moss)
                        }
                        if tab == "festivals" {
                            Text(
                                gameText(
                                    "After hatching, use Feed, Play or Clean to solve a clue. Keep the outfit for your whole family. A chosen outfit stays on until you follow the calendar again.",
                                    "เมื่อไข่ฟักแล้ว ให้อาหาร เล่น หรือเช็ดบ้านตามคำใบ้เพื่อเก็บชุดไว้ใช้ได้ทุกรุ่น ชุดที่เลือกจะอยู่จนกว่าจะกลับไปแต่งตามเทศกาล"
                                )
                            )
                            .font(.callout).fixedSize(horizontal: false, vertical: true)
                            ForEach(
                                page.options.filter { option in
                                    option.id == "wear-auto"
                                        || guide.festivals.unlocked.contains { option.id == "wear-" + $0.rawValue }
                                }
                            ) { choice in tile(choice) }
                        } else {
                            options(page, guide)
                        }
                    }
                    Divider()
                    Text(gameText("Backpack", "กระเป๋า")).font(.headline)
                    Text(
                        guide.inventory.keys.sorted().filter { guide.inventory[$0, default: 0] > 0 }.map {
                            "\(item($0)) ×\(guide.inventory[$0,default:0])"
                        }.joined(separator: "   ·   ")
                    ).font(.callout).foregroundStyle(Color.muted)
                    if tab == "atlas" {
                        Text(gameText("Collection", "ของสะสม")).font(.headline)
                        Text(
                            (guide.owned + guide.companions + guide.medals + guide.discoveries).map(item).joined(
                                separator: " · ")
                        )
                        .font(.callout)
                        Text(gameText("Recent adventures", "การผจญภัยล่าสุด")).font(.headline)
                        ForEach(Array(guide.log.enumerated()), id: \.offset) { _, note in Text(note).font(.callout) }
                    }
                }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            }.id(tab)
        }.onChange(of: tab) { preview = nil }
    }

    private func ready(_ id: String, _ guide: FieldGuide) -> Bool {
        switch id {
        case "festivals": return guide.festivals.found.count < guide.festivals.active.count
        case "clinic": return guide.illness != nil
        case "garden": return (guide.plot?.ready ?? .distantFuture) <= garden.now
        case "trips": return (guide.trip?.ready ?? .distantFuture) <= garden.now
        case "friends": return (guide.nest?.ready ?? .distantFuture) <= garden.now
        case "today": return guide.choices.contains { $0.id == "reward" }
        case "games": return guide.game != nil
        default: return false
        }
    }

    @ViewBuilder private func options(_ page: Activity, _ guide: FieldGuide) -> some View {
        let grid = guide.game == "dig" || guide.game == "train"
        let columns =
            (page.id == "games" && grid && page.options.count > 2) || (page.id == "clinic" && page.options.count > 1)
        if columns {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3)) {
                ForEach(page.options.filter { $0.id != "quit-round" }) { choice in tile(choice) }
            }
        }
        ForEach(page.options.filter { !columns || $0.id == "quit-round" }) { choice in tile(choice) }
    }
    private func tile(_ choice: Option) -> some View {
        Button {
            garden.explore(choice.id)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(choice.title).font(.system(size: 13, weight: .semibold))
                if !choice.detail.isEmpty { Text(choice.detail).font(.caption) }
                if let why = choice.locked { Text(why).font(.caption).foregroundStyle(Color.muted) }
            }.frame(maxWidth: .infinity, minHeight: 25, alignment: .leading).padding(.vertical, 2)
        }
        .buttonStyle(GardenButton(primary: choice.locked == nil && choice.id != "quit-round"))
        .disabled(choice.locked != nil)
        .accessibilityIdentifier(choice.id)
    }
}
