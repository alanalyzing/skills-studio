import Foundation
import AppKit
import ScreenCaptureKit

@MainActor
class ScreenCaptureService: ObservableObject {
    @Published var isCapturing = false
    @Published var lastScreenshot: NSImage?
    @Published var captureError: String?

    private var captureTimer: Timer?
    private var captureInterval: TimeInterval = 3.0

    func startCapturing(interval: TimeInterval = 3.0, onCapture: @escaping (NSImage) -> Void) {
        captureInterval = interval
        isCapturing = true
        captureError = nil

        captureTimer = Timer.scheduledTimer(withTimeInterval: captureInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self, self.isCapturing else { return }
                if let image = await self.takeScreenshot() {
                    self.lastScreenshot = image
                    onCapture(image)
                }
            }
        }

        Task {
            if let image = await takeScreenshot() {
                lastScreenshot = image
                onCapture(image)
            }
        }
    }

    func stopCapturing() {
        isCapturing = false
        captureTimer?.invalidate()
        captureTimer = nil
    }

    func takeScreenshot() async -> NSImage? {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first else {
                captureError = "No display found"
                return nil
            }

            let filter = SCContentFilter(display: display, excludingWindows: [])
            let config = SCStreamConfiguration()
            config.width = Int(display.width)
            config.height = Int(display.height)
            config.pixelFormat = kCVPixelFormatType_32BGRA
            config.showsCursor = true

            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            let nsImage = NSImage(cgImage: image, size: NSSize(width: display.width, height: display.height))
            return nsImage
        } catch {
            captureError = error.localizedDescription
            return nil
        }
    }
}
