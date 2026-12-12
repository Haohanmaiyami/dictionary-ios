//
//  CharacterIndex.swift
//  DictionaryApp
//
//  Offline index for the search by radical and stroke count. The data is built
//  by Development/build_character_index.py and shipped as CharacterIndex.tsv
//  («иероглиф ⇥ номер ключа ⇥ число черт ⇥ частотность», one character per line).
//

import Foundation
import Combine

struct IndexedCharacter: Identifiable, Hashable {
    let char: String
    /// 1…214, see RadicalCatalog.
    let radical: Int
    /// Total strokes of the whole character.
    let strokes: Int
    /// 0 everyday, 1 less common, 2 rare or archaic (hidden unless asked for).
    let tier: Int

    var id: String { char }
}

@MainActor
final class CharacterIndex: ObservableObject {
    static let shared = CharacterIndex()

    enum LoadState: Equatable {
        case idle, loading, ready, failed
    }

    @Published private(set) var state: LoadState = .idle
    private(set) var all: [IndexedCharacter] = []
    private var byRadical: [Int: [IndexedCharacter]] = [:]
    private var byStrokes: [Int: [IndexedCharacter]] = [:]

    private init() {}

    func loadIfNeeded() {
        guard state == .idle || state == .failed else { return }
        state = .loading
        Task {
            let parsed = await Task.detached(priority: .userInitiated) {
                Self.parse(Self.bundledText())
            }.value
            guard let parsed, !parsed.isEmpty else {
                state = .failed
                return
            }
            all = parsed
            byRadical = Dictionary(grouping: parsed, by: \.radical)
            byStrokes = Dictionary(grouping: parsed, by: \.strokes)
            state = .ready
        }
    }

    /// Characters with the given radical, optionally limited to one stroke count,
    /// ordered by stroke count and then by Unicode.
    func characters(radical: Int, strokes: Int? = nil, includeRare: Bool) -> [IndexedCharacter] {
        let list = visible(byRadical[radical] ?? [], includeRare)
        return Self.sorted(strokes.map { count in list.filter { $0.strokes == count } } ?? list)
    }

    /// Characters with exactly this many strokes (any radical).
    func characters(strokes: Int, includeRare: Bool) -> [IndexedCharacter] {
        Self.sorted(visible(byStrokes[strokes] ?? [], includeRare))
    }

    /// Stroke counts that occur for a radical.
    func strokeCounts(radical: Int, includeRare: Bool) -> [Int] {
        Set(visible(byRadical[radical] ?? [], includeRare).map(\.strokes)).sorted()
    }

    /// Stroke counts that occur in the whole index.
    func allStrokeCounts(includeRare: Bool) -> [Int] {
        byStrokes.compactMap { strokes, list in
            visible(list, includeRare).isEmpty ? nil : strokes
        }.sorted()
    }

    private func visible(_ list: [IndexedCharacter], _ includeRare: Bool) -> [IndexedCharacter] {
        includeRare ? list : list.filter { $0.tier < 2 }
    }

    // MARK: - Loading

    /// By stroke count, then everyday characters first, then by Unicode.
    private static func sorted(_ list: [IndexedCharacter]) -> [IndexedCharacter] {
        list.sorted {
            if $0.strokes != $1.strokes { return $0.strokes < $1.strokes }
            if $0.tier != $1.tier { return $0.tier < $1.tier }
            return ($0.char.unicodeScalars.first?.value ?? 0) < ($1.char.unicodeScalars.first?.value ?? 0)
        }
    }

    nonisolated private static func bundledText() -> String? {
        guard let url = Bundle.main.url(forResource: "CharacterIndex", withExtension: "tsv") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    nonisolated static func parse(_ text: String?) -> [IndexedCharacter]? {
        guard let text else { return nil }
        var result: [IndexedCharacter] = []
        result.reserveCapacity(10_000)
        for line in text.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: "\t")
            guard parts.count >= 3,
                  let radical = Int(parts[1]), let strokes = Int(parts[2]),
                  (1...214).contains(radical), strokes > 0 else { continue }
            let tier = parts.count > 3 ? (Int(parts[3]) ?? 0) : 0
            result.append(IndexedCharacter(char: String(parts[0]), radical: radical,
                                           strokes: strokes, tier: tier))
        }
        return result
    }
}
