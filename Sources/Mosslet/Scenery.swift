import PetLife
import SwiftUI

// Palette and grid shared by the small house and journal portraits.
private let palette: [Character: Color] = [
    "k": .forest, "o": Color(hex: 0xb77647), "w": Color(hex: 0xfff4ce), "y": Color(hex: 0xffcb54),
    "u": Color(hex: 0xf4fffd), "c": Color(hex: 0x8fe6ed), "i": Color(hex: 0x385582),
    "h": Color(hex: 0xffadc1), "a": Color(hex: 0xff984e), "l": Color(hex: 0xbce479),
    "d": Color(hex: 0xa0394a), "v": Color(hex: 0x624374), "t": Color(hex: 0x38756a),
    "r": Color(hex: 0xe27567), "b": Color(hex: 0x61babb), "g": Color(hex: 0x6ca753), "p": Color(hex: 0xab8ada),
]
func pixels(_ rows: [String], _ x: CGFloat, _ y: CGFloat, _ unit: CGFloat, _ canvas: inout GraphicsContext) {
    for (j, row) in rows.enumerated() {
        for (i, key) in row.enumerated() {
            if let color = palette[key] {
                canvas.fill(
                    SwiftUI.Path(CGRect(x: x + CGFloat(i) * unit, y: y + CGFloat(j) * unit, width: unit, height: unit)),
                    with: .color(color), style: FillStyle(antialiased: false))
            }
        }
    }
}

func plumage(_ path: PetLife.Path, _ mark: Mark, x: CGFloat, y: CGFloat, unit: CGFloat, canvas: inout GraphicsContext) {
    let badge: [String]
    switch path {
    case .wild: badge = []
    case .bloom: badge = ["...rr...", "..rwwr..", "rrwyywrr", "rrwyywrr", "..rwwr..", ".ggrrgg.", "..gggg.."]
    case .tide: badge = ["......bb", ".....bwb", "....bwbb", "...bwbb.", "..bwb...", "..bb...."]
    case .ember: badge = ["....r...", "...rr...", ".r.ryr..", ".rryyr..", ".rywwyr.", "..ryyr..", "...rr..."]
    case .comet: badge = ["......ww", "....wwy.", "...wyy..", ".wwyy...", "wyyw....", "wyyw....", ".ww....."]
    case .echo: badge = [".kkkkkk.", "k.bbbb.k", "k......k", "r......r", "r......r", "r......r"]
    case .prism: badge = ["..kkkk..", ".kpwwpk.", "kppwwppk", ".kppppk.", "..kppk..", "...kk..."]
    case .hearth: badge = [".rr..rr.", "rwwrrwrr", "rwrrrrrr", ".rrrrrr.", "..rrrr..", "...rr..."]
    case .lunar: badge = ["..yyyy..", ".yy.....", "yy....w.", "yw...www", "yy....w.", ".yyyyy..", "..yyy..."]
    }
    if !badge.isEmpty {
        pixels(badge, x - 4 * unit, y - 12 * unit, unit, &canvas)
        pixels([".w", "www", ".w"], x + 13 * unit, y - 7 * unit, unit, &canvas)
        pixels([".y", "yyy", ".y"], x - 16 * unit, y + 2 * unit, unit, &canvas)
    }
    let lines: [String]
    switch mark {
    case .plain: return
    case .stripe: lines = ["kk.kk", "kk.kk", "k...k"]
    case .freckles: lines = ["k.k...k.k", ".k.....k."]
    case .heart: lines = ["r.r", "rrr", ".r."]
    }
    pixels(lines, x - CGFloat(lines[0].count / 2) * unit, y - 3 * unit, unit, &canvas)
}

