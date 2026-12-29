import PetLife
import SwiftUI

extension Occasion {
    // Anchor the brim above the inherited markings. Even the smallest face stays clear.
    func dress(kind: Int, twitch: Bool, beat: Int, canvas: inout GraphicsContext) {
        let brim = (kind == 1 ? 19 : kind == 0 ? 14 : 16) - (twitch && kind != 0 ? 1 : 0)
        func hat(_ rows: [String], shift: Int = 0) {
            pixels(rows, CGFloat(20 - rows[0].count / 2 + shift), CGFloat(brim - rows.count + 1), 1, &canvas)
        }
        func bib(_ rows: [String]) {
            guard kind != 0 else { return }
            pixels(rows, CGFloat(20 - rows[0].count / 2), 29, 1, &canvas)
        }
        switch self {
        case .newYear:
            hat([
                "......y......", ".....ywy.....", "o....uyu....o", "oy..ywwwy..yo", "oyyywyyywyyyo",
                ".oyycyrycyyo.", ".owyyyyyyywo.", ".ooooooooooo.",
            ])
            bib(["iiiywiiywiii", ".iiiyyyyiii.", ".iiiyyyiiii."])
        case .children:
            hat([
                beat % 2 == 0 ? "....rr...b..." : "....bb...r...", "....rrybbb...", "......k......",
                "....kiyik....", "..kiibyyrik..", ".kiibbyyrrik.", "kwwwwwwwwwwwk",
            ])
            bib(["ybybybybybybyby", ".bbbbbyyybbbb."])
        case .lunar:
            hat([
                "..yyy....yy....yyy..", ".yrrry..yrry..yrrry.", ".yrdrryyryyryyrrdry.", "..rrrrrrrwrrrrrrrr..",
                ".ruduuurryyrruuudur.", "ruukkiuuyyyyuukkiuur", "ruukkiuurryruukkiuur", ".ruuuurryddyrruuuur.",
                "..ddrrryryyryrrrdd..", "...wwwwwrrrrwwwww...",
            ])
            bib(["rrryyryyyryyrrr", ".drryrywyryrrd.", "..rrryyyrrr.."])
        case .valentine:
            hat(
                [
                    ".ddd.......ddd.", "drhrd.ddd.drhrd", "drhhddrhddhhhrd", "drrrrdhhdrrrrrd",
                    ".drrddrrddrrrd.", ".ddd..dd..ddd..",
                ], shift: -4)
            bib(["hhhhhrrhrrhhhhh", ".hwhhrrrrrhhwh.", "..hhh.rrr.hhh.."])
        case .pi:
            hat([
                "...kkk..kkkk...", "..kuuukkuuuuk..", ".kuuuwuuuuuwwk.", "kuuuwwpuupuwwwk",
                ".kuuuupppuuwwk.", "..kwwwwwwwwwk..", "..kiiiyyyiiik..",
            ])
            bib(["uuuuurrrruuuuu", ".uwwurruwwuuw."])
        case .easter:
            hat([
                "...hh....hh....", "..hwhr..rhwh...", ".gghrg..grhgg..", "..ggyyyyyygg...",
                ".oywywywywyyo..", "oywwwwwwwwwwyo.", "oyyhhyccyhhyyo.", "..ooooooooooo..",
            ])
            bib(["pphhppyypphhpp", ".ppuuhhhuuppp.", "..ppuuhhuupp.."])
        case .songkran:
            hat(["..ww....ww..", ".wuyw..wuyw.", ".gwwywwywwg.", "..ggwyywgg..", "....wwww...."], shift: -5)
            bib(["rwwrawwwwwarwwr", "rwyraarwraarywr", "ragrraryrarrgar"])
            if kind != 0 {
                pixels([".ww...ww.", ".uu...uu.", ".ggwwwgg.", "...wuw...", "....r...."], 16, 27, 1, &canvas)
            }
        case .earth:
            hat([
                "..ttt.....tttt.", "..tllgt..tllgt.", "..tgllgtglggt..", "...ttggggttt...", "......tg.......",
                "....tgggggt....", "..tggllllgggt..", ".ttttttttttttt.",
            ])
            bib(["tgllgggwgggllgt", ".tgglgwywglggt.", "..ttgggwgggtt.."])
        case .ocean:
            hat([
                "..iiiiiiiiiii..", ".iuuuuuuuuuuwi.", "iuuuuuuiuuuuwii", ".iwuuiiyiuiuwi.", ".iwuuuiiiuuwi..",
                ".iiiiiiiiiiii..", "..iyyyyyyyyi...",
            ])
            bib(["iiiuuuuruuuuiii", ".iiiiurrruiiii.", "..iiirrrrriii.."])
        case .stars:
            hat(
                [
                    "......y......", ".....ywy.....", "....ywwwy....", "yyyywwuwwyyyy", ".ywwwwwwwwwy.",
                    "..yywwwwwyy..", "...ywyyywy...", "..yy.....yy..",
                ], shift: 4)
            bib(["vpcyppyyppcyppv", ".vvvppwwppvvv.", "..vvvpypvvv.."])
        case .cat:
            hat([
                "k...............k", "kak...........kik", "kahk.........khik", "kahhk.......khhik",
                "kaahhk.....khhiik", "kaaaakkkkkkkiiiik", ".kkwwwwwwwwwkkk..",
            ])
            bib(["ddddddyyydddddd", ".rrrrrywyrrrrr.", "......oyo......"])
        case .moon:
            hat([
                "...ii.....ii...", "..iuui...iuui..", "..iwhi...ihwi..", "..iwhi...ihwi..", "..iwwi...iwwi..",
                "...iuui.iuui...",
                "...iwwwwwwwi...", "..iwwwyyywwwi..", ".iwwwywywywwwi.",
            ])
            bib(["iuucccyyycccuui", ".iiuccywyccuii.", "..iiiccycciii.."])
        case .halloween:
            hat([
                ".......kkkkk.......", "......kvvppvk......", ".....kvvvvkk.......", "....kvvvppvk.......",
                "....kvvppvvvk......", "...kvvvvvvvvvk.....", "...krrryyyrrrk.....", "..krrrroyorrrrk....",
                "kkvvvvvvvvvvvvvvvkk", ".kkkkkkkkkkkkkkkkk.",
            ])
            bib(["vvvvvaaaaavvvvv", ".vvvvaoyoavvvv.", "..pvvvaaavvvp.."])
        case .mosslet:
            hat([
                ".....kkkkkk.....", "...kkrrrrrrkk...", "..kruurrrruurk..", ".kruuurrrruuurk.",
                "krrrrrruuurrrrrk", "krruurruuurrurrk", ".kwwwwwwwwwwwwk.", "..kkkkkkkkkkkk..",
            ])
            bib(["wgwgwwyywwgwgw", ".gggggyyggggg."])
        case .christmas:
            hat(
                [
                    ".......uuuu.....", "......urrrruu...", ".....urrhhrrruu.", "....urrhrrrrrruu",
                    "...urrhrrrrd.uuu", "..urrrrrrrrd..u.", ".urrrrrrrrdd....", "uuuuuuuuuuuuuu..",
                    ".wwwwwwwwwwww...",
                ], shift: 1)
            bib(["drdwwrrwwrrwwrd", ".drdwwrrwwrrrd.", "..ddwrrdddddd.."])
            if kind != 0 { pixels(["drw", "drw", "drr", "www", "w.w"], 13, 31, 1, &canvas) }
        case .anniversary:
            hat([
                "......y......", ".....ywy.....", "......y......", ".....prp.....", ".....phh.....", "....pyyyh....",
                "...phhrrrh...", "...pyyyppp...", "..phhrrrhhh..", ".pppyyyppppp.", "wwwwwwwwwwwww",
            ])
            bib(["ppppryyryyrpppp", ".pppprrrrrpppp.", "...pppyyyppp..."])
        }
    }
}
