//
//  PhotoScanView.swift
//  DictionaryApp
//
//  A photo with the Chinese lines found in it marked by frames.
//  A tap on a frame opens the text of that line.
//

import SwiftUI

struct PhotoScanView: View {
    let image: UIImage
    let lines: [RecognizedLine]
    var onTap: (RecognizedLine) -> Void

    var body: some View {
        GeometryReader { geometry in
            let fitted = Self.fittedRect(imageSize: image.size, in: geometry.size)
            ZStack(alignment: .topLeading) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width, height: geometry.size.height)

                ForEach(lines) { line in
                    let width = max(line.box.width * fitted.width, 28)
                    let height = max(line.box.height * fitted.height, 28)
                    Button {
                        onTap(line)
                    } label: {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Ink.cinnabar.opacity(0.2))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Ink.cinnabar, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .frame(width: width, height: height)
                    .position(
                        x: fitted.minX + line.box.midX * fitted.width,
                        y: fitted.minY + line.box.midY * fitted.height
                    )
                    .accessibilityLabel(line.text)
                }
            }
        }
    }

    static func fittedRect(imageSize: CGSize, in size: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return .zero }
        let scale = min(size.width / imageSize.width, size.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        return CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
    }
}
