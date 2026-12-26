import Foundation

public enum CoatPattern: Int, CaseIterable, Codable, Sendable {
    case solid = 0
    case tabby = 1
    case calico = 2
    case points = 3

    public var name: String {
        switch self {
        case .solid: return "Solid"
        case .tabby: return "Tabby"
        case .calico: return "Calico"
        case .points: return "Points"
        }
    }

    public static func parse(_ s: String) -> CoatPattern? {
        switch s.lowercased() {
        case "solid", "0": return .solid
        case "tabby", "1": return .tabby
        case "calico", "2": return .calico
        case "points", "3": return .points
        default: return nil
        }
    }
}

/// Everything needed to paint a cat. Colours are 0xRRGGBB.
public struct Coat: Equatable, Sendable {
    public var id: String
    public var th: String
    public var en: String
    public var pattern: CoatPattern
    public var base: Int
    public var mark: Int
    public var mark2: Int
    public var eye: Int
    public var white: Bool

    public init(id: String, th: String, en: String, pattern: CoatPattern, base: Int, mark: Int, mark2: Int, eye: Int, white: Bool) {
        self.id = id
        self.th = th
        self.en = en
        self.pattern = pattern
        self.base = base
        self.mark = mark
        self.mark2 = mark2
        self.eye = eye
        self.white = white
    }

    public static let presets: [Coat] = [
        Coat(id: "black",   th: "ดำ",          en: "Black",        pattern: .solid,  base: 0x0B0A0B, mark: 0x3A3638, mark2: 0x3A3638, eye: 0xE8B13A, white: false),
        Coat(id: "orange",  th: "ส้มลาย",      en: "Ginger",       pattern: .tabby,  base: 0xF2953D, mark: 0xB9591B, mark2: 0x37302F, eye: 0xFFF6E4, white: false),
        Coat(id: "tuxedo",  th: "ดำถุงเท้าขาว", en: "Tuxedo",       pattern: .solid,  base: 0x161416, mark: 0x3A3638, mark2: 0x3A3638, eye: 0xA6CF4F, white: true),
        Coat(id: "white",   th: "ขาว",         en: "White",        pattern: .solid,  base: 0xF7F1E8, mark: 0xE4DACB, mark2: 0x9A8F86, eye: 0x4FA3E0, white: false),
        Coat(id: "calico",  th: "สามสี",       en: "Calico",       pattern: .calico, base: 0xFBF3E6, mark: 0xEE9440, mark2: 0x2B2624, eye: 0xE0A030, white: false),
        Coat(id: "siamese", th: "วิเชียรมาศ",   en: "Siamese",      pattern: .points, base: 0xEFE0CA, mark: 0x4E3A30, mark2: 0x37302F, eye: 0x5DB4F2, white: false),
        Coat(id: "grey",    th: "เทาสวาด",     en: "Korat grey",   pattern: .solid,  base: 0x7D8998, mark: 0x5F6A79, mark2: 0x37302F, eye: 0xD4E37A, white: false),
        Coat(id: "silver",  th: "เทาลาย",      en: "Silver tabby", pattern: .tabby,  base: 0xB4BBC2, mark: 0x59616C, mark2: 0x37302F, eye: 0xFFF6E4, white: true),
        Coat(id: "brown",   th: "น้ำตาลลาย",    en: "Brown tabby",  pattern: .tabby,  base: 0x9C7350, mark: 0x4A3222, mark2: 0x37302F, eye: 0xF3D57A, white: false),
        Coat(id: "cream",   th: "ครีม",        en: "Cream",        pattern: .tabby,  base: 0xF4D8AC, mark: 0xD9A566, mark2: 0x37302F, eye: 0xFFFFFF, white: false),
    ]
}

/// Selectable character metadata (Cat + Chiikawa, Hachiware, Usagi, Nyaoha, Rowlet, Ditto).
public struct CharacterInfo: Identifiable, Sendable {
    public let id: String
    public let th: String
    public let en: String
    public let resource: String
    public let inkRim: Bool
    public let fixedCoat: Coat?
    public let runTh: String
    public let runEn: String

