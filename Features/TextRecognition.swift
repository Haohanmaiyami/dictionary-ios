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
                request.recognitionLanguages = ["zh-Hans", "zh-Hant"]
                request.usesLanguageCorrection = true

                let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: [])
                    return
                }

                let lines = (request.results ?? []).compactMap { observation -> RecognizedLine? in
                    guard let text = observation.topCandidates(1).first?.string,
                          text.unicodeScalars.contains(where: { $0.properties.isIdeographic })
                    else { return nil }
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
