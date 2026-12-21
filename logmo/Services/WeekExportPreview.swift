import Foundation

/// A block of the shared week text, for showing it as a readable page instead of raw Markdown.
enum PreviewBlock: Equatable {
    case heading(String)
    case paragraph(String)
    case bullets([String])
    case table(header: [String], rows: [[String]])
}

enum WeekExportPreview {
    /// Splits the Markdown that `WeekExport.text` writes (headings, bullet lists, pipe tables, paragraphs) into blocks.
    static func blocks(_ text: String) -> [PreviewBlock] {
        var out: [PreviewBlock] = []
        var para: [String] = [], bullets: [String] = [], table: [[String]] = []
        func flush() {
            if !para.isEmpty { out.append(.paragraph(para.joined(separator: " "))); para = [] }
            if !bullets.isEmpty { out.append(.bullets(bullets)); bullets = [] }
            if let h = table.first { out.append(.table(header: h, rows: Array(table.dropFirst()))); table = [] }
        }
        for raw in text.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { flush() }
            else if line.hasPrefix("## ") { flush(); out.append(.heading(String(line.dropFirst(3)))) }
            else if line.hasPrefix("|") {
                if !bullets.isEmpty || !para.isEmpty { flush() }
                let cells = line.split(separator: "|", omittingEmptySubsequences: false).dropFirst().dropLast().map { $0.trimmingCharacters(in: .whitespaces) }
                if cells.allSatisfy({ $0.hasPrefix("---") }) { continue }
                table.append(cells)
            }
            else if line.hasPrefix("- ") { if !para.isEmpty || !table.isEmpty { flush() }; bullets.append(String(line.dropFirst(2))) }
            else { if !bullets.isEmpty || !table.isEmpty { flush() }; para.append(line) }
        }
        flush()
        return out
    }
}
