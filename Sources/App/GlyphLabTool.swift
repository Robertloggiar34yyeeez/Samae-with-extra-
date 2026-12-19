import SwiftUI
import UIKit
import CryptoKit
import UniformTypeIdentifiers
import ImageIO
import Darwin

private struct CalculatorProbeResult {
    let details: String
    let icon: UIImage?
}

struct GlyphLabTool: View {
    private static let bundlePath = "/System/Library/ControlCenter/Bundles/CalculatorModule.bundle"
    @State private var report = "Not tested on this device."
    @State private var stockIcon: UIImage?
    @State private var imported: UIImage?
    @State private var importing = false
    @State private var monochrome = false
    @State private var importMessage = ""
    @State private var exportURL: URL?
    @State private var exportMessage = ""
    @State private var swapReport = "Not run."
    @State private var swappedIcon: UIImage?
    @State private var fieldReport = "Not run."
    @State private var fieldIcon: UIImage?
    @State private var nativeEligibility = "Not checked."

    var body: some View {
        Form {
            Section("Stock Calculator module") {
                LabeledContent("iOS", value: UIDevice.current.systemVersion)
                LabeledContent("Asset", value: "AppIcon")
                Button("Inspect stock catalog") {
                    let result = inspect()
                    report = result.details
                    stockIcon = result.icon
                }
                Text(report).font(.footnote.monospaced()).textSelection(.enabled)
                if let stockIcon {
                    HStack {
                        Text("Stock rendition")
                        Spacer()
                        Image(uiImage: stockIcon).renderingMode(.original).resizable()
                            .scaledToFit().frame(width: 50, height: 96)
                    }
                }
                ShareLink(item: report) { Label("Share diagnostic", systemImage: "square.and.arrow.up") }
                Button("Prepare original catalog export") { prepareCatalogExport() }
                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label("Share original Assets.car", systemImage: "square.and.arrow.up")
                    }
                }
                if !exportMessage.isEmpty {
                    Text(exportMessage).font(.footnote.monospaced()).textSelection(.enabled)
                }
            }
            Section("Replacement field test (app-local)") {
                Button("Apply test replacement") { runFieldTest(restore: false) }
                Button("Restore Stock") { runFieldTest(restore: true) }
                Text(fieldReport).font(.footnote.monospaced()).textSelection(.enabled)
                if let fieldIcon {
                    HStack {
                        Text("Active test glyph")
                        Spacer()
                        Image(uiImage: fieldIcon).renderingMode(.original).resizable()
                            .scaledToFit().frame(width: 50, height: 96)
                    }
                }
                ShareLink(item: fieldReport) {
                    Label("Share field test report", systemImage: "square.and.arrow.up")
                }
                Text("Uses a persistent app-owned backup and active catalog. Restore Stock is for this test copy only. Native Control Center is unchanged.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Compiled catalog test") {
                Button("Test catalog substitution") { testCatalogSubstitution() }
                Text(swapReport).font(.footnote.monospaced()).textSelection(.enabled)
                if let swappedIcon {
                    HStack {
                        Text("Resolved from replacement catalog")
                        Spacer()
                        Image(uiImage: swappedIcon).renderingMode(.original).resizable()
                            .scaledToFit().frame(width: 50, height: 96)
                    }
                }
                ShareLink(item: swapReport) {
                    Label("Share substitution report", systemImage: "square.and.arrow.up")
                }
                Text("Tests the compiled compass catalog in an isolated resource bundle. Does not change the native control.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Test artwork") {
                Toggle("Monochrome", isOn: $monochrome)
                Button("Import PNG, JPEG or HEIF") { importing = true }
                if let art = replacementArtwork {
                    HStack {
                        Text("Prepared 3× rendition")
                        Spacer()
                        Image(uiImage: art).renderingMode(.original).resizable()
                            .scaledToFit().frame(width: 50, height: 96)
                    }
                    Text("75 × 144 px · test asset only").font(.caption).foregroundStyle(.secondary)
                }
                if !importMessage.isEmpty { Text(importMessage).font(.footnote) }
                Button("Reset to supplied compass") { imported = nil; importMessage = "" }
            }
            Section("Device modification") {
                Button("Check native write eligibility") { checkNativeEligibility() }
                Text(nativeEligibility).font(.footnote.monospaced()).textSelection(.enabled)
                ShareLink(item: nativeEligibility) {
                    Label("Share native eligibility report", systemImage: "square.and.arrow.up")
                }
                LabeledContent("Native replacement", value: "Not available")
                Text("This build reads the real Calculator module using normal file and UIKit APIs. It does not write system assets or claim that Control Center displays the test artwork.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Calculator CC Test")
        .fileImporter(isPresented: $importing, allowedContentTypes: [.image]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let file = try FileHandle(forReadingFrom: url)
                defer { try? file.close() }
                let maxSize = 8 * 1024 * 1024
                let data = try file.read(upToCount: maxSize + 1) ?? Data()
                guard data.count <= maxSize,
                      let source = CGImageSourceCreateWithData(data as CFData, nil),
                      let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                      let w = props[kCGImagePropertyPixelWidth] as? Int,
                      let h = props[kCGImagePropertyPixelHeight] as? Int,
                      (1...4096).contains(w), (1...4096).contains(h),
                      let cg = CGImageSourceCreateImageAtIndex(source, 0, nil)
                else {
                    importMessage = "Choose a valid image under 8 MB and 4096 × 4096 pixels."
                    return
                }
                imported = UIImage(cgImage: cg)
                importMessage = "Image imported. Stock catalog unchanged."
            } catch {
                importMessage = error.localizedDescription
            }
        }
    }

    private func checkNativeEligibility() {
        let path = Self.bundlePath + "/Assets.car"
        var lines = ["iOS " + UIDevice.current.systemVersion, "Catalog: " + path]
        var readOnly: Bool?
        do {
            let values = try URL(fileURLWithPath: path).resourceValues(forKeys: [.volumeIsReadOnlyKey])
            readOnly = values.volumeIsReadOnly
            if let readOnly {
                lines.append("Read-only mount: " + (readOnly ? "YES" : "NO"))
            } else {
                lines.append("Read-only mount: UNKNOWN")
            }
        } catch {
            lines.append("Mount inspection unavailable: " + error.localizedDescription)
        }
        let accessStatus = path.withCString { Darwin.access($0, W_OK) }
        let accessError = errno
        if accessStatus == 0 {
            lines.append("Ordinary write permission query: ALLOWED")
        } else {
            lines.append("Ordinary write permission query: DENIED (" + String(cString: strerror(accessError)) + ")")
        }
        if readOnly != false || accessStatus != 0 {
            lines.append("Native application blocked or unverified.")
        } else {
            lines.append("Permission query passed; actual write and system integrity are still unverified.")
        }
        lines.append("No writable file handle opened. No system data modified.")
        nativeEligibility = lines.joined(separator: "\n")
    }

    private func fieldDigest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func verifiedFieldRead(_ url: URL) throws -> Data {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let limit = 16 * 1024 * 1024
        let data = try handle.read(upToCount: limit + 1) ?? Data()
        guard (8...limit).contains(data.count),
              data.prefix(8) == Data("BOMStore".utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return data
    }

    private func runFieldTest(restore: Bool) {
        fieldIcon = nil
        var lines = [restore ? "Restore Stock — app-local" : "Apply replacement — app-local"]
        let expected = "583d1615ccd5d7e7c01cbaa82ba2cd8bdedd4e42f8dd9180158fe14b1eab067a"
        let stockURL = URL(fileURLWithPath: Self.bundlePath, isDirectory: true).appendingPathComponent("Assets.car")
        do {
            let fm = FileManager.default
            let root = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                  appropriateFor: nil, create: true)
                .appendingPathComponent("CalculatorCatalogFieldTest", isDirectory: true)
            try fm.createDirectory(at: root, withIntermediateDirectories: true)
            let backupURL = root.appendingPathComponent("VerifiedStock.car")
            let activeURL = root.appendingPathComponent("Active.car")
            let realStock = try verifiedFieldRead(stockURL)
            guard fieldDigest(realStock) == expected else {
                fieldReport = "ABORT: stock catalog does not match the verified device baseline. Nothing written."
                return
            }
            // Never replace an existing stock backup.
            if !fm.fileExists(atPath: backupURL.path) {
                try realStock.write(to: backupURL, options: .withoutOverwriting)
            }
            let backup = try verifiedFieldRead(backupURL)
            guard fieldDigest(backup) == expected, backup == realStock else {
                fieldReport = "ABORT: existing backup does not match stock. Nothing activated."
                return
            }
            lines.append("Backup SHA-256: " + fieldDigest(backup))
            lines.append("Backup verified: YES")
            let before = fm.fileExists(atPath: activeURL.path) ? try verifiedFieldRead(activeURL) : backup
            let desired: Data
            if restore {
                desired = backup
            } else {
                guard let resource = Bundle.main.resourceURL else { throw CocoaError(.fileNoSuchFile) }
                desired = try verifiedFieldRead(resource.appendingPathComponent("CalculatorCompass.bundle/Assets.car"))
                guard desired != backup else { throw CocoaError(.fileReadCorruptFile) }
            }
            // Validate candidate via UIKit in a unique, app-owned test bundle before activation.
            let temp = fm.temporaryDirectory.appendingPathComponent("CalcField-" + UUID().uuidString, isDirectory: true)
            try fm.createDirectory(at: temp, withIntermediateDirectories: true)
            let preflight = try makeTestBundle(root: temp, name: "Preflight", bytes: desired)
            guard let preflightIcon = UIImage(named: "AppIcon", in: preflight, compatibleWith: nil),
                  let pixels = preflightIcon.cgImage, pixels.width == 75, pixels.height == 144 else {
                fieldReport = "ABORT: candidate AppIcon did not resolve at 75 × 144. Active copy unchanged."
                return
            }
            if restore, UIImage(named: "SettingsIcon", in: preflight, compatibleWith: nil) == nil {
                fieldReport = "ABORT: stock SettingsIcon did not resolve. Active copy unchanged."
                return
            }
            do {
                try desired.write(to: activeURL, options: .atomic)
                let active = try verifiedFieldRead(activeURL)
                guard active == desired else { throw CocoaError(.fileReadCorruptFile) }
                let bundle = try makeTestBundle(root: temp, name: "Active", bytes: active)
                guard let image = UIImage(named: "AppIcon", in: bundle, compatibleWith: nil) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                if restore, UIImage(named: "SettingsIcon", in: bundle, compatibleWith: nil) == nil {
                    throw CocoaError(.fileReadCorruptFile)
                }
                lines.append("Active SHA-256: " + fieldDigest(active))
                lines.append("Active AppIcon: RESOLVED")
                lines.append("Active SettingsIcon: " + (UIImage(named: "SettingsIcon", in: bundle, compatibleWith: nil) == nil ? "NOT INCLUDED" : "RESOLVED"))
                lines.append("Exact stock restored: " + (active == backup ? "YES" : "NO"))
                lines.append("On-device stock unchanged: " + (try verifiedFieldRead(stockURL) == backup ? "YES" : "NO"))
                lines.append("Native Control Center unchanged.")
                fieldIcon = image
                fieldReport = lines.joined(separator: "\n")
            } catch {
                do {
                    try before.write(to: activeURL, options: .atomic)
                    let restored = try verifiedFieldRead(activeURL)
                    lines.append("Activation failed. Previous test catalog restored: " + (restored == before ? "YES" : "NO"))
                } catch {
                    lines.append("Rollback verification failed: " + error.localizedDescription)
                }
                fieldReport = lines.joined(separator: "\n")
            }
        } catch {
            lines.append("ABORT: " + error.localizedDescription)
            fieldReport = lines.joined(separator: "\n")
        }
    }

    private func testCatalogSubstitution() {
        swappedIcon = nil
        var lines = [String("iOS " + UIDevice.current.systemVersion)]
        do {
            let stock = URL(fileURLWithPath: Self.bundlePath, isDirectory: true).appendingPathComponent("Assets.car")
            let original = try Data(contentsOf: stock)
            guard !original.isEmpty, original.count <= 16 * 1024 * 1024 else {
                swapReport = "Unexpected original catalog size."
                return
            }
            guard let resources = Bundle.main.resourceURL else {
                swapReport = "App resources unavailable."
                return
            }
            let candidateURL = resources.appendingPathComponent("CalculatorCompass.bundle").appendingPathComponent("Assets.car")
            let candidate = try Data(contentsOf: candidateURL)
            guard !candidate.isEmpty, candidate.count <= 16 * 1024 * 1024 else {
                swapReport = "Invalid compiled candidate size."
                return
            }
            let root = FileManager.default.temporaryDirectory.appendingPathComponent("CalculatorProbe-" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            let baseline = try makeTestBundle(root: root, name: "Original", bytes: original)
            let replacement = try makeTestBundle(root: root, name: "Replacement", bytes: candidate)
            let before = UIImage(named: "AppIcon", in: baseline, compatibleWith: nil)
            let after = UIImage(named: "AppIcon", in: replacement, compatibleWith: nil)
            lines.append("Original app-local catalog: " + (before == nil ? "NOT RESOLVED" : "RESOLVED"))
            lines.append("Replacement app-local catalog: " + (after == nil ? "NOT RESOLVED" : "RESOLVED"))
            if let cg = after?.cgImage { lines.append("Replacement pixels: \(cg.width) × \(cg.height)") }
            let originalHash = SHA256.hash(data: original).map { String(format: "%02x", $0) }.joined()
            let candidateHash = SHA256.hash(data: candidate).map { String(format: "%02x", $0) }.joined()
            lines.append("Original SHA-256: \(originalHash)")
            lines.append("Candidate SHA-256: \(candidateHash)")
            lines.append("Catalog bytes differ: " + (candidate != original ? "YES" : "NO"))
            let check = try Data(contentsOf: stock)
            lines.append("Stock catalog unchanged: " + (check == original ? "YES" : "NO"))
            let originalSettings = UIImage(named: "SettingsIcon", in: baseline, compatibleWith: nil)
            let newSettings = UIImage(named: "SettingsIcon", in: replacement, compatibleWith: nil)
            lines.append("Original SettingsIcon: " + (originalSettings == nil ? "NOT RESOLVED" : "RESOLVED"))
            lines.append("Candidate SettingsIcon: " + (newSettings == nil ? "NOT INCLUDED" : "RESOLVED"))
            lines.append("Only the compiled AppIcon is included; full catalog preservation is not tested.")
            lines.append("Native Control Center: unchanged.")
            swappedIcon = after
            swapReport = lines.joined(separator: "\n")
        } catch {
            lines.append("Test failed: \(error.localizedDescription)")
            swapReport = lines.joined(separator: "\n")
        }
    }

    private func makeTestBundle(root: URL, name: String, bytes: Data) throws -> Bundle {
        let directory = root.appendingPathComponent(name + ".bundle", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let info: [String: String] = [
            "CFBundleIdentifier": "com.hitori.samae.calctest." + UUID().uuidString,
            "CFBundleName": name,
            "CFBundlePackageType": "BNDL",
            "CFBundleVersion": "1",
            "CFBundleInfoDictionaryVersion": "6.0"
        ]
        let plist = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try plist.write(to: directory.appendingPathComponent("Info.plist"), options: .atomic)
        try bytes.write(to: directory.appendingPathComponent("Assets.car"), options: .atomic)
        guard let bundle = Bundle(url: directory) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return bundle
    }

    private func prepareCatalogExport() {
        exportURL = nil
        exportMessage = ""
        let original = URL(fileURLWithPath: Self.bundlePath, isDirectory: true)
            .appendingPathComponent("Assets.car")
        do {
            let input = try FileHandle(forReadingFrom: original)
            defer { try? input.close() }
            let maximum = 16 * 1024 * 1024
            let bytes = try input.read(upToCount: maximum + 1) ?? Data()
            guard !bytes.isEmpty, bytes.count <= maximum else {
                exportMessage = "Export refused: unexpected catalog size."
                return
            }
            let hash = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
            let expected = "583d1615ccd5d7e7c01cbaa82ba2cd8bdedd4e42f8dd9180158fe14b1eab067a"
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent("CalculatorCatalog-" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let destination = directory.appendingPathComponent("CalculatorModule-Assets.car")
            try bytes.write(to: destination, options: .atomic)
            let copy = try Data(contentsOf: destination)
            guard copy == bytes else {
                exportMessage = "Export verification failed."
                return
            }
            exportURL = destination
            let match = hash == expected ? "Matches supplied 27.0.1 diagnostic." : "Different from supplied diagnostic; keep separate."
            exportMessage = "\(bytes.count) bytes\nSHA-256: \(hash)\n\(match)\nRead-only original verified. Use Share to save to Files."
        } catch {
            exportMessage = "Export failed: \(error.localizedDescription)"
        }
    }

    private func inspect() -> CalculatorProbeResult {
        let url = URL(fileURLWithPath: Self.bundlePath, isDirectory: true)
        let catalog = url.appendingPathComponent("Assets.car")
        var lines = ["iOS \(UIDevice.current.systemVersion)", "Scale: \(UIScreen.main.scale)×", "Catalog: \(catalog.path)"]
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: catalog.path)
            let count = (attributes[.size] as? NSNumber)?.intValue ?? 0
            lines.append("File size: \(count) bytes")
            if count > 0 && count <= 16 * 1024 * 1024 {
                let data = try Data(contentsOf: catalog)
                let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
                lines.append("Read: SUCCESS")
                lines.append("SHA-256: \(digest)")
            } else {
                lines.append("Read: skipped (unexpected size)")
            }
        } catch {
            lines.append("Read: FAILED — \(error.localizedDescription)")
        }
        var image: UIImage?
        if let bundle = Bundle(url: url) {
            lines.append("Bundle identifier: \(bundle.bundleIdentifier ?? "unavailable")")
            image = UIImage(named: "AppIcon", in: bundle, compatibleWith: nil)
            if let image {
                lines.append("UIKit AppIcon: SUCCESS")
                if let cg = image.cgImage {
                    lines.append("Pixels: \(cg.width) × \(cg.height)")
                }
                lines.append("Image scale: \(image.scale)×")
            } else {
                lines.append("UIKit AppIcon: NOT RESOLVED")
            }
        } else {
            lines.append("Bundle: NOT RESOLVED")
        }
        lines.append("No write attempted; actual CC binding remains unverified.")
        return CalculatorProbeResult(details: lines.joined(separator: "\n"), icon: image)
    }

    private var replacementArtwork: UIImage? {
        if let imported {
            let canvas = CGSize(width: 75, height: 144)
            let fit = min(canvas.width / imported.size.width, canvas.height / imported.size.height)
            let size = CGSize(width: imported.size.width * fit, height: imported.size.height * fit)
            let rect = CGRect(x: (canvas.width - size.width) / 2, y: (canvas.height - size.height) / 2, width: size.width, height: size.height)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = false
            return UIGraphicsImageRenderer(size: canvas, format: format).image { _ in
                if monochrome {
                    imported.withTintColor(.white, renderingMode: .alwaysOriginal).draw(in: rect)
                } else {
                    imported.draw(in: rect)
                }
            }
        }
        let encoded = monochrome ? Self.templatePNG : Self.colorPNG
        return Data(base64Encoded: encoded).flatMap { UIImage(data: $0) }
    }
    private static let colorPNG = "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"
    private static let templatePNG = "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"
}
