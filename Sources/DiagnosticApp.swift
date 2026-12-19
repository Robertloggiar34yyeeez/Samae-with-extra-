import SwiftUI
import UniformTypeIdentifiers
import Foundation
import CryptoKit
import UIKit

@main
struct DiagnosticApp: App {
    var body: some Scene {
        WindowGroup { Dashboard() }
    }
}

struct Check: Codable, Identifiable {
    var id: String
    var name: String
    var passed: Bool
    var detail: String
}

struct Report: Codable {
    let schemaVersion = 1
    let scope = "Ordinary app diagnostics only; no privileged testing"
    var generatedAt: Date
    var system: String
    var osVersion: String
    var runtime: String
    var platform: String
    var checks: [Check]
    let kernelAccess = "Not tested"
}

enum DiagnosticEngine {
    static func runFileChecks() -> [Check] {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent("diagnostic-" + UUID().uuidString, isDirectory: true)
        let active = folder.appendingPathComponent("fixture.bin")
        let backup = folder.appendingPathComponent("backup.bin")
        let original = Data("KRW2 diagnostic: original fixture".utf8)
        let replacement = Data("KRW2 diagnostic: replacement fixture".utf8)
        var results: [Check] = []
        func record(_ id: String, _ name: String, _ passed: Bool, _ detail: String) {
            results.append(Check(id: id, name: name, passed: passed, detail: detail))
        }
        func hash(_ data: Data) -> String {
            SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
        var stage = ("write", "Create and read fixture")
        do {
            try fm.createDirectory(at: folder, withIntermediateDirectories: false)
            try original.write(to: active, options: .atomic)
            let read = try Data(contentsOf: active)
            record(stage.0, stage.1, read == original, "Generated data in app temporary storage.")
            stage = ("backup", "Backup integrity")
            try fm.copyItem(at: active, to: backup)
            let originalHash = hash(original)
            let backupHash = hash(try Data(contentsOf: backup))
            record(stage.0, stage.1, originalHash == backupHash, "SHA-256: " + backupHash)
            stage = ("replace", "Replace fixture")
            try replacement.write(to: active, options: .atomic)
            let changed = try Data(contentsOf: active)
            record(stage.0, stage.1, changed == replacement, "Only the generated fixture was changed.")
            stage = ("restore", "Restore fixture")
            try Data(contentsOf: backup).write(to: active, options: .atomic)
            let restoredHash = hash(try Data(contentsOf: active))
            record(stage.0, stage.1, restoredHash == originalHash, "SHA-256: " + restoredHash)
        } catch {
            record(stage.0, stage.1, false, "App-local operation failed: " + (error as NSError).domain + " / " + String((error as NSError).code))
        }
        do {
            if fm.fileExists(atPath: folder.path) { try fm.removeItem(at: folder) }
            record("cleanup", "Remove test files", !fm.fileExists(atPath: folder.path), "Temporary diagnostic folder removed.")
        } catch {
            record("cleanup", "Remove test files", false, "Temporary folder cleanup failed.")
        }
        return results
    }
}

struct JSONReport: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data = Data()) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let content = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        data = content
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct Dashboard: View {
    @State private var report: Report?
    @State private var document = JSONReport()
    @State private var exporting = false
    @State private var message: String?
    @State private var running = false

    private var platform: String {
        #if targetEnvironment(simulator)
        return "Simulator"
        #else
        return "Physical device"
        #endif
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "checkmark.shield")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundStyle(.green)
                            .accessibilityHidden(true)
                        Text("Safe diagnostic mode")
                            .font(.title2.bold())
                        Text("Checks are confined to this app and its temporary files. Kernel access is not tested.")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }
                Section("Device") {
                    LabeledContent("Device family", value: UIDevice.current.model)
                    LabeledContent("System", value: UIDevice.current.systemName)
                    LabeledContent("Version", value: UIDevice.current.systemVersion)
                    LabeledContent("Runtime", value: platform)
                    Text(ProcessInfo.processInfo.operatingSystemVersionString)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("App-local diagnostics") {
                    if let report {
                        ForEach(report.checks) { check in
                            VStack(alignment: .leading, spacing: 5) {
                                Label(check.name, systemImage: check.passed ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(check.passed ? Color.green : Color.red)
                                Text(check.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }.padding(.vertical, 3)
                        }
                    } else {
                        Text("Run diagnostics to verify fixture creation, backup, replacement, restoration and cleanup.")
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        runChecks()
                    } label: {
                        Label(running ? "Running…" : "Run diagnostics", systemImage: "play.circle")
                    }.disabled(running)
                }
                Section("Report") {
                    LabeledContent("Kernel access", value: "Not tested")
                    Button {
                        exportReport()
                    } label: {
                        Label("Export JSON report", systemImage: "square.and.arrow.up")
                    }.disabled(report == nil || running)
                    if let message {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("KRW2 Diagnostic")
            .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "krw2-diagnostic-report") { result in
                switch result {
                case .success: message = "Report exported."
                case .failure: message = "Report was not exported."
                }
            }
        }
    }

    private func runChecks() {
        running = true
        message = nil
        let system = UIDevice.current.systemName
        let version = UIDevice.current.systemVersion
        let runtime = ProcessInfo.processInfo.operatingSystemVersionString
        let environment = platform
        DispatchQueue.global(qos: .userInitiated).async {
            let checks = DiagnosticEngine.runFileChecks()
            let result = Report(generatedAt: Date(), system: system, osVersion: version, runtime: runtime, platform: environment, checks: checks)
            DispatchQueue.main.async {
                report = result
                running = false
            }
        }
    }

    private func exportReport() {
        guard let report else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            document = JSONReport(data: try encoder.encode(report))
            exporting = true
        } catch {
            message = "Could not encode the report."
        }
    }
}
