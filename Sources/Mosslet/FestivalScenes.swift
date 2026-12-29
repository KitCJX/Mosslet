import PetLife
import SwiftUI

extension Occasion {
    func decorate(_ frame: MotionFrame, night: Bool, canvas: inout GraphicsContext) {
        let party = frame.celebration == self
        let beat = party ? frame.index : frame.beat
        let sway = frame.wave
        func draw(_ rows: [String], _ x: Int, _ y: Int, _ size: CGFloat = 2) {
            pixels(rows, CGFloat(x), CGFloat(y), size, &canvas)
        }
        func rect(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ hex: Int, _ opacity: Double = 1) {
            canvas.fill(
                SwiftUI.Path(CGRect(x: x, y: y, width: width, height: height)),
                with: .color(Color(hex: hex).opacity(opacity)), style: FillStyle(antialiased: false))
        }
        func sky(_ hex: Int, strength: Double = 0.36) {
            rect(0, 0, 240, 106, hex, night ? strength * 0.5 : strength)
        }
        let twinkle = [".w.", "wyw", ".w."]
        let star = ["..y..", "yywyy", ".ywy.", ".y.y."]
        let heart = [".rr.rr.", "rhhrrrr", "rhrrrrr", ".rrrrr.", "..drd..", "...d..."]
        let blossom = ["..uu..", ".uuuuu", "uuyyuu", "uuyyuu", ".uuuu.", "..uu.."]
        let egg = ["..kk..", ".kwwk.", "kwhhhk", "kppypk", "kwwwwk", "kcbcbk", ".kkkk."]
        let lantern = [
            "...kkk...", ".kdyyydk.", "kdrarardk", "kryryryrk", "kryryryrk", "kdrarardk", ".kdrrrdk.", "...kkk...",
            "....y....", "...yry...",
        ]
        func pennants() {
            let flags = [
                ["rrrrr", ".rrr.", "..r.."], ["yyyyy", ".yyy.", "..y.."], ["ccccc", ".ccc.", "..c.."],
                ["ppppp", ".ppp.", "..p.."],
            ]
            for i in 0..<15 {
                let y = 3 + (4 - abs(i % 7 - 3)) * 2
                rect(i * 16, y, 16, 1, 0x375345)
                draw(flags[i % 4], i * 16 + 3, y + 1 + (i + beat) % 2)
            }
        }
        func burst(_ x: Int, _ y: Int, _ offset: Int, _ color: String) {
            let t = (beat + offset) % 9
            let r = 4 + 2 * t
            if t < 5 { draw(twinkle, x - 3, y - 3) }
            for (dx, dy) in [(0, 10), (7, 7), (10, 0), (7, -7), (0, -10), (-7, -7), (-10, 0), (-7, 7)] {
                draw(t < 6 ? [color + color, color + "w"] : ["w"], x + dx * r / 10, y + dy * r / 10 + t / 3, 1.5)
            }
        }
        func drift(_ rows: [String], count: Int, rising: Bool = false) {
            for i in 0..<count {
                let phase = (beat * (party ? 5 : 2) + i * 17) % 68
                draw(rows, (i * 53 + 15) % 226 + sway, rising ? 66 - phase : phase, i % 3 == 0 ? 1.5 : 1)
            }
        }

        let token: [String]
        switch self {
        case .newYear:
            sky(0x243561, strength: 0.62)
            for i in 0..<16 {
                let y = 56 + i * 11 % 16
                rect(i * 15, y, 15, 80 - y, 0x34476c, 0.85)
                for j in 0..<3 where (i + j + beat / 3) % 4 != 0 { rect(i * 15 + 3 + j * 4, y + 4, 2, 3, 0xffdc82) }
            }
            burst(48, 30, 0, "h")
            burst(184, 30, 4, "y")
            burst(112, 23, 7, "c")
            draw(
                [
                    "...yyyyy...", ".yywwwwwyy.", ".ywwwiwwwy.", "ywwwwiwwwwy", "ywwwwiwwwwy", "ywwwwiiwwwy",
                    "ywwwwwwwwwy", "ywwwwwwwwwy", ".ywwwwwwwy.", ".yywwwwwyy.", "...yyyyy...",
                ], 12, 34)
            draw(beat % 4 < 2 ? ["..i.", ".i..", "i..."] : ["i..", "i..", "i.."], 22, 40)
            token = star
        case .children:
            pennants()
            for i in 0..<4 {
                let x = [23, 64, 175, 216][i]
                let y = 24 + i % 2 * 11 + sway
                rect(x + 6, y + 15, 1, 21, 0xfff0c5)
                draw(
                    i % 2 == 0
                        ? [".rrr.", "rhrrr", "rrrrr", "rrrrr", ".rdr.", "..r.."]
                        : [".bbb.", "bcubb", "bcbbb", "bbbbb", ".bbb.", "..b.."], x, y, 3)
            }
            token = ["y..", ".y.", "..r"]
        case .lunar:
            sky(0xd04c33, strength: 0.23)
            for i in 0..<6 {
                let x = 10 + i * 40
                let length = 7 + (i % 3) * 7
                rect(x + 9, 0, 1, length, 0x95333c)
                draw(lantern, x + sway / 2, length)
            }
            draw(
                ["yyyyyyyyy", "yrrrrrrry", "yrrryrrry", "yrryyyrry", "yrrryrrry", "yrrrrrrry", "yyyyyyyyy"], 187,
                49 + sway)
            token = [".yyy.", "ywowy", ".yyy."]
        case .valentine:
            sky(0xffaabc)
            drift(heart, count: 8, rising: true)
            draw(
                [
                    "kkkkkkkkkkkkkk", "kuuuuuuuuuuuuk", "khwwwwwwwwwwhk", "kwhwwwwwwwwhwk", "kwwhwwwwwwhwwk",
                    "kwwwhwwwwhwwwk", "kwwwwhhhhwwwwk", "kwwwwwwwwwwwwk", "kkkkkkkkkkkkkk",
                ], 18, 35, 3)
            draw(heart, 32, 44, 2)
            draw(heart, 181, 21 + sway, 4)
            draw(heart, 208, 35 - sway, 2)
            token = heart
        case .pi:
            sky(0xffb560)
            draw(
                [
                    ".kkkkkkkkkkk", "kkwwwwwwwwwk", "..ww....ww..", "..ww....ww..", "..ww....ww..",
                    "..ww....ww..", ".ww.....ww..", "ww......www.",
                ], 28, 22 + sway, 3)
            draw(
                [
                    "...ooooooo...", ".ooyyoyyyoo..", "oyoyyyoyyyoyo", "oyyoyyyoyyyyo", "oyyyoyyyoyyyo",
                    "odddddddddddo",
                    ".oyyyyyyyyyo.", "..ooooooooo..",
                ], 177, 40, 3)
            for i in 0..<3 { draw([".w", "w.", ".w"], 183 + 10 * i, 26 + (i + beat) % 4) }
            token = ["ooo", "ywy", "odo"]
        case .easter:
            sky(0xf6e8aa, strength: 0.22)
            draw(
                [
                    "..kk...kk..", ".kuuk.kuuk.", ".kuhk.kuhk.", ".kuhk.kuhk.", ".kuuukuuuk.", "kuuuuuuuuuk",
                    "kuukuuukuuk", "kuuhuruhuuk", "kuuuuuuuuuk", ".kkkkkkkkk.",
                ], 25, 30 - sway, 3)
            draw(egg, 186, 33 + sway, 3)
            draw(egg, 202, 38 - sway, 3)
            draw(
                ["oooooooooooooo", "oyyoyyoyyoyyoo", ".oyooyooyooyo.", "..oyyoyyoyyo..", "...oooooooo..."], 182, 54, 3)
            for x in [7, 51, 169, 226] { draw(blossom, x, 82 + sway, 1.5) }
            token = egg
        case .songkran:
            sky(0x61cbd0, strength: 0.19)
            pennants()
            let bowl = [
                "..h..ww...yh..", "kcccccccccccck", "kuuuccuuccuuuk", ".kibccibccibk.",
                "..kbuuccuubk..", "...kiibbiik...", ".....kkkk.....", "...kbbccbbk...",
            ]
            draw(bowl, 15, 45, 3)
            draw(bowl, 183, 45, 3)
            for i in 0..<10 {
                let t = (i * 3 + beat) % 16
                let y = 21 + (t - 8) * (t - 8) / 3
                let x = 34 + t * (party ? 5 : 3)
                draw([".c.", "cuc", ".b."], x, y, 1.5)
                draw([".c.", "ucc", ".b."], 236 - x, y, 1.5)
            }
            draw(blossom, 25, 39 + sway)
            draw(blossom, 200, 39 - sway)
            token = [".c.", "cuc", "cbb", ".b."]
        case .earth:
            sky(0x92db78, strength: 0.18)
            draw(
                [
                    "...ttttt...", "..tcgggct..", ".tccggglct.", "tccgggcccbt", "tggccclggbt", "tggccggggbt",
                    "tcggccgggbt", "tbggbcccbbt", ".tgbbbbbbt.", "..ttbbbtt..", "...ttttt...",
                ], 26, 22 + sway, 3)
            drift(["..tl", "tllg", "tg.."], count: 9)
            for i in 0..<3 {
                rect(183 + 15 * i, 54, 2, 27, 0x37745b)
                draw(blossom, 175 + 15 * i, 44 + (i + beat) % 4, 3)
            }
            token = ["..ll", ".llg", "tg.."]
        case .ocean:
            sky(0x2da6c5, strength: 0.26)
            for i in 0..<14 {
                let y = 13 + (i * 17 + 70 - beat % 35 * 2) % 70
                draw([".cc.", "cu.c", "c..b", ".bb."], i * 17 + sway, y, i % 3 == 0 ? 2 : 1)
            }
            let whale = [
                "....iiiii......", "..iiccccci.....", ".icccccccci..ii", "icccicccccciici",
                "iccccccbbbbcbi.", "iuuuuuuuuuubi..", ".iiiiiiiiiii...",
            ]
            draw(whale, 172, 33 + sway, 3)
            draw(["..c....c..", ".uuc..cuu.", "....cc....", "....cc...."], 177, 21 + sway)
            for i in 0..<8 { draw(["..uu..", "uubbuu"], i * 30 + sway, 73 + i % 2 * 3, 3) }
            token = ["..y", "yyya", ".yy"]
        case .stars:
            sky(0x383879, strength: 0.6)
            for i in 0..<6 {
                let x = 17 + i * 37
                rect(x + 4, 0, 1, 10 + i % 3 * 6, 0xfff9cc)
                draw(star, x + sway / 2, 10 + i % 3 * 6)
                draw(
                    [["rr", "hr", "rr"], ["cc", "ub", "cb"], ["pp", "ph", "hp"]][i % 3], x + 3 + sway, 19 + i % 3 * 6, 3
                )
            }
            drift(twinkle, count: 10)
            token = star
        case .cat:
            draw(
                [
                    "kk......kk", "kak....kak", "kaakkkkiik", "kaawwwwiik", "kwwkwwkwwk", "kwwwwhwwwk",
                    ".kwwwwwwk.", "..kkkkkk..",
                ], 25, 27 - sway, 3)
            draw(["oooooooooooo", "owwwwwwwwwwo", "ooyyoyooyyoo", ".oooooooooo."], 21, 46, 3)
            draw([".rrr.", "rhhrr", "rrhhr", "rhrrr", ".rrr."], 183 + sway * 2, 61, 3)
            token = ["h.h", "...", "hhh"]
        case .moon:
            sky(0x38306c, strength: 0.6)
            for i in 0..<19 {
                let w = Int(sqrt(Double(90 - (i - 9) * (i - 9)))) * 2
                rect(170 - w, 6 + 2 * i, w * 2, 2, 0xffe4a3)
            }
            draw(
                [
                    "...ww..ww..", "...ww..ww..", "...ww..ww..", "..wwwwwww..", ".wwkwwwwww.",
                    ".wwwwwwwww.", "..wwwwwwww.", "...wwwwww..",
                ], 154, 18 + sway, 3)
            draw(lantern, 24, 26 - sway, 3)
            drift(twinkle, count: 7, rising: true)
            token = ["yyw", "y..", "yyw"]
        case .halloween:
            sky(0x453057, strength: 0.57)
            let ghost = ["..uuu..", ".uuuuu.", "uuuuuuu", "uukuuku", "uuuuuuu", "uuukuuu", "uuuuuuu", "u.u.u.u"]
            draw(ghost, 184 + sway, 18 + sway * 2, 3)
            draw(ghost, 209 - sway, 31 - sway)
            draw(
                [
                    ".....tg.....", "....tg......", "..aaaaaaaa..", ".ayaaaaaaaa.", "aaaiiaaiiaaa", "aaaiiaaiiaaa",
                    "aaaaaaaaaaaa", ".aiaaaaaaia.", ".aaiiiiiiaa.", "...oooooo...",
                ], 25, 41, 3)
            token = ["v...v", "vvivv", ".iii."]
        case .mosslet:
            sky(0x76a14d, strength: 0.22)
            let mushroom = [
                "...kkk...", "..krrrk..", ".kurrurk.", "krrurruuk", "krrrrrrrk", ".kkwwwkk.", "..kwuwk..", "..kkkkk..",
            ]
            draw(mushroom, 18, 37, 4)
            draw(mushroom, 184 + sway, 43, 3)
            draw(mushroom, 211, 51, 2)
            drift([".l", "ly"], count: 12, rising: true)
            token = blossom
        case .christmas:
            sky(0xa8cfea, strength: 0.3)
            for i in 0..<14 { draw(i % 2 == 0 ? ["rr", "hr"] : ["yy", "wy"], i * 18, 4 + (i % 5) * 2) }
            draw(star, 31, 14 + sway)
            for i in 0..<3 {
                let x = 36
                for j in 0...i + 3 {
                    let width = 3 * (j + 1)
                    let y = 23 + i * 11 + j * 3
                    rect(x - width, y, width * 2, 3, j == i + 3 ? 0xf7f8e5 : j % 2 == 0 ? 0x256450 : 0x42805e)
                }
                draw((beat + i) % 2 == 0 ? ["yry"] : ["wuw"], x - 5, 30 + i * 12)
            }
            rect(32, 65, 8, 9, 0x734338)
            draw(
                [
                    "....iii....", "....iii....", "...iiiii...", "...uuuuu...", "...ukuku...", "...uuaaa...",
                    "..rrrrrrr..",
                    ".uuuuuruuu.", "uuuukuuruuu", "uuuuuuuuuuu", ".uuukuuuuu.", "..uuuuuuu..",
                ], 186, 35, 3)
            for i in 0..<26 {
                draw(
                    i % 4 == 0 ? [".u.", "uuu", ".u."] : ["u"], (9 + i * 53) % 236 + sway, (i * 13 + beat * 3) % 84, 1.5
                )
            }
            token = ["ryw", "ryr", "ryr"]
        case .anniversary:
            pennants()
            draw(
                [
                    beat % 2 == 0 ? "..y...y...y.." : "..r...y...r..", "..r...r...r..", "..u...u...u..",
                    "..r...r...r..",
                    ".uuuuuuuuuuu.", "uhuhuuuhuuuhu", "rhrhrrrhrrrhr", "rrwrrrwrrrwrr", "uuuuuuuuuuuuu",
                    ".ooooooooooo.",
                ], 22, 34, 3)
            burst(193, 34, 2, "h")
            token = heart
        }
        if party {
            for i in 0..<10 {
                let t = (frame.index + i * 7) % 18
                let x = 118 + (i.isMultiple(of: 2) ? -1 : 1) * (9 + 4 * t)
                draw(token, x, 39 - t * (17 - t) / 3 + 2 * (i % 3), 1.5)
            }
        }
    }
}
