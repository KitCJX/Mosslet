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
    var body: some View {
        Art.image(Art.sprite(kind, genes, 0)).resizable().frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
struct Landscape: View {
    let pet: Pet
    let now: Date
    var pose: Int = 0
    var step: Int = 0
    var body: some View {
        let night = World.sleeping(at: now)
        let background = Art.scenes[pet.habitat.rawValue + (night ? "-night" : "")]!
        let kind = Art.kind(pet, at: now)
        let sprite = Art.sprite(kind, pet.genes, pose)
        Canvas { context, size in
            EnergyAudit.shared.draws += 1
            let sx = size.width / 240
            let sy = size.height / 106
            context.draw(Art.image(background), in: CGRect(origin: .zero, size: size))
            let px = min(sx, sy)
            let x = floor(size.width * 0.5) + CGFloat(step) * px
            let floorY = floor(size.height * 0.89)
            let shadow = CGRect(x: x - 14 * px, y: floorY - 3 * px, width: 28 * px, height: 4 * px)
            context.fill(Path(ellipseIn: shadow), with: .color(.forest.opacity(0.24)))
            let scale = px * 1.4
            let lift = pose == 1 ? 2 * px : 0
            context.draw(
                Art.image(sprite),
                in: CGRect(x: x - 20 * scale, y: floorY - 34 * scale - lift, width: 40 * scale, height: 40 * scale))
            if pose == 2 {
                context.draw(
                    Text("z").font(.system(size: 7 * px, weight: .bold, design: .monospaced)).foregroundColor(.paper),
                    at: CGPoint(x: x + 21 * px, y: floorY - 37 * px))
            }
        }
        .accessibilityLabel(
            "\(pet.habitat.title) · \(pet.form?.title ?? pet.stage(at: now).title) · \(night ? "กลางคืน" : "กลางวัน")")
    }
}
