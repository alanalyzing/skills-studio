import Foundation
import AppKit
import CoreGraphics

/// Smart Screenshot Deduplication using average perceptual hashing.
/// Detects near-duplicate screenshots (e.g., same screen with minor cursor movement)
/// and marks them so they can be collapsed in the UI and excluded from AI analysis.
class ScreenshotDeduplicationService {

    /// Compute a 64-bit average hash for an NSImage.
    /// The image is resized to 8x8 grayscale, then each pixel is compared to the mean.
    func computePerceptualHash(for image: NSImage) -> UInt64 {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return 0 }

        let size = 8
        let colorSpace = CGColorSpaceCreateDeviceGray()
        var pixels = [UInt8](repeating: 0, count: size * size)

        guard let context = CGContext(
            data: &pixels,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return 0 }

        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))

        let mean = pixels.reduce(0) { $0 + Int($1) } / pixels.count
        var hash: UInt64 = 0
        for (i, pixel) in pixels.enumerated() {
            if Int(pixel) >= mean {
                hash |= (1 << i)
            }
        }
        return hash
    }

    /// Compute the Hamming distance between two hashes.
    func hammingDistance(_ a: UInt64, _ b: UInt64) -> Int {
        return (a ^ b).nonzeroBitCount
    }

    /// Compute similarity (0.0 to 1.0) between two hashes.
    func similarity(_ a: UInt64, _ b: UInt64) -> Double {
        let distance = hammingDistance(a, b)
        return 1.0 - (Double(distance) / 64.0)
    }

    /// Deduplicate an array of screenshots in place.
    /// Returns the count of duplicates found.
    @discardableResult
    func deduplicateScreenshots(_ screenshots: inout [ScreenshotData], threshold: Double = 0.92) -> Int {
        guard screenshots.count > 1 else { return 0 }

        // Compute hashes
        for i in 0..<screenshots.count {
            screenshots[i].perceptualHash = computePerceptualHash(for: screenshots[i].image)
        }

        var duplicateCount = 0

        for i in 1..<screenshots.count {
            guard let currentHash = screenshots[i].perceptualHash,
                  let prevHash = screenshots[i - 1].perceptualHash else { continue }

            let sim = similarity(currentHash, prevHash)
            if sim >= threshold {
                screenshots[i].isDuplicate = true
                duplicateCount += 1
            }
        }

        return duplicateCount
    }

    /// Return only unique (non-duplicate) screenshots.
    func uniqueScreenshots(from screenshots: [ScreenshotData]) -> [ScreenshotData] {
        return screenshots.filter { !$0.isDuplicate }
    }
}
