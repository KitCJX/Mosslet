import Darwin
import Foundation
import PetLife

let help = gameText(
    """
    Mosslet · Care for your pet from Terminal

      mosslet world [section]        View the world, costs, hints and available moves
      mosslet world festivals        Find today's clues and family outfits
      mosslet do <action>            Take one turn, e.g. mosslet do fish
      mosslet status                 Check your pet’s stage, needs and habitat
      mosslet feed berry|leaf        Feed your pet
      mosslet play                   Play together
      mosslet clean                  Clean the house
      mosslet move meadow|water|sky  Change habitats
      mosslet journal                View species and care history
      mosslet family                 View the family tree
      mosslet mates                  List available mates and their IDs
      mosslet breed <mate-id>        Start the next generation with this mate
      mosslet serve                  Start the local HTTP API (Ctrl-C to stop)
      mosslet socket                 Print the Unix socket path for curl

    Add --json to a game command for use in scripts.
    Set MOSSLET_LANGUAGE=th for Thai.
    """,
    """
    Mosslet · เลี้ยงน้องผ่าน Terminal

      mosslet world [section]        ดูโลก ราคา และตัวเลือก
      mosslet world festivals        ดูคำใบ้เทศกาลและชุดที่สะสม
      mosslet do <action>            ทำกิจกรรม เช่น mosslet do fish
      mosslet status                 ดูวัย ความอิ่ม ความสุข และถิ่นที่อยู่
      mosslet feed berry|leaf        ให้อาหาร
      mosslet play                   เล่นด้วย
      mosslet clean                  เช็ดบ้าน
      mosslet move meadow|water|sky  ย้ายถิ่น
      mosslet journal                สมุดสายพันธุ์และบันทึกการเลี้ยง
      mosslet family                 ผังตระกูล
      mosslet mates                  ดูคู่ที่เลือกได้และรหัสของแต่ละตัว
      mosslet breed <mate-id>        รับไข่รุ่นใหม่กับคู่ที่เลือก
      mosslet serve                  เปิด HTTP API บน Unix socket (Ctrl-C เพื่อหยุด)
      mosslet socket                 พิมพ์ตำแหน่ง socket สำหรับ curl

    เติม --json เพื่อใช้ผลลัพธ์ของคำสั่งเกมในสคริปต์
    """
)
struct Usage: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
func runServer(socket: String) throws -> Never {
    guard let exe = Bundle.main.executableURL?.resolvingSymlinksInPath() else {
        throw Usage(gameText("Could not locate the CLI executable.", "หาตำแหน่ง CLI ไม่พบ"))
    }
    let bundled = exe.deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources/MossletHTTP.py")
    let script =
        FileManager.default.fileExists(atPath: bundled.path)
        ? bundled : Bundle.module.url(forResource: "server", withExtension: "py")
    guard let script else { throw Usage(gameText("Could not find the HTTP server script.", "ไม่พบไฟล์ HTTP server")) }
    let args = ["env", "python3", "-I", script.path, socket, exe.path].map { strdup($0) } + [nil]
    defer { args.forEach { free($0) } }
    execv("/usr/bin/env", args)
    throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
}

var args = Array(CommandLine.arguments.dropFirst())
let json = args.contains("--json")
args.removeAll { $0 == "--json" }
do {
    let verb = args.first ?? "status"
    let values = Array(args.dropFirst())
    let noValues = values.isEmpty
    let game = GameService()
    let socket = game.directory.appendingPathComponent("api.sock").path
    if ["help", "-h", "--help"].contains(verb), noValues {
        print(help)
        exit(0)
    }
    if verb == "socket", noValues {
        print(socket)
        exit(0)
    }
    if verb == "serve", noValues { try runServer(socket: socket) }

    let now = Date()
    if verb == "world", values.count <= 1 {
        try printWorld(game.read(at: now), at: now, json: json, section: values.first)
    } else if verb == "do", values.count == 1 {
        let updated = try game.perform(.explore(values[0]), at: now)
        try printWorld(updated, at: now, json: json, section: json ? nil : updated.estate.section)
    } else if let report = Report(rawValue: verb), noValues {
        try report.printResult(game.read(at: now), at: now, json: json)
    } else {
        let action: GameAction
        switch (verb, values.count) {
        case ("play", 0): action = .care(.play)
        case ("clean", 0): action = .care(.clean)
        case ("feed", 1):
            guard let food = Food(rawValue: values[0]) else {
                throw Usage(gameText("Use feed berry or feed leaf.", "ใช้ feed berry หรือ feed leaf"))
            }
            action = .care(.feed(food))
        case ("move", 1):
            guard let habitat = Habitat(rawValue: values[0]) else {
                throw Usage(gameText("Choose meadow, water or sky.", "เลือก meadow, water หรือ sky"))
            }
            action = .care(.move(habitat))
        case ("breed", 1):
            guard let mate = UUID(uuidString: values[0]) else {
                throw Usage(gameText("Use a mate ID from mosslet mates.", "ใช้รหัสคู่จาก mosslet mates"))
            }
            action = .breed(mate)
        default:
            throw Usage(
                gameText(
                    "Invalid command or argument count. Try mosslet help.",
                    "คำสั่งหรือจำนวนอาร์กิวเมนต์ไม่ถูกต้อง ลอง mosslet help"))
        }
        try Report.status.printResult(game.perform(action, at: now), at: now, json: json)
    }
} catch {
    let code: String
    let result: Int32
    switch error {
    case is Usage: (code, result) = ("invalid_request", 2)
    case let field as FieldError: (code, result) = (field.rawValue, 3)
    case let conflict as GameConflict: (code, result) = (conflict.rawValue, 3)
    case SaveIssue.alreadyOpen: (code, result) = ("save_busy", 4)
    default: (code, result) = ("save_error", 1)
    }
    let message = error.localizedDescription
    if json, let data = try? JSONEncoder().encode(["error": ["code": code, "message": message]]) {
        FileHandle.standardError.write(data + Data([10]))
    } else {
        fputs("mosslet: \(message)\n", stderr)
    }
    exit(result)
}
