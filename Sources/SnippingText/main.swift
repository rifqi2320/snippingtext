import AppKit
import Vision
import Carbon.HIToolbox
import Foundation

@main
struct SnippingTextMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let hotKeyManager = GlobalHotKeyManager()
    private let menuTitle = "SnippingText"

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpStatusBar()
        hotKeyManager.register(keyCode: UInt32(kVK_ANSI_2), modifiers: UInt32(cmdKey | shiftKey)) { [weak self] in
            self?.captureTextFromSelection()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager.unregister()
    }

    private func setUpStatusBar() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "TXT"
        statusItem.button?.toolTip = menuTitle

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Capture Text", action: #selector(captureTextMenuAction), keyEquivalent: "2"))
        menu.items.last?.keyEquivalentModifierMask = [.command, .shift]

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q"))

        menu.items.forEach { $0.target = self }
        statusItem.menu = menu
        self.statusItem = statusItem
    }

    @objc
    private func captureTextMenuAction() {
        captureTextFromSelection()
    }

    @objc
    private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    private func captureTextFromSelection() {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                guard let imageURL = try self.captureSelectionImage() else {
                    return
                }
                defer { try? FileManager.default.removeItem(at: imageURL) }

                let text = try self.recognizeText(from: imageURL)
                guard !text.isEmpty else {
                    DispatchQueue.main.async {
                        self.showAlert(title: "No text found", message: "Try selecting an area with clearer text.")
                    }
                    return
                }

                DispatchQueue.main.async {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    self.flashStatusTitle("Copied")
                }
            } catch {
                DispatchQueue.main.async {
                    self.showAlert(title: "Capture failed", message: error.localizedDescription)
                }
            }
        }
    }

    private func captureSelectionImage() throws -> URL? {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("snippingtext-\(UUID().uuidString)")
            .appendingPathExtension("png")

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = ["-i", "-x", tempURL.path]

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            return nil
        }

        guard FileManager.default.fileExists(atPath: tempURL.path) else {
            return nil
        }

        return tempURL
    }

    private func recognizeText(from imageURL: URL) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(url: imageURL, options: [:])
        try handler.perform([request])

        let lines = (request.results ?? []).compactMap { observation in
            observation.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty }

        return lines.joined(separator: "\n")
    }

    private func flashStatusTitle(_ title: String) {
        guard let button = statusItem?.button else { return }
        let oldValue = button.title
        button.title = title
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            button.title = oldValue
        }
    }

    private func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

final class GlobalHotKeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var handler: (() -> Void)?

    func register(keyCode: UInt32, modifiers: UInt32, handler: @escaping () -> Void) {
        unregister()
        self.handler = handler

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let selfPointer = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        withUnsafePointer(to: &eventType) { eventTypePointer in
            InstallEventHandler(
                GetApplicationEventTarget(),
                { _, event, userData in
                    guard let event, let userData else {
                        return noErr
                    }

                    var hotKeyID = EventHotKeyID()
                    let status = GetEventParameter(
                        event,
                        EventParamName(kEventParamDirectObject),
                        EventParamType(typeEventHotKeyID),
                        nil,
                        MemoryLayout<EventHotKeyID>.size,
                        nil,
                        &hotKeyID
                    )

                    guard status == noErr, hotKeyID.id == 1 else {
                        return noErr
                    }

                    let manager = Unmanaged<GlobalHotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                    manager.handler?()
                    return noErr
                },
                1,
                eventTypePointer,
                selfPointer,
                &eventHandlerRef
            )
        }

        var hotKeyID = EventHotKeyID(signature: FourCharCode("SNTX"), id: 1)
        RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
        handler = nil
    }
}

private func FourCharCode(_ string: String) -> OSType {
    var result: OSType = 0
    for scalar in string.unicodeScalars.prefix(4) {
        result = (result << 8) + OSType(scalar.value)
    }
    return result
}
