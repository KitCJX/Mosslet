import Darwin
import Foundation
import PetLife

let help = """
    Mosslet · เลี้ยงน้องผ่าน Terminal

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
struct Usage: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
func runServer(socket: String) throws -> Never {
    guard let exe = Bundle.main.executableURL?.resolvingSymlinksInPath() else { throw Usage("หาตำแหน่ง CLI ไม่พบ") }
    let bundled = exe.deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources/MossletHTTP.py")
    let script =
        FileManager.default.fileExists(atPath: bundled.path)
        ? bundled : Bundle.module.url(forResource: "server", withExtension: "py")
    guard let script else { throw Usage("ไม่พบไฟล์ HTTP server") }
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
    if let report = Report(rawValue: verb), noValues {
        try report.printResult(game.read(at: now), at: now, json: json)
    } else {
        let action: GameAction
        switch (verb, values.count) {
        case ("play", 0): action = .care(.play)
        case ("clean", 0): action = .care(.clean)
        case ("feed", 1):
            guard let food = Food(rawValue: values[0]) else { throw Usage("ใช้ feed berry หรือ feed leaf") }
            action = .care(.feed(food))
        case ("move", 1):
            guard let habitat = Habitat(rawValue: values[0]) else { throw Usage("เลือก meadow, water หรือ sky") }
            action = .care(.move(habitat))
        case ("breed", 1):
            guard let mate = UUID(uuidString: values[0]) else { throw Usage("ใช้รหัสคู่จาก mosslet mates") }
            action = .breed(mate)
        default: throw Usage("คำสั่งหรือจำนวนอาร์กิวเมนต์ไม่ถูกต้อง ลอง mosslet help")
        }
        try Report.status.printResult(game.perform(action, at: now), at: now, json: json)
    }
} catch {
    let code: String
    let result: Int32
    switch error {
    case is Usage: (code, result) = ("invalid_request", 2)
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
