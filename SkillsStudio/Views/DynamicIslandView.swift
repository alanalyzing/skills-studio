import SwiftUI
import AppKit

// MARK: - Dynamic Island Window Controller

/// Manages a floating, always-on-top "Dynamic Island" style panel
/// with liquid glass aesthetic.
class DynamicIslandController: ObservableObject {
    private var panel: NSPanel?

    @MainActor
    func show(recordingVM: RecordingViewModel) {
        guard panel == nil else { return }

        let hostingView = NSHostingView(rootView:
            DynamicIslandContent()
                .environmentObject(recordingVM)
        )

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 56),
            styleMask: [.nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.contentView = hostingView

        // Position at top center of screen
        if let screen = NSScreen.main {
            let screenFrame = screen.frame
            let x = screenFrame.midX - 180
            let y = screenFrame.maxY - 72
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }

        panel.orderFront(nil)
        self.panel = panel
    }

    @MainActor
    func dismiss() {
        panel?.orderOut(nil)
        panel = nil
    }

    @MainActor
    func updateSize(expanded: Bool) {
        guard let panel = panel else { return }
        let newWidth: CGFloat = expanded ? 420 : 360
        let newHeight: CGFloat = expanded ? 88 : 56
        let frame = panel.frame
        let newX = frame.midX - newWidth / 2
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.3
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(
                NSRect(x: newX, y: frame.origin.y, width: newWidth, height: newHeight),
                display: true
            )
        }
    }
}

// MARK: - Dynamic Island SwiftUI Content

struct DynamicIslandContent: View {
    @EnvironmentObject var recordingVM: RecordingViewModel
    @State private var isExpanded = false
    @State private var pulseAnimation = false
    @State private var glowAnimation = false

    var body: some View {
        ZStack {
            // Glass background capsule
            RoundedRectangle(cornerRadius: isExpanded ? 26 : 24)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.08, green: 0.08, blue: 0.12),
                            Color(red: 0.05, green: 0.05, blue: 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: isExpanded ? 26 : 24)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.12),
                                    Color.white.opacity(0.03),
                                    GlassDesign.glowPink.opacity(glowAnimation ? 0.15 : 0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: Color.black.opacity(0.4), radius: 15, y: 5)
                .shadow(color: GlassDesign.glowPink.opacity(0.1), radius: 20)

            if isExpanded {
                expandedContent
            } else {
                compactContent
            }
        }
        .frame(height: isExpanded ? 88 : 56)
        .onTapGesture {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                isExpanded.toggle()
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                pulseAnimation = true
            }
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                glowAnimation = true
            }
        }
    }

    // MARK: - Compact View

    private var compactContent: some View {
        HStack(spacing: 12) {
            // Recording indicator dot with glow
            ZStack {
                Circle()
                    .fill(GlassDesign.glowPink.opacity(0.3))
                    .frame(width: 18, height: 18)
                    .blur(radius: 4)
                    .scaleEffect(pulseAnimation ? 1.3 : 0.8)
                Circle()
                    .fill(GlassDesign.glowPink)
                    .frame(width: 8, height: 8)
                    .shadow(color: GlassDesign.glowPink, radius: 4)
            }

            Text("Skills Studio")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)

            Spacer()

            // Timer
            Text(recordingVM.currentSession?.formattedDuration ?? "00:00")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(
                    LinearGradient(
                        colors: [GlassDesign.glowCyan, GlassDesign.glowPurple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            // Stats
            HStack(spacing: 6) {
                islandStatBadge(icon: "camera.fill", value: "\(recordingVM.currentSession?.screenshots.count ?? 0)")
                islandStatBadge(icon: "hand.tap.fill", value: "\(recordingVM.currentSession?.rawEvents.count ?? 0)")
            }

            // Controls
            HStack(spacing: 4) {
                Button(action: {
                    if recordingVM.recordingState == .paused {
                        recordingVM.resumeRecording()
                    } else {
                        recordingVM.pauseRecording()
                    }
                }) {
                    Image(systemName: recordingVM.recordingState == .paused ? "play.fill" : "pause.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.1))
                                .overlay(
                                    Circle()
                                        .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                                )
                        )
                }
                .buttonStyle(.plain)

                Button(action: {
                    recordingVM.stopRecording()
                }) {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(
                            Circle()
                                .fill(GlassDesign.glowPink.opacity(0.4))
                                .overlay(
                                    Circle()
                                        .stroke(GlassDesign.glowPink.opacity(0.3), lineWidth: 0.5)
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 18)
    }

    // MARK: - Expanded View

    private var expandedContent: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(GlassDesign.glowPink.opacity(0.3))
                        .frame(width: 18, height: 18)
                        .blur(radius: 4)
                        .scaleEffect(pulseAnimation ? 1.3 : 0.8)
                    Circle()
                        .fill(GlassDesign.glowPink)
                        .frame(width: 8, height: 8)
                        .shadow(color: GlassDesign.glowPink, radius: 4)
                }

                Text("Recording in Progress")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)

                Spacer()

                Text(recordingVM.currentSession?.formattedDuration ?? "00:00")
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [GlassDesign.glowCyan, GlassDesign.glowPurple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
            .padding(.horizontal, 18)

            HStack(spacing: 10) {
                islandStatBadge(icon: "camera.fill", value: "\(recordingVM.currentSession?.screenshots.filter { !$0.isDuplicate }.count ?? 0)", label: "Unique")
                islandStatBadge(icon: "photo.on.rectangle", value: "\(recordingVM.currentSession?.screenshots.count ?? 0)", label: "Total")
                islandStatBadge(icon: "hand.tap.fill", value: "\(recordingVM.currentSession?.rawEvents.count ?? 0)", label: "Events")
                islandStatBadge(icon: "app.badge", value: "\(Set(recordingVM.currentSession?.rawEvents.compactMap { $0.applicationName } ?? []).count)", label: "Apps")

                Spacer()

                HStack(spacing: 4) {
                    Button(action: {
                        if recordingVM.recordingState == .paused {
                            recordingVM.resumeRecording()
                        } else {
                            recordingVM.pauseRecording()
                        }
                    }) {
                        Image(systemName: recordingVM.recordingState == .paused ? "play.fill" : "pause.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.white)
                            .frame(width: 28, height: 28)
                            .background(
                                Circle()
                                    .fill(Color.white.opacity(0.1))
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                                    )
                            )
                    }
                    .buttonStyle(.plain)

                    Button(action: {
                        recordingVM.stopRecording()
                    }) {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.white)
                            .frame(width: 28, height: 28)
                            .background(
                                Circle()
                                    .fill(GlassDesign.glowPink.opacity(0.4))
                                    .overlay(
                                        Circle()
                                            .stroke(GlassDesign.glowPink.opacity(0.3), lineWidth: 0.5)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
        }
        .padding(.vertical, 8)
    }

    // MARK: - Island Stat Badge

    private func islandStatBadge(icon: String, value: String, label: String? = nil) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9))
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
            if let label = label {
                Text(label)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .foregroundColor(.white.opacity(0.85))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.08))
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                )
        )
    }
}

// MARK: - Stat Pill (kept for backward compatibility)

struct StatPill: View {
    let icon: String
    let value: String
    let label: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9))
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
        }
        .foregroundColor(.white.opacity(0.85))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.08))
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                )
        )
    }
}