    public static let all: [CharacterInfo] = [
        CharacterInfo(
            id: "cat", th: "แมว", en: "Cat", resource: "cat3d.bin", inkRim: false, fixedCoat: nil,
            runTh: "วิ่งสี่ขาสุดพริ้ว เลือกสีและลายขนได้เอง",
            runEn: "Agile cat run with 10 coats and custom colour mixer"
        ),
        CharacterInfo(
            id: "chiikawa", th: "ชิอิคาวะ", en: "Chiikawa", resource: "chiikawa3d.bin", inkRim: true,
            fixedCoat: Coat(id: "chiikawa", th: "ชิอิคาวะ", en: "Chiikawa", pattern: .solid, base: 0xFFFDF9, mark: 0xFFFDF9, mark2: 0x372218, eye: 0x372218, white: false),
            runTh: "วิ่งเตาะแตะขี้กลัว ยกแขนโบกข้างแก้มพร้อมสีหน้าร้องไห้/ตกใจ",
            runEn: "Timid rapid waddle with flailing arms and classic crying/panic/happy faces"
        ),
        CharacterInfo(
            id: "hachiware", th: "ฮาจิวาเระ", en: "Hachiware", resource: "hachiware3d.bin", inkRim: true,
            fixedCoat: Coat(id: "hachiware", th: "ฮาจิวาเระ", en: "Hachiware", pattern: .calico, base: 0xFFFDF9, mark: 0x86B1C8, mark2: 0x372218, eye: 0x372218, white: false),
            runTh: "วิ่งกระฉับกระเฉงแกว่งแขนและหางฟ้า พร้อมตาเป็นประกายและรอยยิ้มสดใส",
            runEn: "Eager rhythmic trot with pumping arms, wagging blue tail, and sparkle/happy faces"
        ),
        CharacterInfo(
            id: "usagi", th: "อุซางิ", en: "Usagi", resource: "usagi3d.bin", inkRim: true,
            fixedCoat: Coat(id: "usagi", th: "อุซางิ", en: "Usagi", pattern: .calico, base: 0xF9F1BE, mark: 0xF9C6CE, mark2: 0x372218, eye: 0x372218, white: false),
            runTh: "กระโดดพุ่งสุดป่วน กางแขนไปข้างหลัง หูกระต่ายปลิวลม พร้อมสีหน้าอุซางิครบ 5 แบบ",
            runEn: "Chaotic springy bunny bound with streaming ears and all 5 official Usagi expressions"
        ),
        CharacterInfo(
            id: "nyaoha", th: "เนียวฮะ", en: "Nyaoha", resource: "nyaoha3d.bin", inkRim: true,
            fixedCoat: Coat(id: "nyaoha", th: "เนียวฮะ", en: "Nyaoha", pattern: .solid, base: 0xD5EFBF, mark: 0x65B13C, mark2: 0x2A581B, eye: 0xE04B8B, white: false),
            runTh: "แมวใบไม้สุดน่ารัก วิ่งสี่ขาพริ้วเหมือนแมว พร้อมหน้ากากใบไม้และตาชมพูแวววาว",
            runEn: "Playful grass kitten with agile cat movement, 4-petal leaf mask, and glossy pink eyes"
        ),
        CharacterInfo(
            id: "rowlet", th: "โมคุโร่", en: "Rowlet", resource: "rowlet3d.bin", inkRim: true,
            fixedCoat: Coat(id: "rowlet", th: "โมคุโร่", en: "Rowlet", pattern: .solid, base: 0xEBC8A6, mark: 0x25AC79, mark2: 0xE47C41, eye: 0x2E2522, white: false),
            runTh: "นกฮูกกลมเดินเตาะแตะ กางปีกเขียวมรกตบินไล่เมาส์ หมุนหัว 180 องศา และงีบสังเคราะห์แสง",
            runEn: "Round owl orb that waddles, spreads emerald wings to fly, swivels its head 180°, and naps"
        ),
        CharacterInfo(
            id: "ditto", th: "เมตามอน", en: "Ditto", resource: "ditto3d.bin", inkRim: true,
            fixedCoat: Coat(id: "ditto", th: "เมตามอน", en: "Ditto", pattern: .solid, base: 0xB68EE4, mark: 0x986FD0, mark2: 0xF18377, eye: 0x342118, white: false),
            runTh: "เยลลี่ม่วงเด้งดึ๋งสไตล์ Pokopia แปลงร่างเป็นตัวละครอื่นที่ติ๊กเลือกไว้ได้ แต่ยังเป็นหน้าเมตามอน •‿•",
            runEn: "Squishy Pokopia jelly that transforms into any checked character while keeping Ditto's •‿• face"
        ),
    ]

    public static let dittoTargets: [String] = ["cat", "chiikawa", "hachiware", "usagi", "nyaoha", "rowlet"]

    public static func find(_ id: String) -> CharacterInfo {
        all.first { $0.id == id } ?? all[0]
    }
}

public struct AppSettings: Equatable, Sendable {
    public static let minSize = 48
    public static let maxSize = 200

    public var enabled: Bool = true
    public var toys: Bool = true
    public var sound: Bool = true
    public var laser: Bool = true
    public var hideFullscreen: Bool = true
    public var thai: Bool = Locale.preferredLanguages.first?.hasPrefix("th") ?? false
    public var volume: Int = 50
    public var size: Int = 88
    public var character: String = "cat"
    public var dittoForms: Set<String> = Set(CharacterInfo.dittoTargets)
    public var coat: Coat = Coat.presets[0]

