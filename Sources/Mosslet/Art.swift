import PetLife
import SwiftUI

extension Habitat {
    var icon: String {
        switch self {
        case .meadow: "leaf"
        case .water: "water.waves"
        case .sky: "cloud"
        }
    }
}

extension Color {
    init(hex: Int) {
        self.init(
            .sRGB, red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255, opacity: 1)
    }
    static let paper = Color(hex: 0xf8f6eb), forest = Color(hex: 0x213f36), moss = Color(hex: 0x496b51)
    static let soft = Color(hex: 0xe9ecdc), edge = Color(hex: 0xd3d8c6), muted = Color(hex: 0x566957)
}
enum Art {
    static func load(_ name: String) -> CGImage {
        let url = Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Art")!
        let source = CGImageSourceCreateWithURL(url as CFURL, nil)!
        return CGImageSourceCreateImageAtIndex(source, 0, nil)!
    }
    static let atlas = load("pets")
    static let scenes = Dictionary(
        uniqueKeysWithValues: Habitat.allCases.flatMap { h in
            ["", "-night"].map {
                let key = h.rawValue + $0
                return (key, load(key))
            }
        })
    static func kind(_ pet: Pet, at time: Date) -> Int {
        pet.form.map { 3 + $0.rawValue } ?? min(2, pet.stage(at: time).rawValue)
    }
    private static let sprites = NSCache<NSNumber, CGImage>()
    static func sprite(_ kind: Int, _ genes: Genes, _ pose: Int) -> CGImage {
        let row = (kind * 4 + genes.fur.rawValue) * 3 + genes.eyes.rawValue
        let key = NSNumber(value: row * 6 + pose)
        if let image = sprites.object(forKey: key) { return image }
        let image = atlas.cropping(to: CGRect(x: pose * 40, y: row * 40, width: 40, height: 40))!
        sprites.setObject(image, forKey: key)
        return image
    }
    static func image(_ cg: CGImage) -> Image { Image(decorative: cg, scale: 1).interpolation(.none) }
}
struct Portrait: View {
    var kind: Int
    var genes: Genes
    var size: CGFloat = 60
    var mark: Mark = .plain
    var path: PetLife.Path = .wild
    var body: some View {
        Art.image(Art.sprite(kind, genes, 0)).resizable().frame(width: size, height: size)
            .overlay {
                if kind != 0 {
                    Canvas { canvas, size in
                        plumage(
                            path, mark, x: size.width / 2, y: size.height / 2, unit: size.width / 40, canvas: &canvas)
                    }
                }
            }.accessibilityHidden(true)
    }
}
struct Landscape: View {
    let pet: Pet
    let estate: Estate
    let now: Date
    @ObservedObject var motion: SceneMotion
    var festivals: FestivalDay? = nil
    var preview: Occasion? = nil

    var body: some View {
        let night = World.sleeping(at: now)
        let frame = motion.frame.displayed(preview: preview)
        let special = frame.celebration ?? preview ?? festivals?.scene
        let costume = frame.celebration ?? preview ?? festivals?.outfit
        Canvas { context, size in
            EnergyAudit.shared.draws += 1
            context.scaleBy(x: size.width / 240, y: size.height / 106)
            let background = Art.scenes[pet.habitat.rawValue + (night ? "-night" : "")]!
            context.draw(Art.image(background), in: CGRect(x: 0, y: 0, width: 240, height: 106))
            special?.decorate(frame, night: night, canvas: &context)
            sceneDetails(estate, pet: pet, now: now, frame: frame, canvas: &context)
            let x = 120 + frame.stride
            let shadow = CGRect(x: x - 14, y: 91, width: 28, height: 4)
            context.fill(SwiftUI.Path(ellipseIn: shadow), with: .color(.forest.opacity(0.24)))
            frame.actor(
                pet, at: now, center: x, floor: 94, scale: 1.4, sleeping: night && preview == nil, outfit: costume,
                sample: preview != nil, canvas: context)
        }
        .accessibilityValue([special?.title, costume?.costume].compactMap { $0 }.joined(separator: " · "))
        .accessibilityLabel(
            "\(pet.habitat.title) · \(pet.form?.title ?? pet.stage(at: now).title) · \(night ? gameText("Night", "กลางคืน") : gameText("Daytime", "กลางวัน"))"
        )
    }
}

struct LivePortrait: View {
    let pet: Pet
    let now: Date
    @ObservedObject var motion: SceneMotion
    var size: CGFloat = 60
    var outfit: Occasion? = nil

    var body: some View {
        let frame = motion.frame.displayed()
        Canvas { context, size in
            let pixel = size.width / 52
            frame.actor(
                pet, at: now, center: size.width / 2 + frame.stride / 6 * pixel, floor: 46 * pixel,
                scale: pixel, sleeping: World.sleeping(at: now), outfit: frame.celebration ?? outfit, canvas: context)
        }.frame(width: size, height: size).accessibilityHidden(true)
    }
}
