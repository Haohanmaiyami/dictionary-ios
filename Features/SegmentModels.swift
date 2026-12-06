//
//  SegmentModels.swift
//  DictionaryApp
//
//  The answer of POST /api/segment: Chinese text cut into words. The tokens
//  always add up to exactly the text that was sent.
//

import Foundation

struct SegmentRequest: Codable {
    let text: String
}

struct SegmentToken: Codable, Equatable {
    let text: String
    /// false for punctuation, digits, Latin letters and spaces.
    let isWord: Bool
    /// One pinyin syllable per character, empty for non-words.
    let pinyin: [String]

    enum CodingKeys: String, CodingKey {
        case text
        case isWord = "is_word"
        case pinyin
    }
}

struct SegmentResponse: Codable {
    let tokens: [SegmentToken]
}
