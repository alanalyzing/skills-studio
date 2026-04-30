import Foundation
import AppKit

@MainActor
class EventMonitorService: ObservableObject {
    @Published var recentEvents: [CapturedEvent] = []
    @Published var isMonitoring = false

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var lastActiveApp: String?
    private var appCheckTimer: Timer?

    func startMonitoring() {
        isMonitoring = true
        recentEvents = []
        lastActiveApp = NSWorkspace.shared.frontmostApplication?.localizedName

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown, .scrollWheel]) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handleEvent(event)
            }
        }

        appCheckTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkAppSwitch()
            }
        }
    }

    func stopMonitoring() {
        isMonitoring = false
        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
            globalMonitor = nil
        }
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
        appCheckTimer?.invalidate()
        appCheckTimer = nil
    }

    private func handleEvent(_ event: NSEvent) {
        let appName = NSWorkspace.shared.frontmostApplication?.localizedName

        switch event.type {
        case .leftMouseDown:
            let captured = CapturedEvent(
                eventType: .click,
                description: "Left click at (\(Int(event.locationInWindow.x)), \(Int(event.locationInWindow.y)))",
                applicationName: appName
            )
            addEvent(captured)

        case .rightMouseDown:
            let captured = CapturedEvent(
                eventType: .click,
                description: "Right click at (\(Int(event.locationInWindow.x)), \(Int(event.locationInWindow.y)))",
                applicationName: appName
            )
            addEvent(captured)

        case .keyDown:
            let keyDesc: String
            if let chars = event.characters, !chars.isEmpty {
                if event.modifierFlags.contains(.command) {
                    keyDesc = "Cmd+\(chars.uppercased())"
                } else if event.modifierFlags.contains(.control) {
                    keyDesc = "Ctrl+\(chars.uppercased())"
                } else if event.modifierFlags.contains(.option) {
                    keyDesc = "Opt+\(chars.uppercased())"
                } else if chars.count == 1 && chars.first!.isLetter {
                    keyDesc = "Key press"
                } else {
                    keyDesc = "Special key (\(event.keyCode))"
                }
            } else {
                keyDesc = "Key press (\(event.keyCode))"
            }
            let captured = CapturedEvent(
                eventType: .keyPress,
                description: keyDesc,
                applicationName: appName
            )
            addEvent(captured)

        case .scrollWheel:
            let captured = CapturedEvent(
                eventType: .scroll,
                description: "Scroll (dx: \(Int(event.deltaX)), dy: \(Int(event.deltaY)))",
                applicationName: appName
            )
            addEvent(captured)

        default:
            break
        }
    }

    private func checkAppSwitch() {
        let currentApp = NSWorkspace.shared.frontmostApplication?.localizedName
        if let current = currentApp, current != lastActiveApp {
            let captured = CapturedEvent(
                eventType: .appSwitch,
                description: "Switched to \(current)",
                applicationName: current
            )
            addEvent(captured)
            lastActiveApp = current
        }
    }

    private func addEvent(_ event: CapturedEvent) {
        recentEvents.append(event)
        if recentEvents.count > 500 {
            recentEvents.removeFirst(100)
        }
    }
}
