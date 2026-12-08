//
//  LiveTextScanner.swift
//  DictionaryApp
//
//  The live camera (VisionKit): every block of Chinese text is framed,
//  a tap on a frame reports that block. Works on the device only; the
//  simulator has no camera.
//

import Combine
import SwiftUI
import VisionKit

@MainActor
final class LiveScannerController: ObservableObject {
    /// The blocks in view now; the scanner reports every change to its delegate.
    fileprivate var items: [RecognizedItem] = []

    /// All text blocks in view now, top to bottom, left to right.
    func allText() -> String {
        let blocks = items.compactMap { item -> (text: String, point: CGPoint)? in
            guard case let .text(text) = item else { return nil }
            return (text.transcript, text.bounds.topLeft)
        }
        let sorted = blocks.sorted { a, b in
            if abs(a.point.y - b.point.y) > 12 { return a.point.y < b.point.y }
            return a.point.x < b.point.x
        }
        return sorted.flatMap { ChineseText.lines(in: $0.text) }.joined(separator: "\n")
    }
}

struct LiveTextScanner: UIViewControllerRepresentable {
    @ObservedObject var controller: LiveScannerController
    var onTapText: (String) -> Void

    /// Chinese first; Russian and English are read as well so that they
    /// are not mistaken for Chinese noise (the sheet shows the Chinese only).
    static var languages: [String] {
        let supported = DataScannerViewController.supportedTextRecognitionLanguages
        let wanted = ["zh-Hans", "zh-Hant", "ru-RU", "en-US"].filter { supported.contains($0) }
        return wanted.isEmpty ? ["zh-Hans", "zh-Hant"] : wanted
    }

    static var isReady: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.text(languages: Self.languages)],
            qualityLevel: .accurate,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        context.coordinator.onTapText = onTapText
        if !scanner.isScanning {
            try? scanner.startScanning()
        }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator { Coordinator(controller: controller, onTapText: onTapText) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onTapText: (String) -> Void
        private let controller: LiveScannerController

        init(controller: LiveScannerController, onTapText: @escaping (String) -> Void) {
            self.controller = controller
            self.onTapText = onTapText
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            controller.items = allItems
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            controller.items = allItems
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didRemove removedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            controller.items = allItems
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            if case let .text(text) = item {
                onTapText(text.transcript)
            }
        }
    }
}
