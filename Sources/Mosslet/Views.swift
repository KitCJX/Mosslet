import PetLife
import SwiftUI

enum Page: String, CaseIterable {
    case habitat = "บ้าน"
    case journal = "สมุดสายพันธุ์"
    case family = "สายตระกูล"
}
private func number(_ n: Int) -> String { String(format: "%02d", n) }
private func duration(_ seconds: TimeInterval) -> String {
    let minutes = max(0, Int(seconds / 60))
    return minutes < 60 ? "\(minutes) นาที" : "\(minutes/60) ชม. \(minutes%60) นาที"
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
                Button("กลับ") { food = false }.buttonStyle(GardenButton())
            } else {
                let egg = garden.pet.stage(at: garden.now) == .egg
                Button {
                    food = true
                } label: {
                    Label("อาหาร", systemImage: "carrot")
                }
                .buttonStyle(GardenButton(primary: !egg)).disabled(egg).opacity(egg ? 0.55 : 1)
                .help(egg ? "ให้อาหารได้หลังไข่ฟัก" : "เลือกอาหาร")
                Button {
                    garden.care(.play)
                } label: {
                    Label("เล่น", systemImage: "heart")
                }.buttonStyle(GardenButton())
                Button {
                    garden.care(.clean)
                } label: {
                    Label("เช็ดบ้าน", systemImage: "sparkles")
                }.buttonStyle(GardenButton())
            }
        }
        .onChange(of: garden.world.pet.id) { food = false }
    }
}
struct HomeView: View {
    @ObservedObject var garden: Garden
    let book: () -> Void
    let hide: () -> Void
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "leaf.fill").font(.system(size: 11)).foregroundStyle(Color.moss)
                Text("Mosslet").font(.system(size: 15, weight: .bold, design: .serif))
                Spacer()
                Text("รุ่น \(number(garden.world.generation))").font(.system(size: 10, weight: .medium)).foregroundStyle(
                    Color.muted)
                Button(action: book) { Image(systemName: "book") }.help("เปิดสมุดและบ้านใหญ่").accessibilityLabel(
                    "เปิดบ้านใหญ่")
                Button(action: hide) { Image(systemName: "minus") }.help("เก็บบ้านไว้ที่เมนูบาร์").accessibilityLabel("เก็บบ้าน")
            }.buttonStyle(.plain).padding(.horizontal, 11).frame(height: 29)
                .overlay(alignment: .leading) {
                    DragHandle().frame(width: 132, height: 29).accessibilityHidden(true).help("ลากเพื่อย้ายบ้าน")
                }
            ZStack(alignment: .bottomLeading) {
                if garden.homeVisible {
                    Landscape(pet: garden.pet, now: garden.now, pose: garden.phase, step: garden.step)
                } else {
                    Color.clear
                }
                if !garden.response.isEmpty || garden.pet.stage(at: garden.now) == .egg {
                    Text(garden.response.isEmpty ? "ไข่กำลังฟัก · ภายใน 1 นาที" : garden.response)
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
                    Button(page.rawValue) {
                        garden.page = page
                        selected = nil
                    }
                    .buttonStyle(GardenButton(primary: garden.page == page))
                }
            }.padding(.horizontal, 22).frame(height: 58)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch garden.page {
                    case .habitat: habitat
                    case .journal: journal
                    case .family: family
                    }
                }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
            }
        }.frame(minWidth: 555, minHeight: 500).foregroundStyle(Color.forest)
            .background(Color.paper).preferredColorScheme(.light)
            .alert(
                "บันทึกเกมไม่ได้",
                isPresented: Binding(get: { garden.problem != nil }, set: { if !$0 { garden.problem = nil } })
            ) {
                Button("ตกลง") { garden.problem = nil }
            } message: {
                Text(garden.problem ?? "")
            }
    }
    @ViewBuilder private var habitat: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("รุ่น \(number(garden.world.generation))  /  \(pet.stage(at: garden.now).title)").font(
                    .caption.weight(.semibold)
                ).foregroundStyle(Color.moss)
                Text(pet.form?.title ?? pet.habitat.title).font(.system(size: 30, weight: .bold))
            }
            Spacer()
            Label(garden.night ? "เวลานอน" : "กลางวัน", systemImage: garden.night ? "moon.stars" : "sun.max").font(
                .callout)
        }
        Group {
            if garden.bookVisible {
                Landscape(pet: pet, now: garden.now, pose: garden.night ? 2 : 0)
            } else {
                Color.clear
            }
        }.aspectRatio(240.0 / 106, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 12))
        HStack {
            CareBar(garden: garden)
            Spacer()
            Text(garden.response).font(.caption).foregroundStyle(Color.moss)
        }
        HStack(spacing: 14) {
            ForEach(Array(zip(["ความอิ่ม", "ความสุข", "ความสะอาด"], pet.needs(at: garden.now))), id: \.0) { name, value in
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
            Text("ถิ่นอาศัย").font(.headline)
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
        if let next = pet.nextStageDate(at: garden.now) {
            Text(
                "เปลี่ยนวัยใน \(duration(max(60,next.timeIntervalSince(garden.now)))) · ร่างโตเต็มวัยขึ้นกับถิ่นที่อยู่นานที่สุดและอาหารที่กินบ่อย"
            ).font(.caption).foregroundStyle(Color.muted)
        } else {
            Button("ไปเลือกคู่ที่สายตระกูล") { garden.page = .family }.buttonStyle(GardenButton(primary: true))
        }
    }
    @ViewBuilder private var journal: some View {
        let known = Set(records.compactMap(\.form))
        header("สมุดสายพันธุ์", "\(known.count) / 6 ร่างที่เลี้ยงจนโต")
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
            ForEach(Form.allCases, id: \.self) { form in
                let specimen = records.first { $0.form == form }
                HStack {
                    if let specimen {
                        Portrait(kind: 3 + form.rawValue, genes: specimen.genes, size: 50)
                    } else {
                        Image(systemName: form.habitat.icon).frame(width: 50, height: 50).foregroundStyle(Color.muted)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(specimen == nil ? "ยังไม่ค้นพบ" : form.title).font(.headline)
                        Text("\(form.habitat.title) · \(form.food.title)").font(.caption).foregroundStyle(Color.muted)
                    }
                    Spacer()
                }.padding(7).background(Color.soft, in: RoundedRectangle(cornerRadius: 9))
            }
        }
        Text("บันทึกการเลี้ยง").font(.title3.bold())
        Text("นับถิ่นและอาหารจนถึงอายุ 72 ชั่วโมง ถ้าเวลาเสมอจะเลือกทุ่งหญ้า ริมน้ำ แล้วฟากฟ้าตามลำดับ ถ้าอาหารเสมอจะเลือกเบอร์รี").font(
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
            Text("รุ่น \(number(generation)) · \(record.form?.title ?? record.stage(at: garden.now).title)").font(
                .headline)
            Text(
                Habitat.allCases.map { "\($0.title) \(duration(record.residence[$0, default: 0]))" }.joined(
                    separator: "   ·   ")
            ).font(.caption)
            Text(
                Food.allCases.map { "\($0.title) \(record.meals[$0, default: 0]) มื้อ" }.joined(separator: "   ·   ")
                    + "   ·   เล่น \(record.playCount)   ·   เช็ดบ้าน \(record.cleanCount)"
            ).font(.caption)
        }.padding(11).frame(maxWidth: .infinity, alignment: .leading).background(
            Color.soft, in: RoundedRectangle(cornerRadius: 9))
    }
    private func identity(_ kind: Int, _ genes: Genes, _ title: String) -> some View {
        HStack {
            Portrait(kind: kind, genes: genes, size: 54)
            VStack(alignment: .leading) {
                Text(title).font(.headline)
                Text("\(genes.fur.title) · \(genes.eyes.title)").font(.caption).foregroundStyle(Color.muted)
            }
        }
    }
    @ViewBuilder private var family: some View {
        header("สายตระกูล", "รุ่นที่ \(garden.world.generation) · สีและดวงตาถ่ายทอดแยกกัน")
        identity(Art.kind(pet, at: garden.now), pet.genes, pet.form?.title ?? pet.stage(at: garden.now).title)
        if pet.form != nil {
            Text("เลือกคู่ให้รุ่นนี้").font(.title3.bold())
            ForEach(garden.world.availableMates(at: garden.now)) { mate in
                HStack {
                    identity(3 + mate.form.rawValue, mate.genes, mate.name)
                    Spacer()
                    Button(selected == mate.id ? "เลือกแล้ว" : "เลือกคู่") { selected = mate.id }
                        .buttonStyle(GardenButton(primary: selected == mate.id))
                }.padding(7).background(Color.soft, in: RoundedRectangle(cornerRadius: 9))
            }
            if let mate = garden.world.partners.first(where: { $0.id == selected }) {
                Text("ไข่จะย้ายเข้าบ้านแทนตัวปัจจุบัน พ่อแม่และประวัติยังเปิดดูได้ในสายตระกูล").font(.caption)
                Button("รับไข่รุ่นที่ \(garden.world.generation+1)") {
                    garden.hatch(mate)
                    selected = nil
                }.buttonStyle(GardenButton(primary: true))
            }
        } else {
            Text("เมื่ออายุครบ 3 วัน จะมีเพื่อนต่างถิ่นมาให้เลือกคู่").font(.callout).foregroundStyle(Color.muted)
        }
        ForEach(Array(garden.world.family.enumerated()).reversed(), id: \.element.id) { index, entry in
            Divider()
            Text("พ่อแม่ของรุ่น \(number(index+2))").font(.title3.bold())
            HStack {
                identity(3 + (entry.parent.form?.rawValue ?? 0), entry.parent.genes, entry.parent.form?.title ?? "พ่อแม่")
                Image(systemName: "heart").foregroundStyle(Color.moss)
                identity(3 + entry.mate.form.rawValue, entry.mate.genes, entry.mate.name)
            }
            Text(
                "คู่จาก\(entry.mate.form.habitat.title) · ได้ไข่ \(entry.hatched.formatted(date: .abbreviated,time: .shortened))"
            ).font(.caption).foregroundStyle(Color.muted)
            recordRow(entry.parent, generation: index + 1)
        }
    }
}
