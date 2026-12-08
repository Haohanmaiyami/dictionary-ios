//
//  ScanInbox.swift
//  DictionaryApp
//
//  Hands the text read by the camera to the AI translation screen:
//  the scanner puts it here, the AI tab takes it and clears it.
//

import Combine
import SwiftUI

@MainActor
final class ScanInbox: ObservableObject {
    static let shared = ScanInbox()

    /// Chinese text from the camera that waits to be put into the AI field.
    @Published var textForAI: String?

    private init() {}
}
