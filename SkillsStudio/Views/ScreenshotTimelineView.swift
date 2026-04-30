import SwiftUI

/// A horizontal scrollable strip of screenshot thumbnails with glass aesthetic.
struct ScreenshotTimelineView: View {
    let screenshots: [ScreenshotData]
    let showDuplicates: Bool
    @State private var selectedScreenshot: ScreenshotData?
    @State private var hoveredId: UUID?

    var displayedScreenshots: [ScreenshotData] {
        showDuplicates ? screenshots : screenshots.filter { !$0.isDuplicate }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack {
                GlassSectionHeader(title: "Screenshot Timeline", icon: "photo.on.rectangle.angled")

                Spacer()

                GlassPill(text: "\(displayedScreenshots.count) screenshots", color: GlassDesign.glowCyan, size: .small)

                if screenshots.contains(where: { $0.isDuplicate }) {
                    let dupCount = screenshots.filter { $0.isDuplicate }.count
                    GlassPill(text: "\(dupCount) duplicates hidden", icon: "rectangle.on.rectangle.slash", color: .orange, size: .small)
                }
            }

            // Timeline strip
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(spacing: 10) {
                    ForEach(Array(displayedScreenshots.enumerated()), id: \.element.id) { index, screenshot in
                        GlassThumbnailCard(
                            screenshot: screenshot,
                            index: index + 1,
                            isHovered: hoveredId == screenshot.id,
                            isSelected: selectedScreenshot?.id == screenshot.id
                        )
                        .onTapGesture {
                            selectedScreenshot = screenshot
                        }
                        .onHover { hovering in
                            hoveredId = hovering ? screenshot.id : nil
                        }
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 4)
            }
            .frame(height: 145)
        }
        .sheet(item: $selectedScreenshot) { screenshot in
            GlassScreenshotDetailSheet(screenshot: screenshot)
        }
    }
}

// MARK: - Glass Thumbnail Card

struct GlassThumbnailCard: View {
    let screenshot: ScreenshotData
    let index: Int
    let isHovered: Bool
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 5) {
            ZStack(alignment: .topTrailing) {
                // Thumbnail image
                Image(nsImage: screenshot.image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 140, height: 90)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(
                                isSelected ? GlassDesign.glowPurple :
                                (isHovered ? GlassDesign.glowCyan.opacity(0.5) : Color.white.opacity(0.08)),
                                lineWidth: isSelected ? 1.5 : 0.5
                            )
                    )
                    .opacity(screenshot.isDuplicate ? 0.4 : 1.0)
                    .scaleEffect(isHovered ? 1.03 : 1.0)
                    .shadow(color: isSelected ? GlassDesign.glowPurple.opacity(0.3) : Color.clear, radius: 6)
                    .animation(.easeInOut(duration: 0.15), value: isHovered)

                // Index badge
                Text("#\(index)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.6))
                            .overlay(
                                Capsule()
                                    .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                            )
                    )
                    .padding(4)

                // Duplicate badge
                if screenshot.isDuplicate {
                    VStack {
                        Spacer()
                        HStack(spacing: 2) {
                            Image(systemName: "doc.on.doc.fill")
                                .font(.system(size: 7))
                            Text("DUP")
                                .font(.system(size: 8, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color.orange.opacity(0.8))
                        )
                        .padding(4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // OCR indicator
                if screenshot.ocrText != nil && !(screenshot.ocrText?.isEmpty ?? true) {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Image(systemName: "text.viewfinder")
                                .font(.system(size: 9))
                                .foregroundStyle(.white)
                                .padding(4)
                                .background(
                                    Circle()
                                        .fill(GlassDesign.glowCyan.opacity(0.7))
                                )
                                .padding(4)
                        }
                    }
                }
            }
            .frame(width: 140, height: 90)

            // Metadata
            VStack(spacing: 2) {
                Text(timeString(screenshot.timestamp))
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.tertiary)

                if let app = screenshot.applicationName {
                    Text(app)
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
        }
        .frame(width: 140)
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeStyle = .medium
        return f.string(from: date)
    }
}

// MARK: - Glass Screenshot Detail Sheet

struct GlassScreenshotDetailSheet: View, Identifiable {
    let screenshot: ScreenshotData
    var id: UUID { screenshot.id }

    var body: some View {
        ZStack {
            MeshBackground()

            VStack(spacing: 16) {
                HStack {
                    GlassSectionHeader(title: "Screenshot Detail", icon: "photo.fill")
                    Spacer()
                    if let app = screenshot.applicationName {
                        GlassPill(text: app, icon: "app.fill", color: GlassDesign.glowCyan)
                    }
                }
                .padding(.horizontal)

                Image(nsImage: screenshot.image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 500)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                    )
                    .shadow(color: Color.black.opacity(0.3), radius: 10)

                if let ocrText = screenshot.ocrText, !ocrText.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        GlassSectionHeader(title: "OCR Text", icon: "text.viewfinder")
                        ScrollView {
                            Text(ocrText)
                                .font(.system(size: 11, design: .monospaced))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 120)
                    }
                    .padding(14)
                    .glassCard()
                    .padding(.horizontal)
                }

                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 10))
                        Text("Captured: \(timeString(screenshot.timestamp))")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(.tertiary)
                    Spacer()
                    if screenshot.isDuplicate {
                        GlassPill(text: "Duplicate", icon: "doc.on.doc.fill", color: .orange, size: .small)
                    }
                }
                .padding(.horizontal)
            }
            .padding()
        }
        .frame(minWidth: 600, minHeight: 400)
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .medium
        return f.string(from: date)
    }
}
