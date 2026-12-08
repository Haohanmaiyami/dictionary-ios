//
//  TextRecognition.swift
//  DictionaryApp
//
//  Reads Chinese text from a photo on the device (Apple Vision).
//  The picture never leaves the phone; only text the person sends to the
//  AI tab is sent to the server, like typed text.
//

import UIKit
import Vision

struct RecognizedLine: Identifiable {
    let id = UUID()
    let text: String
    /// Position in the picture, 0...1, origin in the top-left corner.
    let box: CGRect
}

enum TextRecognition {
    static func lines(in image: UIImage) async -> [RecognizedLine] {
        guard let cgImage = image.cgImage else { return [] }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                // Russian and English are read too, so the Russian half of a line
                // is not forced into Chinese-looking noise; it is dropped afterwards.
                let supported = (try? request.supportedRecognitionLanguages()) ?? []
                let wanted = ["zh-Hans", "zh-Hant", "ru-RU", "en-US"].filter { supported.contains($0) }
                request.recognitionLanguages = wanted.isEmpty ? ["zh-Hans", "zh-Hant"] : wanted
                request.usesLanguageCorrection = true

                let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: [])
                    return
                }

                let lines = (request.results ?? []).compactMap { observation -> RecognizedLine? in
                    guard let raw = observation.topCandidates(1).first?.string else { return nil }
                    let pieces = ChineseText.segments(in: raw)
                    guard !pieces.isEmpty else { return nil }
                    let text = pieces.joined(separator: " ")
                    let b = observation.boundingBox
                    // Vision counts from the bottom-left corner; flip to the top-left.
                    let box = CGRect(x: b.minX, y: 1 - b.maxY, width: b.width, height: b.height)
                    return RecognizedLine(text: text, box: box)
                }
                continuation.resume(returning: readingOrder(lines))
            }
        }
    }

    /// Top to bottom; lines at about the same height go left to right.
    static func readingOrder(_ lines: [RecognizedLine]) -> [RecognizedLine] {
        lines.sorted { a, b in
            let tolerance = min(a.box.height, b.box.height) * 0.5
            if abs(a.box.midY - b.box.midY) > tolerance {
                return a.box.midY < b.box.midY
            }
            return a.box.minX < b.box.minX
        }
    }
}

extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}


/// Keeps the Chinese in a scanned line and drops the rest (the Russian
/// translation that often stands next to it, Latin letters, bullets).
enum ChineseText {
    private static let bullets = CharacterSet.whitespacesAndNewlines
        .union(CharacterSet(charactersIn: "•·*-–—―_"))
    private static let edges = bullets
        .union(CharacterSet(charactersIn: "«»《》\"“”‘’()[]<>|/\\.,;:!?…。，、？！：；（）【】「」『』"))

    private static func isForeignLetter(_ scalar: Unicode.Scalar) -> Bool {
        scalar.properties.isAlphabetic && !scalar.properties.isIdeographic
    }

    private static func hasIdeograph(_ text: String) -> Bool {
        text.unicodeScalars.contains { $0.properties.isIdeographic }
    }

    /// The Chinese pieces of one line, each trimmed. A line with no Chinese gives none.
    static func segments(in line: String) -> [String] {
        var pieces: [String] = []
        var current = String.UnicodeScalarView()
        var sawForeign = false

        for scalar in line.unicodeScalars {
            if isForeignLetter(scalar) {
                sawForeign = true
                if !current.isEmpty {
                    pieces.append(String(current))
                    current = String.UnicodeScalarView()
                }
            } else {
                current.append(scalar)
            }
        }
        if !current.isEmpty { pieces.append(String(current)) }

        return pieces.compactMap { piece in
            var text = piece.trimmingCharacters(in: sawForeign ? edges : bullets)
            // A dash between the Chinese and the Russian is read as the character 一.
            if sawForeign, text.hasSuffix("一") {
                let before = text.dropLast().unicodeScalars.last
                if let before, ("0"..."9").contains(Character(before)) {
                    text = String(text.dropLast()).trimmingCharacters(in: edges)
                }
            }
            return hasIdeograph(text) ? text : nil
        }
    }

    /// The Chinese lines of a whole block of text.
    static func lines(in block: String) -> [String] {
        block.components(separatedBy: .newlines).flatMap { segments(in: $0) }
    }
}
