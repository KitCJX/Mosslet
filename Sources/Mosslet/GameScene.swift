import PetLife
import SwiftUI

struct GameScene: View {
    let guide: FieldGuide
    let pet: Pet
    let now: Date
    @ObservedObject var motion: SceneMotion

    var body: some View {
        let frame = motion.frame.displayed()
        let game = guide.game ?? frame.game
        let backdrop = game == "fish" ? "water" : (game == "train" ? "sky" : "meadow")
        let night = World.sleeping(at: now)
        Canvas { ctx, size in
            EnergyAudit.shared.draws += 1
            ctx.scaleBy(x: size.width / 200, y: size.height / 58)
            let scene = Art.scenes[backdrop + (night ? "-night" : "")]!
            ctx.draw(Art.image(scene), in: CGRect(x: 0, y: -30, width: 200, height: 88))
            frame.actor(
                pet, at: now, center: 46 + frame.stride / 3, floor: 48, scale: 1.1,
                sleeping: night && game == nil, outfit: frame.celebration ?? guide.festivals.outfit, canvas: ctx)
            frame.props(game, guide, canvas: &ctx)
        }.frame(maxWidth: .infinity).aspectRatio(200 / 58.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10)).accessibilityHidden(true)
    }
}

extension MotionFrame {
    static let tokens = [
        "fish": ["..bbb...b", ".bwbbb.bb", "bkbwwbbbb", ".bbbbbb.b", "...b....."],
        "dig": ["..kkk..", ".kpwpk.", "kpwpppk", ".kpppk.", "..kpk..", "...k..."],
        "jam": ["..ooo..", ".kwwwk.", "kprrrpk", "krwwwrk", "krrrrrk", ".kkkkk."],
        "train": ["..kkk", "..k.k", "..k..", "kkk..", "kkk.."],
    ]

    func props(_ game: String?, _ guide: FieldGuide, canvas: inout GraphicsContext) {
        let t = index
        let b = beat
        let star = [".w.", "wyw", ".w."]
        let fish = Self.tokens["fish"]!
        let crystal = Self.tokens["dig"]!
        func draw(_ rows: [String], _ x: Int, _ y: Int, _ unit: CGFloat = 2) {
            pixels(rows, CGFloat(x), CGFloat(y), unit, &canvas)
        }
        switch game {
        case "fish":
            let reel = clip == .game("reel", won: won)
            let pulls = won ? 3 : guide.progress.filter { $0 > 0 }.count
            let x = 162 - 24 * pulls + (reel && pulls > 0 ? max(0, 24 - 4 * t) : wave)
            let y = won ? 42 - min(20, t * 4) : 43 - wave
            let tip = CGPoint(x: 83 - (reel ? jump : 0), y: 11 - (reel ? jump : 0))
            var rod = SwiftUI.Path()
            rod.move(to: CGPoint(x: 57, y: 39))
            rod.addLine(to: tip)
            canvas.stroke(rod, with: .color(.forest), lineWidth: 2)
            var line = SwiftUI.Path()
            line.move(to: tip)
            line.addQuadCurve(to: CGPoint(x: x + 5, y: y), control: CGPoint(x: 100, y: 35 - guide.tension * 4))
            canvas.stroke(line, with: .color(.paper), lineWidth: 1)
            draw(["..k....", "..r....", ".rrr...", "wwwww..", "..b...."], x, y - 8)
            draw(fish, x + 4, y + 2)
            if b.isMultiple(of: 2) { draw([".bb", "bb."], x + 19, y + 5) }
            if reel && t < 7 {
                draw(["w...w", "..w.."], x - 9, 43 - jump)
                draw(["w...w", "..w.."], x + 19, 43 - jump)
            }
        case "dig":
            let jab = t < 6 ? jump : 0
            draw(
                ["..kkk", "..k.k", "..kkk", "...o.", "...o.", "...o.", "...o.", "..bbb", "..bwb", "...b."], 94, 21 + jab
            )
            if t > 1 && t < 9 {
                draw(["o..y", "..o."], 94 - t, 37 - jump)
                draw(["o...o", ".y..."], 102 + t, 36 - jump)
            }
            draw(
                ["....k....", "...kyk...", "..kyyyk..", ".kywwwyk.", "koyyyyyok"], 122, 18 - (won ? min(t * 2, 10) : 0),
                3)
            if won { draw(crystal, 129, 28 - min(t * 2, 14)) }
            draw(["kkkkkkkkk", "kowoyowok", "koooyoook", "kkkkkkkkk"], 122, 33, 3)
            draw(star, 146 + wave, 17 - wave)
        case "jam":
            let flame = b % 2 == 0 ? "...ryrryr..." : "...yryryr..."
            draw(
                [
                    "..kkkkkkkk..", ".krprrprrpk.", "kkwwwwwwwwkk", ".kbbbbbbbbk.", "..kbbbbbbk..",
                    "...kkkkkk...", flame, "..ooyyyooo..",
                ], 113, 24, 3)
            let stir = clip == .game("stir", won: won)
            draw(["..oo", "..oo", ".oo.", ".oo.", "oo..", "oo.."], 133 + (stir ? (t % 6 - 3) * 2 : wave), 15)
            for i in 0..<3 {
                let steam = (b + i * 2 + t) % 6
                draw([".w", "w.", ".w"], 119 + i * 8 + steam % 2, 18 - steam * 3)
            }
            if clip == .game("stoke", won: won) { draw([".r.r.", "ryryr", ".yyy."], 124, 42 - jump / 2, 3) }
            if clip == .game("cool", won: won) { draw(["wwww", "...w", ".www"], 158 - t, 24 - wave) }
        case "train":
            for i in 0..<3 {
                let hit = clip == .game("note\(i+1)", won: won)
                let hint = echoNote(guide.pattern) == i + 1
                let pulse = hit || hint
                let color = pulse ? "w" : ["r", "y", "b"][i]
                let note = ["..kkk..", ".k###k.", "k#w###k", "k#####k", ".k###k.", "..kkk.."].map {
                    $0.replacingOccurrences(of: "#", with: color)
                }
                let x = 95 + i * 29
                draw(note, x, 27 - (hit ? jump : (hint ? 4 : 0)), 3)
                if pulse { draw(Self.tokens["train"]!, x + 7, 10 - (hit ? jump : 0)) }
            }
        default:
            draw(fish, 83, 25 + wave)
            draw(crystal, 109, 23 - wave)
            draw(Self.tokens["jam"]!, 132, 23 + wave)
            draw(Self.tokens["train"]!, 155, 22 - wave, 3)
        }
        if won {
            for i in 0..<5 { draw(star, 80 + i * 22, 36 - (t * 3 + i * 12) % 34) }
        }
    }
}