    public init() {}

    public var isCat: Bool { character == "cat" }
    public var activeCoat: Coat { coatFor(character) }

    public func coatFor(_ id: String) -> Coat {
        CharacterInfo.find(id).fixedCoat ?? coat
    }

    public func L(_ th: String, _ en: String) -> String {
        thai ? th : en
    }

    public static var defaultURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("MeowCursor", isDirectory: true).appendingPathComponent("settings.ini")
    }

    public func serialize() -> String {
        let df = CharacterInfo.dittoTargets.filter { dittoForms.contains($0) }
        return [
            "enabled=\(enabled)",
            "toys=\(toys)",
            "sound=\(sound)",
            "volume=\(volume)",
            "laser=\(laser)",
            "hideFullscreen=\(hideFullscreen)",
            "thai=\(thai)",
            "size=\(size)",
            "character=\(character)",
            "dittoForms=\(df.joined(separator: ","))",
            "coat=\(coat.id)",
            "pattern=\(coat.pattern.name)",
            "base=\(String(format: "%06X", coat.base & 0xFFFFFF))",
            "mark=\(String(format: "%06X", coat.mark & 0xFFFFFF))",
            "mark2=\(String(format: "%06X", coat.mark2 & 0xFFFFFF))",
            "eye=\(String(format: "%06X", coat.eye & 0xFFFFFF))",
            "white=\(coat.white)"
        ].joined(separator: "\n")
    }

    public static func parse(_ text: String) -> AppSettings {
        var s = AppSettings()
        var dict: [String: String] = [:]
        for line in text.split(whereSeparator: \.isNewline) {
            if let idx = line.firstIndex(of: "=") {
                let k = line[..<idx].trimmingCharacters(in: .whitespaces)
                let v = line[line.index(after: idx)...].trimmingCharacters(in: .whitespaces)
                if !k.isEmpty { dict[k] = v }
            }
        }
        func parseBool(_ k: String, _ target: inout Bool) {
            if let v = dict[k]?.lowercased() {
                if v == "true" { target = true }
                else if v == "false" { target = false }
            }
        }
        func parseHex(_ k: String, _ target: inout Int) {
            if let v = dict[k], let rgb = tryHex(v) { target = rgb }
        }
        parseBool("enabled", &s.enabled)
        parseBool("toys", &s.toys)
        parseBool("sound", &s.sound)
        parseBool("laser", &s.laser)
        parseBool("hideFullscreen", &s.hideFullscreen)
        parseBool("thai", &s.thai)
        parseBool("white", &s.coat.white)
        if let v = dict["size"], let n = Int(v) { s.size = max(minSize, min(maxSize, n)) }
        if let v = dict["volume"], let n = Int(v) { s.volume = max(0, min(100, n)) }
        if let v = dict["character"] { s.character = CharacterInfo.find(v).id }
        if let v = dict["dittoForms"] {
            s.dittoForms.removeAll()
            for part in v.split(separator: ",") {
                let p = part.trimmingCharacters(in: .whitespaces)
                if CharacterInfo.dittoTargets.contains(p) { s.dittoForms.insert(p) }
            }
        }
        if let v = dict["coat"] { s.coat.id = v }
        if let v = dict["pattern"], let p = CoatPattern.parse(v) { s.coat.pattern = p }
        parseHex("base", &s.coat.base)
        parseHex("mark", &s.coat.mark)
        parseHex("mark2", &s.coat.mark2)
        parseHex("eye", &s.coat.eye)
        return s
    }

    public static func tryHex(_ raw: String) -> Int? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let s = trimmed.hasPrefix("#") ? String(trimmed.dropFirst()) : trimmed
        guard s.count == 6, let val = Int(s, radix: 16) else { return nil }
        return val
    }

    public static func load(from url: URL = defaultURL) -> AppSettings {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return AppSettings() }
        return parse(text)
    }

    public func save(to url: URL = defaultURL) {
        let dir = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? serialize().write(to: url, atomically: true, encoding: .utf8)
    }
}

public enum ResourceLoader {
    public static func url(forResource name: String, withExtension ext: String? = nil) -> URL? {
        let baseName: String
        let finalExt: String?
        if let ext = ext {
            baseName = name
            finalExt = ext
        } else if let dot = name.lastIndex(of: ".") {
            baseName = String(name[..<dot])
            finalExt = String(name[name.index(after: dot)...])
        } else {
            baseName = name
            finalExt = nil
        }
        if let u = Bundle.main.url(forResource: baseName, withExtension: finalExt) {
            return u
        }
        #if SWIFT_PACKAGE
        if let u = Bundle.module.url(forResource: baseName, withExtension: finalExt) {
            return u
        }
        #endif
        return nil
    }
}
