// SPDX-License-Identifier: GPL-3.0-only
// Experimental artwork laboratory. Operates only on user-selected files.
import SwiftUI
import UniformTypeIdentifiers
import ImageIO
import UIKit

private enum GlyphSlot: String, CaseIterable, Identifiable {
    case flashlight = "Lock Screen · Flashlight"
    case camera = "Lock Screen · Camera"
    case wifi = "Control Center · Wi-Fi"
    case bluetooth = "Control Center · Bluetooth"
    case airplane = "Control Center · Airplane mode"
    case ccFlashlight = "Control Center · Flashlight"

    var id: String { rawValue }
    var filename: String {
        switch self {
        case .flashlight: return "ls-flashlight.png"
        case .camera: return "ls-camera.png"
        case .wifi: return "cc-wifi.png"
        case .bluetooth: return "cc-bluetooth.png"
        case .airplane: return "cc-airplane.png"
        case .ccFlashlight: return "cc-flashlight.png"
        }
    }
}

private enum GlyphLabError: LocalizedError {
    case invalidPNG, sizeLimit, renderFailed
    var errorDescription: String? {
        switch self {
        case .invalidPNG: return "Select a valid single-image PNG."
        case .sizeLimit: return "PNG must be at most 4 MB and 2048 × 2048 pixels."
        case .renderFailed: return "Could not render a replacement PNG."
        }
    }
}

private struct GlyphBitmap {
    let image: UIImage
    let width: Int
    let height: Int
    let name: String

    static func load(_ url: URL) throws -> Self {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let limit = 4 * 1024 * 1024
        let bytes = try file.read(upToCount: limit + 1) ?? Data()
        guard bytes.count <= limit else { throw GlyphLabError.sizeLimit }
        guard let source = CGImageSourceCreateWithData(bytes as CFData, nil),
              let type = CGImageSourceGetType(source),
              type as String == UTType.png.identifier,
              CGImageSourceGetCount(source) == 1,
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int,
              let h = props[kCGImagePropertyPixelHeight] as? Int
        else { throw GlyphLabError.invalidPNG }
        guard (1...2048).contains(w), (1...2048).contains(h) else {
            throw GlyphLabError.sizeLimit
        }
        guard let cg = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw GlyphLabError.invalidPNG
        }
        return Self(image: UIImage(cgImage: cg), width: w, height: h,
                    name: url.lastPathComponent)
    }

    // Center and aspect-fit the replacement in the exact reference pixel canvas.
    // The exported file is a normal RGBA PNG, not a private system asset format.
    func render(replacement: GlyphBitmap) throws -> Data {
        let canvas = CGSize(width: CGFloat(width), height: CGFloat(height))
        let scale = min(canvas.width / CGFloat(replacement.width),
                        canvas.height / CGFloat(replacement.height))
        let size = CGSize(width: CGFloat(replacement.width) * scale,
                          height: CGFloat(replacement.height) * scale)
        let rect = CGRect(x: (canvas.width - size.width) / 2,
                          y: (canvas.height - size.height) / 2,
                          width: size.width, height: size.height)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        format.preferredRange = .standard
        let png = UIGraphicsImageRenderer(size: canvas, format: format).pngData { _ in
            replacement.image.draw(in: rect)
        }
        guard let source = CGImageSourceCreateWithData(png as CFData, nil),
              let cg = CGImageSourceCreateImageAtIndex(source, 0, nil),
              cg.width == width, cg.height == height
        else { throw GlyphLabError.renderFailed }
        return png
    }
}

private struct GlyphPNGDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.png] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw GlyphLabError.invalidPNG
        }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct GlyphLabTool: View {
    private enum InputKind { case reference, replacement }

    @State private var slot: GlyphSlot = .flashlight
    @State private var reference: GlyphBitmap?
    @State private var replacement: GlyphBitmap?
    @State private var output: Data?
    @State private var inputKind: InputKind = .reference
    @State private var importing = false
    @State private var exporting = false
    @State private var message = ""

    var body: some View {
        Form {
            Section("Artwork target") {
                Picker("Target", selection: $slot) {
                    ForEach(GlyphSlot.allCases) { slot in Text(slot.rawValue).tag(slot) }
                }
                Text("Select a reference PNG copied from an authorized export, or use a sample of the same dimensions. No live system asset is accessed.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Import") {
                Button("Choose reference PNG") { inputKind = .reference; importing = true }
                if let reference {
                    Text("\(reference.name) · \(reference.width) × \(reference.height) px")
                        .font(.caption)
                }
                Button("Choose custom PNG") { inputKind = .replacement; importing = true }
                if let replacement {
                    Text("\(replacement.name) · \(replacement.width) × \(replacement.height) px")
                        .font(.caption)
                }
            }
            Section("Preview") {
                HStack(spacing: 16) {
                    preview("Reference", image: reference?.image)
                    preview("Rendered", image: output.flatMap { UIImage(data: $0) })
                }
                Button("Render test artwork") {
                    do {
                        guard let reference, let replacement else { return }
                        output = try reference.render(replacement: replacement)
                        message = "Rendered successfully. Export to inspect the result."
                    } catch { message = error.localizedDescription }
                }
                .disabled(reference == nil || replacement == nil)
                Button("Export test PNG") { exporting = true }.disabled(output == nil)
                if !message.isEmpty { Text(message).font(.footnote) }
            }
            Section("Device compatibility") {
                LabeledContent("Target OS", value: "iOS 27.0.1")
                LabeledContent("Native glyph binding", value: "Unverified")
                LabeledContent("Live apply", value: "Not available")
                Text("Only the selected artwork is processed. Reference files are never modified. The exported PNG is a test artifact, not proof that iOS loads it.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Glyph Lab")
        .onChange(of: slot) { _, _ in
            reference = nil; replacement = nil; output = nil; message = ""
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.png]) { result in
            do {
                let bitmap = try GlyphBitmap.load(result.get())
                switch inputKind {
                case .reference: reference = bitmap
                case .replacement: replacement = bitmap
                }
                output = nil
                message = ""
            } catch { message = error.localizedDescription }
        }
        .fileExporter(isPresented: $exporting,
                      document: output.map { GlyphPNGDocument(data: $0) },
                      contentType: .png,
                      defaultFilename: slot.filename) { result in
            switch result {
            case .success: message = "Test PNG exported."
            case .failure(let error): message = error.localizedDescription
            }
        }
    }

    private func preview(_ label: String, image: UIImage?) -> some View {
        VStack {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Color.gray.opacity(0.18))
                if let image {
                    Image(uiImage: image).resizable().scaledToFit().padding(16)
                } else {
                    Image(systemName: "photo").foregroundStyle(.secondary)
                }
            }
            .frame(height: 110)
            Text(label).font(.caption)
        }
        .frame(maxWidth: .infinity)
    }
}
