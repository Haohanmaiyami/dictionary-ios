//
//  FavoritesExport.swift
//  DictionaryApp
//
//  Exports the favourites to a file: CSV for Excel and Numbers, or a TXT
//  that Anki imports as a deck (front: word, back: pinyin and translation).
//

import SwiftUI

struct ExportFile: Identifiable {
    let id = UUID()
    let url: URL
}

enum FavoritesExport {
    enum Format {
        case csv, anki

        var fileName: String {
            switch self {
            case .csv: return "wen-favorites.csv"
            case .anki: return "wen-favorites-anki.txt"
            }
        }
    }

    private struct Row {
        let word: String
        let pinyin: String
        let translation: String
    }

    private static func rows(_ items: [SavedEntry]) -> [Row] {
        items.map { saved in
            let entry = saved.toEntry()
            let translation = WordSharing.gloss(of: entry, limit: 500)
            return Row(word: entry.displayHeadword,
                       pinyin: entry.displayPinyin ?? "",
                       translation: translation)
        }
    }

    static func makeFile(from items: [SavedEntry], format: Format) throws -> URL {
        let text: String
        switch format {
        case .csv: text = csv(rows(items))
        case .anki: text = anki(rows(items))
        }
        let directory = FileManager.default.temporaryDirectory
        let url = directory.appendingPathComponent(format.fileName)
        try? FileManager.default.removeItem(at: url)
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    // MARK: CSV

    private static func csv(_ rows: [Row]) -> String {
        func field(_ value: String) -> String {
            let flat = value.replacingOccurrences(of: "\n", with: " ")
            return "\"" + flat.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        var lines = [["Иероглифы", "Пиньинь", "Перевод"].map(field).joined(separator: ",")]
        for row in rows {
            lines.append([row.word, row.pinyin, row.translation].map(field).joined(separator: ","))
        }
        // The byte order mark makes Excel read the file as UTF-8.
        return "\u{FEFF}" + lines.joined(separator: "\r\n") + "\r\n"
    }

    // MARK: Anki

    private static func anki(_ rows: [Row]) -> String {
        func html(_ value: String) -> String {
            value.replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\t", with: " ")
                .replacingOccurrences(of: "\n", with: " ")
        }
        var lines = ["#separator:tab", "#html:true", "#columns:Front\tBack"]
        for row in rows {
            var back = row.translation.isEmpty ? "" : html(row.translation)
            if !row.pinyin.isEmpty {
                back = html(row.pinyin) + (back.isEmpty ? "" : "<br>" + back)
            }
            lines.append(html(row.word) + "\t" + back)
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
