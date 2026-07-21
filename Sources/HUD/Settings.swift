import Foundation

struct Shortcut {
    let key: String
    let description: String
}

struct Settings {
    var columns: Int = 3
    var fontSize: CGFloat = 13
    var maxWidthFraction: CGFloat = 0.72
    var autoHideSeconds: Double = 0 // 0 = stay until toggled
    var title: String = "helix"
    var hotkey: String = "cmd+shift+8"
    var shortcuts: [Shortcut] = []

    static var configDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/hud", isDirectory: true)
    }

    static var configFile: URL {
        configDirectory.appendingPathComponent("settings.json")
    }

    static func load() -> Settings {
        createDefaultIfMissing()
        var settings = Settings()
        guard let data = try? Data(contentsOf: configFile),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return settings }

        if let columns = json["columns"] as? Int, columns > 0 { settings.columns = columns }
        if let fontSize = json["fontSize"] as? Double, fontSize > 0 { settings.fontSize = fontSize }
        if let fraction = json["maxWidthFraction"] as? Double, fraction > 0, fraction <= 1 {
            settings.maxWidthFraction = fraction
        }
        if let autoHide = json["autoHideSeconds"] as? Double, autoHide >= 0 {
            settings.autoHideSeconds = autoHide
        }
        if let title = json["title"] as? String { settings.title = title }
        if let hotkey = json["hotkey"] as? String, !hotkey.isEmpty { settings.hotkey = hotkey }

        if let list = json["shortcuts"] as? [[String: Any]] {
            // Array form: [{"key": "gl", "description": "Goto line end"}, ...]
            settings.shortcuts = list.compactMap { entry in
                guard let key = entry["key"] as? String,
                      let description = entry["description"] as? String else { return nil }
                return Shortcut(key: key, description: description)
            }
        } else if json["shortcuts"] is [String: Any],
                  let text = String(data: data, encoding: .utf8) {
            // Object form: {"gl": "Goto line end", ...} — parse the raw text to
            // keep the order the user wrote, which JSONSerialization discards.
            settings.shortcuts = parseOrderedShortcuts(from: text)
        }
        return settings
    }

    /// Extracts the "shortcuts" object's key/value pairs in file order.
    private static func parseOrderedShortcuts(from text: String) -> [Shortcut] {
        guard let body = objectBody(named: "shortcuts", in: text) else { return [] }
        let pattern = #""((?:[^"\\]|\\.)*)"\s*:\s*"((?:[^"\\]|\\.)*)""#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(body.startIndex..., in: body)
        return regex.matches(in: body, range: range).compactMap { match in
            guard let keyRange = Range(match.range(at: 1), in: body),
                  let valueRange = Range(match.range(at: 2), in: body) else { return nil }
            return Shortcut(key: unescape(String(body[keyRange])),
                           description: unescape(String(body[valueRange])))
        }
    }

    /// Returns the text between the braces of `"name": { ... }`, brace-matched
    /// while skipping over string literals.
    private static func objectBody(named name: String, in text: String) -> String? {
        guard let keyRange = text.range(of: "\"\(name)\"") else { return nil }
        var depth = 0
        var inString = false
        var escaped = false
        var start: String.Index?
        var index = keyRange.upperBound
        while index < text.endIndex {
            let char = text[index]
            if inString {
                if escaped { escaped = false }
                else if char == "\\" { escaped = true }
                else if char == "\"" { inString = false }
            } else {
                switch char {
                case "\"": inString = true
                case "{":
                    if depth == 0 { start = text.index(after: index) }
                    depth += 1
                case "}":
                    depth -= 1
                    if depth == 0, let start { return String(text[start..<index]) }
                default: break
                }
            }
            index = text.index(after: index)
        }
        return nil
    }

    private static func unescape(_ string: String) -> String {
        string
            .replacingOccurrences(of: "\\\"", with: "\"")
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\t", with: "\t")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    private static func createDefaultIfMissing() {
        let fileManager = FileManager.default
        guard !fileManager.fileExists(atPath: configFile.path) else { return }
        try? fileManager.createDirectory(at: configDirectory, withIntermediateDirectories: true)
        let defaultConfig = """
        {
          "title": "helix",
          "hotkey": "cmd+shift+8",
          "columns": 3,
          "fontSize": 13,
          "maxWidthFraction": 0.72,
          "autoHideSeconds": 0,
          "shortcuts": {
            "x": "Select current line, extend on repeat",
            "gl": "Goto end of line",
            "gh": "Goto start of line",
            "gs": "Goto first non-blank",
            "t + Enter": "Select till end of line",
            "d": "Delete selection",
            "c": "Change selection",
            "%": "Select whole file",
            "s": "Select regex matches inside selection",
            ";": "Collapse selection to cursor",
            "Alt-;": "Flip selection direction",
            "mi(": "Select inside parentheses",
            "ma(": "Select around parentheses",
            "U": "Redo",
            "Ctrl-o": "Jump backward",
            "Space + f": "File picker",
            "Space + /": "Global search",
            ">": "Indent selection"
          }
        }
        """
        try? defaultConfig.data(using: .utf8)?.write(to: configFile)
    }
}
