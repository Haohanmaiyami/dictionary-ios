//
//  WenLink.swift
//  Shared by the app and the «Слово дня» widget: wenapp://word?h=爱
//

import Foundation

enum WenLink {
    static let scheme = "wenapp"

    static func word(_ hanzi: String) -> URL? {
        var components = URLComponents()
        components.scheme = scheme
        components.host = "word"
        components.queryItems = [URLQueryItem(name: "h", value: hanzi)]
        return components.url
    }

    /// The word a widget link asks for; anything else is ignored.
    static func word(from url: URL) -> String? {
        guard url.scheme == scheme, url.host == "word",
              let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "h" })?.value else { return nil }
        let word = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty, word.count <= 16 else { return nil }
        return word
    }
}
