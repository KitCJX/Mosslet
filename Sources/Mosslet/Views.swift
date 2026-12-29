import PetLife
import SwiftUI

enum Page: CaseIterable {
    case habitat, explore, journal, family, guide
    var title: String {
        switch self {
        case .habitat: gameText("Home", "บ้าน")
        case .journal: gameText("Journal", "สมุดสายพันธุ์")
        case .family: gameText("Family", "สายตระกูล")
        case .explore: gameText("Explore", "สำรวจ")
        case .guide: gameText("How to Play", "วิธีเล่น")
        }
    }
}
private func number(_ n: Int) -> String { String(format: "%02d", n) }
private func duration(_ seconds: TimeInterval) -> String {
    let minutes = max(0, Int(seconds / 60))
    return minutes < 60
        ? gameText("\(minutes) min", "\(minutes) นาที")
        : gameText("\(minutes / 60) hr \(minutes % 60) min", "\(minutes / 60) ชม. \(minutes % 60) นาที")
}
struct GardenButton: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .foregroundStyle(primary ? Color.paper : Color.forest)
            .background(primary ? Color.moss : Color.soft, in: RoundedRectangle(cornerRadius: 7))
            .opacity(configuration.isPressed ? 0.65 : 1).contentShape(Rectangle())
    }
}
struct CareBar: View {
    @ObservedObject var garden: Garden
    @State private var food = false
    var body: some View {
        HStack(spacing: 6) {
            if food && garden.pet.stage(at: garden.now) != .egg {
                ForEach(Food.allCases, id: \.self) { item in
                    Button(item.title) {
                        garden.care(.feed(item))
                        food = false
                    }.buttonStyle(GardenButton(primary: true))
                }
                Button(gameText("Back", "กลับ")) { food = false }.buttonStyle(GardenButton())
            } else {
                let egg = garden.pet.stage(at: garden.now) == .egg
                Button {
                    food = true
                } label: {
                    Label(gameText("Feed", "อาหาร"), systemImage: "carrot")
                }
                .buttonStyle(GardenButton(primary: !egg)).disabled(egg).opacity(egg ? 0.55 : 1)
                .help(
                    egg
                        ? gameText("Feed your pet once the egg hatches", "ให้อาหารได้หลังไข่ฟัก")
                        : gameText("Choose food", "เลือกอาหาร"))
                Button {
                    garden.care(.play)
                } label: {
                    Label(gameText("Play", "เล่น"), systemImage: "heart")
                }.buttonStyle(GardenButton())
                Button {
                    garden.care(.clean)
                } label: {
                    Label(gameText("Clean", "เช็ดบ้าน"), systemImage: "sparkles")
                }.buttonStyle(GardenButton())
            }
        }
        .onChange(of: garden.world.pet.id) { food = false }
    }
}
struct HomeView: View {
    @ObservedObject var garden: Garden
    let book: (Page) -> Void
    let hide: () -> Void
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "leaf.fill").font(.system(size: 11)).foregroundStyle(Color.moss)
                Text("Mosslet").font(.system(size: 15, weight: .bold, design: .serif))
                Spacer()
                Text("\(gameText("Gen", "รุ่น")) \(number(garden.world.generation))")
                    .font(.system(size: 10, weight: .medium)).foregroundStyle(Color.muted)
                Button {
                    book(.explore)
                } label: {
                    Image(systemName: "globe.americas.fill")
                }
                .help(Page.explore.title).accessibilityLabel(Page.explore.title)
                Button {
                    book(.guide)
                } label: {
                    Image(systemName: "questionmark.circle")
                }
                .help(Page.guide.title).accessibilityLabel(Page.guide.title)
                Button {
                    book(.habitat)
                } label: {
                    Image(systemName: "book")
                }.help(
                    gameText("Open home and journal", "เปิดสมุดและบ้านใหญ่")
                ).accessibilityLabel(
                    gameText("Open home and journal", "เปิดบ้านใหญ่"))
                Button(action: hide) { Image(systemName: "minus") }.help(
                    gameText("Hide the house in the menu bar", "เก็บบ้านไว้ที่เมนูบาร์")
                ).accessibilityLabel(gameText("Hide house", "เก็บบ้าน"))
            }.buttonStyle(.plain).padding(.horizontal, 11).frame(height: 29)
                .overlay(alignment: .leading) {
                    DragHandle().frame(width: 110, height: 29).accessibilityHidden(true).help(
                        gameText("Drag to move the house", "ลากเพื่อย้ายบ้าน"))
                }
            ZStack(alignment: .bottomLeading) {
                if garden.homeVisible {
                    Landscape(
                        pet: garden.pet, estate: garden.world.estate, now: garden.now, motion: garden.motion,
                        festivals: garden.festivals)
                } else {
                    Color.clear
                }
                if let event = garden.festivals.scene {
                    Button("✦ " + event.title) {
                        garden.exploreTab = "today"
                        book(.explore)
                    }
                    .buttonStyle(.plain).font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Color.paper).padding(.horizontal, 6).padding(.vertical, 3)
                    .background(Color.forest.opacity(0.85), in: Capsule()).padding(5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .help(gameText("Find the festival clue in Today", "ดูคำใบ้เทศกาลที่หน้าวันนี้"))
                }
                if !garden.response.isEmpty || garden.pet.stage(at: garden.now) == .egg {
                    Text(
                        garden.response.isEmpty
                            ? gameText("Hatching in under a minute", "ไข่กำลังฟัก · ภายใน 1 นาที") : garden.response
                    )
                    .font(.system(size: 9, weight: .medium)).foregroundStyle(Color.paper)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.forest.opacity(0.88), in: Capsule()).padding(5)
                }
            }
            CareBar(garden: garden).frame(maxWidth: .infinity).frame(height: 37)
        }
        .foregroundStyle(Color.forest).background(Color.paper).preferredColorScheme(.light)
        .frame(width: 270, height: 185).clipShape(RoundedRectangle(cornerRadius: 11))
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.edge, lineWidth: 1))
    }
}
struct JournalWindow: View {
    @ObservedObject var garden: Garden
    @State private var selected: UUID?
    private var pet: Pet { garden.pet }
    private var records: [Pet] { garden.world.records(at: garden.now) }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "leaf.fill").foregroundStyle(Color.moss)
                Text("Mosslet").font(.system(size: 22, weight: .bold, design: .serif))
                Spacer()
                ForEach(Page.allCases, id: \.self) { page in
                    Button(page.title) {
                        garden.page = page
                        selected = nil
                    }
                    .buttonStyle(GardenButton(primary: garden.page == page))
                }
            }.padding(.horizontal, 22).frame(height: 58)
            Divider()
            if garden.page == .explore {
                ExploreView(garden: garden)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        switch garden.page {
                        case .habitat: habitat
                        case .journal: journal
                        case .family: family
                        case .guide: guide
                        case .explore: EmptyView()
                        }
                    }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
                }.id(garden.page)
            }
        }.frame(minWidth: 555, minHeight: 500).foregroundStyle(Color.forest)
            .background(Color.paper).preferredColorScheme(.light)
            .alert(
                gameText("Couldn’t complete that move", "ทำรายการนี้ไม่ได้"),
                isPresented: Binding(get: { garden.problem != nil }, set: { if !$0 { garden.problem = nil } })
            ) {
                Button(gameText("OK", "ตกลง")) { garden.problem = nil }
            } message: {
                Text(garden.problem ?? "")
            }
    }
    @ViewBuilder private var guide: some View {
        let stage = pet.stage(at: garden.now)
        HStack {
            LivePortrait(pet: pet, now: garden.now, motion: garden.motion, outfit: garden.festivals.outfit)
            header(
                gameText("How to play", "วิธีเล่น"),
                "\(gameText("Generation", "รุ่น")) \(garden.world.generation) · \(pet.adultName ?? stage.title) · \(pet.habitat.title)"
            )
        }
        VStack(alignment: .leading, spacing: 8) {
            switch stage {
            case .egg:
                Text(
                    gameText(
                        "Your egg hatches on its own after one minute. Then choose Feed and pick Berry or Leaf.",
                        "ไข่จะฟักเองเมื่อครบ 1 นาที จากนั้นกดอาหารแล้วเลือกเบอร์รีหรือใบอ่อน"))
            case .baby, .young:
                Text(
                    gameText(
                        "Try raising a Tea Bear. Keep your pet in Meadow longer than anywhere else and feed it more Leaf meals than Berry meals.",
                        "ลองเลี้ยงหมีใบชา ให้น้องอยู่ทุ่งหญ้านานกว่าถิ่นอื่น และให้กินใบอ่อนบ่อยกว่าเบอร์รี"))
            case .adult:
                Text(
                    gameText(
                        "Your pet has grown up! Check Journal to see which habitat and food shaped this adult.",
                        "น้องโตแล้ว เปิดสมุดสายพันธุ์ดูว่าถิ่นและอาหารใดทำให้ได้ร่างนี้"))
            }
            Button(stage == .adult ? gameText("View Journal", "ดูสมุดสายพันธุ์") : gameText("Go to Home", "ไปที่บ้าน")) {
                garden.page = stage == .adult ? .journal : .habitat
            }.buttonStyle(GardenButton(primary: true))
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.soft, in: RoundedRectangle(cornerRadius: 10))
        guideStep(
            "globe.americas.fill", gameText("Try your first adventure", "เริ่มผจญภัย"),
            gameText(
                "Open Explore → Today and take your parcel. In Garden, plant a Sun pear and water it. Once your egg hatches, choose Games → Cast a line. Try Pull → Rest → Pull → Rest → Pull. Return to Today to collect your chapter reward. Pick the pears when Garden shows an orange dot.",
                "เปิดสำรวจ → วันนี้ รับพัสดุ ไปสวน ปลูกสาลี่แดดแล้วรดน้ำ หลังไข่ฟัก เปิดเกม → ตกปลา ลองกด ดึง → พัก → ดึง → พัก → ดึง กลับไปวันนี้เพื่อรับรางวัลบทนี้ เมื่อเห็นจุดสีส้มที่สวนให้กลับไปเก็บสาลี่"
            ))
        Button(Page.explore.title) { garden.page = .explore }.buttonStyle(GardenButton(primary: true))
        guideStep(
            "heart", gameText("Check the three bars in Home", "ดูแถบทั้งสามในบ้าน"),
            gameText(
                "Feed restores Fullness, Play restores Happiness and Clean restores Cleanliness. One meal or click fills the matching bar. If all three are full, you can come back later.",
                "ให้อาหารเพิ่มความอิ่ม เล่นเพิ่มความสุข เช็ดบ้านเพิ่มความสะอาด กดแต่ละอย่างครั้งเดียวก็เต็ม ถ้าเต็มแล้วค่อยกลับมาดูใหม่ได้"))
        guideStep(
            "leaf", gameText("Discover six adult forms", "ค้นพบร่างโตเต็มวัยทั้งหก"),
            gameText(
                "In Home, choose Meadow, Water or Sky. At 72 hours, the longest stay and most frequent food decide the adult form. Journal tracks time and meals. See Explore → Field notes for your specialty forecast.",
                "เลือกทุ่งหญ้า ริมน้ำ หรือฟากฟ้าที่หน้าบ้าน เมื่อครบ 72 ชั่วโมง ถิ่นที่อยู่นานที่สุดและอาหารที่กินบ่อยที่สุดจะกำหนดร่าง ดูเวลาและจำนวนมื้อในสมุดสายพันธุ์ และดูแนวโน้มความสามารถพิเศษในสำรวจ → บันทึก"
            ))
        guideStep(
            "gift", gameText("Look for festival clues", "ตามหาคำใบ้เทศกาล"),
            gameText(
                "On special days, check Explore → Today. Solve a clue with Feed, Play or Clean to keep the outfit. Preview scenes anytime in Explore → Festivals.",
                "วันพิเศษให้เปิดสำรวจ → วันนี้ แล้วลองให้อาหาร เล่น หรือเช็ดบ้านตามคำใบ้เพื่อเก็บชุด ดูตัวอย่างฉากได้ที่สำรวจ → เทศกาล"))
        guideStep(
            "moon.stars", gameText("Let time pass", "พักได้ตามสบาย"),
            gameText(
                "Your pet sleeps from 10 PM to 7 AM and grows even when you quit. Empty bars are safe. Use − to hide the house and the leaf menu to bring it back.",
                "น้องนอนสี่ทุ่มถึงเจ็ดโมงเช้า ปิดเกมก็ยังโตได้ แม้แถบจะหมดก็กลับมาดูแลต่อได้ กด − เพื่อเก็บบ้าน แล้วเรียกกลับจากเมนูใบไม้"))
        guideStep(
            "person.2", gameText("Start another generation when ready", "เริ่มรุ่นใหม่เมื่อพร้อม"),
            gameText(
                "You can keep an adult forever. In Family, choose Select to preview a mate. Choose “Start generation” to move a new egg into the house. Both parents stay in the tree.",
                "เลี้ยงตัวเต็มวัยต่อได้ตลอด หากพร้อมให้เปิดสายตระกูล กดเลือกคู่แล้วกดรับไข่รุ่นถัดไป ไข่จะมาอยู่ในบ้าน และพ่อแม่ยังอยู่ในผัง"))
    }
    private func guideStep(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).frame(width: 20).foregroundStyle(Color.moss).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.callout).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    @ViewBuilder private var habitat: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                let generation = number(garden.world.generation)
                Text("\(gameText("Generation", "รุ่น")) \(generation)  /  \(pet.stage(at: garden.now).title)")
                    .font(.caption.weight(.semibold)).foregroundStyle(Color.moss)
                Text(pet.adultName ?? pet.habitat.title).font(.system(size: 30, weight: .bold))
            }
            Spacer()
            Label(
                garden.night ? gameText("Bedtime", "เวลานอน") : gameText("Daytime", "กลางวัน"),
                systemImage: garden.night ? "moon.stars" : "sun.max"
            ).font(
                .callout)
        }
        Group {
            if garden.bookVisible {
                Landscape(
                    pet: pet, estate: garden.world.estate, now: garden.now, motion: garden.motion,
                    festivals: garden.festivals)
            } else {
                Color.clear
            }
        }.aspectRatio(240.0 / 106, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 12))
        HStack {
            CareBar(garden: garden)
            Spacer()
            Text(garden.response).lineLimit(2).font(.caption).foregroundStyle(Color.moss)
        }
        HStack(spacing: 14) {
            let labels = [
                gameText("Fullness", "ความอิ่ม"), gameText("Happiness", "ความสุข"), gameText("Cleanliness", "ความสะอาด"),
            ]
            ForEach(Array(zip(labels, pet.needs(at: garden.now))), id: \.0) { name, value in
                VStack(alignment: .leading) {
                    HStack {
                        Text(name)
                        Spacer()
                        Text("\(value)%").monospacedDigit()
                    }.font(.caption)
                    ProgressView(value: Double(value), total: 100).tint(Color.moss)
                }
            }
        }
        HStack {
            Text(gameText("Habitat", "ถิ่นอาศัย")).font(.headline)
            Spacer()
            ForEach(Habitat.allCases, id: \.self) { place in
                Button {
                    garden.care(.move(place))
                } label: {
                    Label(place.title, systemImage: place.icon)
                }
                .buttonStyle(GardenButton(primary: pet.habitat == place)).disabled(pet.habitat == place)
            }
        }
        HStack {
            Button {
                garden.page = .explore
            } label: {
                Label(Page.explore.title, systemImage: "globe.americas.fill")
            }
            .buttonStyle(GardenButton(primary: true))
            Text(
                pet.ailment(at: garden.now) == nil
                    ? gameText("Games, garden, visitors and expeditions", "เกม สวน แขก และการเดินทาง")
                    : gameText("Your pet needs the Cell clinic.", "พาน้องไปคลินิกเซลล์")
            )
            .font(.callout)
        }
        if let next = pet.nextStageDate(at: garden.now) {
            let remaining = duration(max(60, next.timeIntervalSince(garden.now)))
            Text(
                gameText(
                    "Next stage in \(remaining) · Habitat time and favorite food determine the adult form.",
                    "เปลี่ยนวัยใน \(remaining) · ร่างโตเต็มวัยขึ้นกับถิ่นที่อยู่นานที่สุดและอาหารที่กินบ่อย")
            ).font(.caption).foregroundStyle(Color.muted)
        } else {
            Button(gameText("Choose a mate in Family", "ไปเลือกคู่ที่สายตระกูล")) { garden.page = .family }.buttonStyle(
                GardenButton(primary: true))
        }
    }
    @ViewBuilder private var journal: some View {
        let known = Set(records.compactMap(\.form))
        HStack {
            LivePortrait(pet: pet, now: garden.now, motion: garden.motion, outfit: garden.festivals.outfit)
            header(
                gameText("Species journal", "สมุดสายพันธุ์"),
                gameText("\(known.count) of 6 adult forms discovered", "\(known.count) / 6 ร่างที่เลี้ยงจนโต"))
        }
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
            ForEach(Form.allCases, id: \.self) { form in
                let specimen = records.first { $0.form == form }
                HStack {
                    if let specimen {
                        Portrait(
                            kind: 3 + form.rawValue, genes: specimen.genes, size: 50, mark: specimen.life.mark,
                            path: specimen.life.adult ?? .wild)
                    } else {
                        Image(systemName: form.habitat.icon).frame(width: 50, height: 50).foregroundStyle(Color.muted)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(specimen == nil ? gameText("Undiscovered", "ยังไม่ค้นพบ") : form.title).font(.headline)
                        Text("\(form.habitat.title) · \(form.food.title)").font(.caption).foregroundStyle(Color.muted)
                    }
                    Spacer()
                }.padding(7).background(Color.soft, in: RoundedRectangle(cornerRadius: 9))
            }
        }
        Text(gameText("Care history", "บันทึกการเลี้ยง")).font(.title3.bold())
        Text(
            gameText(
                "The first 72 hours determine the adult form. Habitat ties favor Meadow, then Water, then Sky. Food ties favor berries.",
                "นับถิ่นและอาหารจนถึงอายุ 72 ชั่วโมง ถ้าเวลาเสมอจะเลือกทุ่งหญ้า ริมน้ำ แล้วฟากฟ้าตามลำดับ ถ้าอาหารเสมอจะเลือกเบอร์รี")
        ).font(
            .caption
        ).foregroundStyle(Color.muted)
        ForEach(Array(records.enumerated()).reversed(), id: \.element.id) { index, record in
            recordRow(record, generation: index + 1)
        }
    }
    private func header(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 28, weight: .bold))
            Text(detail).font(.callout).foregroundStyle(Color.muted)
        }
    }
    private func recordRow(_ record: Pet, generation: Int) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            let name = record.adultName ?? record.stage(at: garden.now).title
            Text("\(gameText("Generation", "รุ่น")) \(number(generation)) · \(name)").font(.headline)
            Text(
                Habitat.allCases.map { "\($0.title) \(duration(record.residence[$0, default: 0]))" }.joined(
                    separator: "   ·   ")
            ).font(.caption)
            Text(
                Food.allCases.map {
                    gameText(
                        "\($0.title) × \(record.meals[$0, default: 0])",
                        "\($0.title) \(record.meals[$0, default: 0]) มื้อ")
                }.joined(separator: "   ·   ")
                    + gameText(
                        "   ·   Play × \(record.playCount)   ·   Clean × \(record.cleanCount)",
                        "   ·   เล่น \(record.playCount)   ·   เช็ดบ้าน \(record.cleanCount)")
            ).font(.caption)
        }.padding(11).frame(maxWidth: .infinity, alignment: .leading).background(
            Color.soft, in: RoundedRectangle(cornerRadius: 9))
    }
    private func identity(_ kind: Int, _ genes: Genes, _ title: String, mark: Mark = .plain, path: PetLife.Path = .wild)
        -> some View
    {
        HStack {
            Portrait(kind: kind, genes: genes, size: 54, mark: mark, path: path)
            VStack(alignment: .leading) {
                Text(title).font(.headline)
                Text("\(genes.fur.title) · \(genes.eyes.title)").font(.caption).foregroundStyle(Color.muted)
            }
        }
    }
    @ViewBuilder private var family: some View {
        header(
            gameText("Family tree", "สายตระกูล"),
            gameText(
                "Generation \(garden.world.generation) · Color and eyes are inherited independently.",
                "รุ่นที่ \(garden.world.generation) · สีและดวงตาถ่ายทอดแยกกัน"))
        HStack {
            LivePortrait(pet: pet, now: garden.now, motion: garden.motion, outfit: garden.festivals.outfit)
            VStack(alignment: .leading) {
                Text(pet.adultName ?? pet.stage(at: garden.now).title).font(.headline)
                Text("\(pet.genes.fur.title) · \(pet.genes.eyes.title)").font(.caption)
            }
        }
        if pet.form != nil {
            Text(gameText("Choose a mate", "เลือกคู่ให้รุ่นนี้")).font(.title3.bold())
            ForEach(garden.world.availableMates(at: garden.now)) { mate in
                HStack {
                    VStack(alignment: .leading) {
                        identity(3 + mate.form.rawValue, mate.genes, mate.name, mark: mate.mark)
                        Text(
                            "\(mate.mark.title) · \(mate.affinity.title)  "
                                + (mate.matches(pet)
                                    ? gameText("♥ Close match · moonseed", "♥ เข้ากันได้ · เมล็ดจันทร์")
                                    : gameText("Garden seed", "เมล็ดพิป"))
                        ).font(.caption)
                    }
                    Spacer()
                    Button(selected == mate.id ? gameText("Selected", "เลือกแล้ว") : gameText("Select", "เลือกคู่")) {
                        selected = mate.id
                    }
                    .buttonStyle(GardenButton(primary: selected == mate.id))
                }.padding(7).background(Color.soft, in: RoundedRectangle(cornerRadius: 9))
            }
            if let mate = garden.world.partners.first(where: { $0.id == selected }) {
                Text(
                    gameText(
                        "The new egg will move into the house. You can still visit both parents in the family tree.",
                        "ไข่จะย้ายเข้าบ้านแทนตัวปัจจุบัน พ่อแม่และประวัติยังเปิดดูได้ในสายตระกูล")
                ).font(.caption)
                Button(
                    gameText(
                        "Start generation \(garden.world.generation + 1)", "รับไข่รุ่นที่ \(garden.world.generation + 1)")
                ) {
                    garden.hatch(mate)
                    selected = nil
                }.buttonStyle(GardenButton(primary: true))
            }
        } else {
            Text(
                gameText(
                    "Two potential mates will visit when your pet turns three days old.",
                    "เมื่ออายุครบ 3 วัน จะมีเพื่อนต่างถิ่นมาให้เลือกคู่")
            ).font(.callout).foregroundStyle(Color.muted)
        }
        ForEach(Array(garden.world.family.enumerated()).reversed(), id: \.element.id) { index, entry in
            Divider()
            Text(gameText("Parents of generation \(number(index + 2))", "พ่อแม่ของรุ่น \(number(index + 2))")).font(
                .title3.bold())
            HStack {
                identity(
                    3 + (entry.parent.form?.rawValue ?? 0), entry.parent.genes,
                    entry.parent.adultName ?? gameText("Parent", "พ่อแม่"), mark: entry.parent.life.mark,
                    path: entry.parent.life.adult ?? .wild)
                Image(systemName: "heart").foregroundStyle(Color.moss)
                identity(3 + entry.mate.form.rawValue, entry.mate.genes, entry.mate.name, mark: entry.mate.mark)
            }
            let pairedAt = entry.hatched.formatted(
                .dateTime.day().month().year().hour().minute().locale(
                    Locale(identifier: LanguageSettings.shared.language.rawValue)))
            Text(
                gameText(
                    "Mate from \(entry.mate.form.habitat.title) · Egg received \(pairedAt)",
                    "คู่จาก\(entry.mate.form.habitat.title) · ได้ไข่ \(pairedAt)")
            ).font(.caption).foregroundStyle(Color.muted)
            recordRow(entry.parent, generation: index + 1)
        }
    }
}
