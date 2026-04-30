import SwiftUI

struct SessionsListView: View {
    @EnvironmentObject var sessionsVM: SessionsViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                HStack(spacing: 10) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.title2)
                        .foregroundStyle(GlassDesign.accentGradient)
                    Text("Recording Sessions")
                        .font(.system(size: 28, weight: .bold))
                }
                Spacer()
                GlassPill(
                    text: "\(sessionsVM.sessions.count) session\(sessionsVM.sessions.count == 1 ? "" : "s")",
                    color: GlassDesign.glowCyan
                )
            }
            .padding(24)

            Rectangle()
                .fill(Color.white.opacity(0.04))
                .frame(height: 1)

            if sessionsVM.sessions.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(GlassDesign.glowCyan.opacity(0.06))
                            .frame(width: 100, height: 100)
                            .blur(radius: 20)
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                    }
                    Text("No sessions yet")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    Text("Start a recording to capture your first workflow")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(sessionsVM.sessions) { session in
                            GlassSessionRow(session: session)
                        }
                    }
                    .padding(24)
                }
            }
        }
        .background(Color.clear)
    }
}

struct GlassSessionRow: View {
    @ObservedObject var session: RecordingSession
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 14) {
            // Status icon
            ZStack {
                Circle()
                    .fill(session.generatedSkill != nil ? Color.green.opacity(0.12) : Color.white.opacity(0.04))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Circle()
                            .stroke(session.generatedSkill != nil ? Color.green.opacity(0.25) : Color.white.opacity(0.06), lineWidth: 0.5)
                    )
                Image(systemName: session.generatedSkill != nil ? "checkmark.circle.fill" : "circle.dotted")
                    .font(.system(size: 16))
                    .foregroundStyle(session.generatedSkill != nil ? .green : .secondary)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(session.userTitle.isEmpty ? "Untitled Session" : session.userTitle)
                    .font(.system(size: 14, weight: .semibold))
                HStack(spacing: 10) {
                    GlassMetaItem(icon: "calendar", text: session.formattedDate)
                    GlassMetaItem(icon: "timer", text: session.formattedDuration)
                    GlassMetaItem(icon: "camera.fill", text: "\(session.screenshots.count)")
                    GlassMetaItem(icon: "hand.tap.fill", text: "\(session.rawEvents.count)")
                }
            }

            Spacer()

            if session.generatedSkill != nil {
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 9))
                    Text("Skill Generated")
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(Color.green.opacity(0.12))
                )
                .overlay(
                    Capsule()
                        .stroke(Color.green.opacity(0.2), lineWidth: 0.5)
                )
                .foregroundStyle(.green)
            }
        }
        .padding(14)
        .glassCard(selected: isHovered)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Glass Meta Item

struct GlassMetaItem: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9))
            Text(text)
                .font(.system(size: 11))
        }
        .foregroundStyle(.tertiary)
    }
}
