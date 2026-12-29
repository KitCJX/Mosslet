import PetLife
import SwiftUI

extension MotionFrame {
    var stride: CGFloat {
        guard case .walk(let direction) = clip else { return 0 }
        return CGFloat(min(index, 16 - index) * 2 * direction)
    }

    // The 40-pixel sprite has its feet on row 34. Draw props in the same local grid.
    func actor(
        _ pet: Pet, at now: Date, center: CGFloat, floor: CGFloat, scale: CGFloat, sleeping: Bool,
        outfit: Occasion? = nil, sample: Bool = false, canvas: GraphicsContext
    ) {
        var c = canvas
        let kind = previousKind ?? max(sample ? 1 : 0, Art.kind(pet, at: now))
        let resting = sleeping && clip == .idle
        var pose = resting ? 2 : 0
        var lift = 0
        var shift = 0
        var flip = false
        switch clip {
        case .idle:
            if kind == 0 && !resting { shift = wave / 2 }
        case .blink: pose = 2
        case .walk(let direction):
            pose = index % 2
            lift = [0, 2, 1, 0][index % 4]
            flip = (direction == 1) == (index >= 8)
        case .play:
            lift = jump
            pose = index < 6 ? 1 : 4
        case .eat:
            pose = index > 8 ? 2 : 0
            lift = index % 4 == 2 ? 1 : 0
        case .clean:
            shift = [0, 1, 0, -1][index % 4]
            pose = index < 6 ? 5 : 2
        case .grow:
            if index < 8 { shift = index % 2 == 0 ? 1 : -1 } else { lift = [1, 5, 8, 9, 9, 7, 4, 1, 0, 0][index - 8] }
        case .party(let event, _):
            switch event {
            case .valentine, .anniversary, .earth:
                shift = [0, -2, -3, -2, 0, 2, 3, 2, 0][index / 2]
                pose = index < 5 ? 2 : 4
                lift = index < 12 ? 0 : jump / 2
            case .easter, .cat, .children:
                lift = jump
                shift = index < 9 ? -index : index - 18
                flip = index >= 9
                pose = lift > 0 ? 1 : 0
            case .songkran, .ocean:
                shift = [0, 2, 0, -2][index % 4]
                pose = index < 12 ? 5 : 4
                lift = index < 12 ? jump / 2 : jump
            case .christmas, .lunar, .mosslet, .pi:
                let step = index / 3
                lift = jump / 2
                shift = [0, -3, 0, 3, 0, 0][step]
                flip = step == 2 || step == 3
                pose = index < 12 ? index % 2 : 4
            case .newYear, .moon, .stars, .halloween:
                lift = [0, 0, 0, 0, 1, 4, 7, 9, 10, 10, 9, 8, 7, 5, 3, 1, 0, 0][index]
                pose = index < 4 ? 2 : 4
            }
        case .game(let move, let win):
            lift = win ? jump : (index < 6 && move != "slack" ? jump / 2 : 0)
            pose = win ? 4 : (lift > 0 ? 1 : 0)
        case .tend(let key):
            if key == "greet" || key == "gift" || key.hasPrefix("invite-") { pose = 4 }
            lift = index < 6 ? jump / 2 : 0
        }
        c.translateBy(x: center, y: floor)
        c.scaleBy(x: flip ? -scale : scale, y: scale)
        c.translateBy(x: CGFloat(shift - 20), y: CGFloat(-34 - lift))
        let sprite = Art.image(Art.sprite(kind, pet.genes, pose))
        let bounds = CGRect(x: 0, y: 0, width: 40, height: 40)
        // Shift the crown, ears or upper wings on whole pixel rows. Keep the feet planted.
        let twitch = clip == .idle ? wave > 0 : index % 4 == 1
        if kind != 0 && twitch {
            let seam: CGFloat = resting ? 29 : 17
            var top = c
            top.clip(
                to: SwiftUI.Path(CGRect(x: 0, y: 0, width: 40, height: seam)), style: FillStyle(antialiased: false))
            top.draw(sprite, in: bounds.offsetBy(dx: 0, dy: -1))
            var bottom = c
            bottom.clip(
                to: SwiftUI.Path(CGRect(x: 0, y: seam, width: 40, height: 40 - seam)),
                style: FillStyle(antialiased: false))
            bottom.draw(sprite, in: bounds)
        } else {
            c.draw(sprite, in: bounds)
        }
        if kind != 0 {
            plumage(
                previousKind == nil && outfit == nil ? pet.life.adult ?? .wild : .wild, pet.life.mark, x: 20,
                y: resting && twitch ? 19 : 20, unit: 1, canvas: &c)
        }

        if let outfit {
            outfit.dress(kind: kind, twitch: twitch, beat: beat, canvas: &c)
        }

        func draw(_ rows: [String], _ x: Int, _ y: Int) { pixels(rows, CGFloat(x), CGFloat(y), 1, &c) }
        let star = [".w.", "wyw", ".w."]
        if resting {
            for i in 0..<2 {
                let t = (beat + i * 3) % 6
                draw(t < 3 ? ["www", ".w.", "www"] : ["wwww", "..w.", ".w..", "wwww"], 32 + t, 10 - 3 * t)
            }
        }
        switch clip {
        case .eat(let food):
            let bite: [String]
            switch food {
            case "leaf": bite = ["....kkk", "..kggwk", ".kggwgk", "kggwggk", "kgwggk.", ".ggkk..", "kg....."]
            case "fruit": bite = ["...gg.", "..g...", "..kyk.", ".kyyyk", "kywyyk", "kyyyyk", ".koook"]
            case "moonfruit": bite = ["..gg..", ".kppk.", "kpwppk", "kpppbk", ".kbbk."]
            case "pie": bite = ["..ooo..", ".oywyo.", "koyoyok", "krrrrrk", ".koook."]
            case "soup": bite = [".w..w..", "rrrryrr", "kwwwwwk", ".kbbbk.", "..kkk.."]
            case "jam": bite = [".kkkk.", ".kwwk.", "krpprk", "krwwrk", "krrrrk", ".kkkk."]
            default: bite = ["...gg.", "..g...", ".krrk.", "krwrrk", "krrrrk", "krrrok", ".kkkk."]
            }
            if index < 9 {
                let mouth = kind == 1 ? 26 : 25
                if index % 4 < 2 { draw([".kk.", "kkkk", ".rr."], 19, mouth) }
                let cropped = Array(bite.dropFirst(index / 3 * 2))
                draw(cropped, max(21, 30 - index * 3), mouth + index % 2)
                if index > 3 { draw(["w..", "..y"], 25 + index % 3, mouth + index - 3) }
            } else {
                draw(star, 31, 23 - index)
            }
        case .play:
            let x = [4, 8, 13, 18, 23, 29, 33, 32, 29, 25, 20, 14][index]
            draw(["..kkk..", ".krrrk.", "krwrrrk", "krrrrrk", "kwwwwwk", ".kyyyk.", "..kkk.."], x, 17 - jump * 3)
        case .clean:
            for i in 0..<6 {
                let t = (index + i * 2) % 12
                let x = (i.isMultiple(of: 2) ? 3 : 32) + (i + t / 2) % 5 - 2
                draw(t < 9 ? [".bbb.", "bww.b", "bw..b", "b..wb", ".bbb."] : star, x, 29 - t * 3)
            }
        case .grow(let old):
            if old == 0 && index < 8 {
                draw(Array(["k..", ".k.", ".k.", "k..", ".k.", "..k", ".k.", "k.."].prefix(index + 1)), 19, 13)
            }
            for i in 0..<8 {
                let radius = index < 8 ? 23 - index * 2 : 9 + (index - 8) * 2
                let dx = [0, 7, 10, 7, 0, -7, -10, -7][i]
                let dy = [-10, -7, 0, 7, 10, 7, 0, -7][i]
                draw(
                    (i + index) % 3 == 0 ? ["..w..", ".wyw.", "wywyw", ".wyw.", "..w.."] : star,
                    18 + radius * dx / 10, 17 + radius * dy / 10)
            }
        case .walk:
            if index.isMultiple(of: 2) { draw([".ww.", "w..w"], 6, 31 + lift) }
        case .game(_, true), .tend:
            if index < 10 {
                draw(star, 4 + index % 3, 16 - index)
                draw(star, 35 - index % 3, 13 - index)
            }
        default: break
        }
    }
}