func sceneDetails(_ land: Estate, pet: Pet, now: Date, frame: MotionFrame, canvas: inout GraphicsContext) {
    let beat = frame.beat
    let t = frame.index
    let sway = frame.wave
    let night = World.sleeping(at: now)
    let star = [".w.", "wyw", ".w."]
    func draw(_ rows: [String], _ x: Int, _ y: Int, _ size: CGFloat = 2) {
        pixels(rows, CGFloat(x), CGFloat(y), size, &canvas)
    }
    func fruit(_ kind: String, _ x: Int, _ y: Int) {
        draw(kind == "fruit" ? [".yy..yy.", "oyywoyyw", ".oo..oo."] : [".pp..pp.", "bpwpbpwp", ".bb..bb."], x, y)
    }

    let weather = World.sky(at: now)
    for i in 0..<12 {
        let x = (i * 47 + 10) % 232
        let y = (i * 23 + 5) % 49
        switch weather {
        case "rain":
            let fall = (y + beat * 7) % 60
            draw(["..w", ".b.", "b.."], x + 4 - fall / 5, fall, 1)
        case "wind" where i < 5:
            draw((beat + i) % 2 == 0 ? ["..gg", "ggg."] : ["yy.", ".yy"], (x + 5 * beat) % 234, y + sway)
        case "mist" where i < 4:
            draw([".....wwwwww...", "wwwwwwwwwwwww"], (x + beat * 2) % 224, 30 + y / 2, 1)
        default:
            if (night || weather == "stars") && (i + beat) % 4 < 2 {
                draw(star, x, y, (i + beat) % 4 == 1 ? 1 : 2)
            } else if !night && weather == "sun" && (beat + i) % 7 == 0 {
                draw(star, x, y + 7, 1)
            }
        }
        if pet.habitat == .water && i % 2 == 0 {
            draw(["www..ww"], x + sway, 67 + y % 13, 1)
        }
    }
    switch land.decor[pet.habitat.rawValue] {
    case "lamp":
        draw(
            [
                "...kk...", "..kook..", ".kkkkkk.", ".kywwyk.", ".kwyywk.", ".kywwyk.", ".kkkkkk.", "...oo...",
                "...oo...", "...oo...", "...oo...", "..kkkk..",
            ], 29, 69)
        draw(["y...w....y", "...y..w..."], 24 + sway, 60 - beat % 3)
        if beat.isMultiple(of: 2) { draw(["ww", "wy"], 35, 77) }
    case "bench":
        draw(
            [
                "kooooooooook", "kwwwwwwwwwwk", "kooooooooook", "k..........k", "oooooooooooo", "kkkkkkkkkkkk",
                ".ok......ko.", ".ok......ko.",
            ], 24, 77)
        draw([".rr.rr", "rrrrrr", ".rrrr.", "..rr.."], 33 + sway, 68 - sway, 1)
    case "mill":
        draw(
            ["...kok...", "..kwook..", "..koowk..", "..koowk..", ".koowook.", ".koowook.", ".kokkkok.", "kkkkkkkkk"],
            29, 77)
        let blades = [
            [
                "...ww....", "...ww....", "....w....", "....k..ww", "wwwkykwww", "ww..k....", "....w....", "....ww...",
                "....ww...",
            ],
            [
                ".....ww..", ".....ww..", ".....w...", "ww..k....", ".wwkykww.", "....k..ww", "...w.....", "..ww.....",
                "..ww.....",
            ],
            [
                ".......w.", ".w....ww.", ".ww..w...", "...kkk...", "...kyk...", "...kkk...", "...w..ww.", ".ww....w.",
                ".w.......",
            ],
            [
                "...w.....", "...ww....", "w...w....", "ww..k....", ".wwkykww.", "....k..ww", "....w...w", "....ww...",
                ".....w...",
            ],
        ]
        draw(blades[beat % 4], 29, 67)
    default: break
    }
    if let plot = land.plot {
        draw(["..koook..", ".koooook."], 182, 90)
        let growing = frame.clip == .tend("plant") || frame.clip == .tend("plant-moon")
        let height = growing ? min(5, t / 2) : 5
        draw(
            Array(["...gg..gg", "....gggg.", ".....g...", "..gg.g...", "...ggg..."].prefix(height)), 182 + sway / 2,
            90 - 2 * height)
        if frame.clip == .tend("water") {
            for i in 0..<4 {
                draw([".b", "bw"], 182 + 5 * i, 58 + (t * 3 + i * 7) % 29)
            }
        }
        if plot.ready <= now { fruit(plot.kind, 187 + sway / 2, 77) }
    } else if case .tend(let crop) = frame.clip, crop == "fruit" || crop == "moonfruit" {
        fruit(crop, 187 - t * 4, 77 - 3 * frame.jump - t)
    }
    if let nest = land.nest {
        draw(["..kk..", ".kwwk.", "kwppwk", "kpwwpk", ".kkkk."], 211 + sway / 2, 83)
        if nest.ready <= now { draw(star, 216, 73 - sway) }
    }
    if let game = frame.game, let token = MotionFrame.tokens[game] {
        draw(token, 111, 28 - frame.jump)
    }
    if let name = land.visit(at: now) {
        let i = ["Pip", "Nori", "Sol", "Fenn"].firstIndex(of: name) ?? 0
        let arriving = frame.clip == .tend("invite-" + name.lowercased())
        let offset = arriving ? (11 - t) * 5 : 0
        let step = arriving ? t % 2 : (!night && (beat + i) % 6 == 0 ? 1 : 0)
        let pose = arriving && t > 7 ? 4 : (night && !arriving || (beat + i) % 9 == 5 ? 2 : step)
        canvas.draw(
            Art.image(Art.sprite(3 + i, Genes(Fur.allCases[i], .round), pose)),
            in: CGRect(
                x: 54 - offset + (night ? 0 : sway), y: 56 - (arriving ? frame.jump : step), width: 42, height: 42))
    }
    if let pal = land.companion {
        let flap = beat.isMultiple(of: 2)
        let icon: [String]
        switch pal {
        case "puff": icon = [".wwww.", "wwwwwb", flap ? "wkwkwb" : "wwwwwb", ".bbbb."]
        case "minnow": icon = ["..bb..b", flap ? ".bkwbbk" : ".bkwbb.", "bbwwwbb", "..bb..b"]
        default:
            icon =
                flap
                ? [".w..w.", "wwkkww", ".kyyk.", ".kyyk.", "..kk.."]
                : ["......", "..kk..", "wkyykw", "wkwwkw", "..kk.."]
        }
        let hatching = frame.clip == .tend("hatch")
        let x = hatching ? 211 - t * 5 : 154 + sway * 2
        let y = hatching ? 83 - t * 3 - frame.jump : 52 + (beat % 5) - 2
        draw(icon, x, y)
        if hatching || pal == "glowbug" && flap { draw(star, x + 12, y - 4, 1) }
    }
    if let trip = land.trip {
        draw(["..r....", "..rrr..", beat % 2 == 0 ? "..rrrrr" : "..rr.r.", "..k....", "..k....", ".kkk..."], 203, 59)
        if trip.ready <= now { draw(star, 212, 51 - sway) }
    }
    if pet.ailment(at: now) != nil {
        draw(["..ww..", "..ww..", "wwwwww", "wwwwww", "..ww..", "..ww.."], 84, 44 + sway)
    }
}
