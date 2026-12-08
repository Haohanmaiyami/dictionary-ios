//
//  ScannerView.swift
//  DictionaryApp
//
//  The camera screen: a live view that frames Chinese text, a photo from
//  the library, and «Всё в перевод» that sends all the text to the AI tab.
//  A tap on a frame opens the words of that block with a card for each.
//

import AVFoundation
import PhotosUI
import SwiftUI
import VisionKit

struct ScannerView: View {
    /// Receives all the text read; the screen closes right after.
    var onTranslate: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var controller = LiveScannerController()

    @State private var pickerItem: PhotosPickerItem?
    @State private var photo: UIImage?
    @State private var photoLines: [RecognizedLine] = []
    @State private var isRecognizing = false
    @State private var scanned: ScannedText?
    @State private var emptyNotice = false

    /// Something to point at: a photo, or the live camera.
    private var hasSource: Bool { photo != nil || LiveTextScanner.isReady }

    private var cameraDenied: Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        return status == .denied || status == .restricted
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let photo {
                PhotoScanView(image: photo, lines: photoLines) { line in
                    scanned = ScannedText(text: line.text)
                }
                .ignoresSafeArea(edges: .bottom)
            } else if LiveTextScanner.isReady {
                LiveTextScanner(controller: controller) { text in
                    scanned = ScannedText(text: text)
                }
                .ignoresSafeArea()
            } else {
                unavailable
            }

            VStack(spacing: 0) {
                topBar
                Spacer()
                bottomBar
            }

            if isRecognizing {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $scanned) { item in
            ScannedTextSheet(scanned: item) { text in
                scanned = nil
                send(text)
            }
        }
        .onChange(of: pickerItem) { item in
            guard let item else { return }
            Task { await load(item) }
        }
        .alert("Текст не найден", isPresented: $emptyNotice) {
            Button("ОК", role: .cancel) {}
        } message: {
            Text("Наведите камеру на китайский текст или выберите другое фото.")
        }
    }

    // MARK: Parts

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.black.opacity(0.5)))
            }
            .accessibilityLabel("Закрыть")

            Spacer()

            if hasSource {
                Text(photo == nil ? "Нажмите на подсвеченный текст" : "Нажмите на рамку")
                    .font(InkFont.serif(14, relativeTo: .subheadline))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(height: 34)
                    .background(Capsule().fill(Color.black.opacity(0.5)))
            }

            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            if photo != nil {
                barButton(title: "Камера", systemImage: "camera") {
                    photo = nil
                    photoLines = []
                }
            } else {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    barLabel(title: "Фото", systemImage: "photo.on.rectangle")
                }
            }

            Spacer(minLength: 0)

            if hasSource {
            Button {
                translateAll()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Text("Всё в перевод")
                }
                .font(InkFont.serif(16, .semibold, relativeTo: .body))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .frame(minHeight: 48)
                .background(Capsule().fill(Ink.cinnabar))
            }
            .accessibilityHint("Отправить весь найденный текст в ИИ-перевод")
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private func barButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            barLabel(title: title, systemImage: systemImage)
        }
    }

    private func barLabel(title: String, systemImage: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
            Text(title)
        }
        .font(InkFont.serif(15, .medium, relativeTo: .subheadline))
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        .background(Capsule().fill(Color.black.opacity(0.55)))
        .overlay(Capsule().stroke(Color.white.opacity(0.4), lineWidth: 1))
    }

    private var unavailable: some View {
        VStack(spacing: 14) {
            Image(systemName: "camera.metering.unknown")
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.7))
            Text(cameraDenied ? "Нет доступа к камере" : "Камера недоступна")
                .font(InkFont.serif(20, .semibold, relativeTo: .title3))
                .foregroundStyle(.white)
            Text(cameraDenied
                 ? "Разрешите доступ в Настройках или выберите фото из галереи."
                 : "На этом устройстве живая камера не работает. Выберите фото из галереи.")
                .font(InkFont.serif(15, relativeTo: .subheadline))
                .foregroundStyle(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            if cameraDenied {
                Button("Открыть Настройки") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .foregroundStyle(Ink.cinnabar)
                .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 32)
    }

    // MARK: Actions

    private func load(_ item: PhotosPickerItem) async {
        isRecognizing = true
        defer {
            isRecognizing = false
            pickerItem = nil
        }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        let lines = await TextRecognition.lines(in: image)
        photo = image
        photoLines = lines
        if lines.isEmpty { emptyNotice = true }
    }

    private func translateAll() {
        let text: String
        if photo != nil {
            text = photoLines.map(\.text).joined(separator: "\n")
        } else {
            text = controller.allText()
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            emptyNotice = true
            return
        }
        send(text)
    }

    private func send(_ text: String) {
        onTranslate(text)
        dismiss()
    }
}
