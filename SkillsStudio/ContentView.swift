import SwiftUI

struct ContentView: View {
    @State private var selectedItem: NavigationItem? = .recorder
    @State private var hoverItem: NavigationItem? = nil
    @EnvironmentObject var recordingVM: RecordingViewModel
    @EnvironmentObject var skillsVM: SkillsViewModel

    var body: some View {
        HStack(spacing: 0) {
            // Glass Sidebar
            glassSidebar
                .frame(width: 240)

            // Divider line
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(width: 1)

            // Detail content
            ZStack {
                MeshBackground()
                detailContent
            }
        }
        .frame(minWidth: 1000, minHeight: 650)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Glass Sidebar

    private var glassSidebar: some View {
        VStack(spacing: 0) {
            // App branding
            VStack(spacing: 6) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(GlassDesign.accentGradient)
                            .frame(width: 36, height: 36)
                            .shadow(color: GlassDesign.glowPurple.opacity(0.4), radius: 8)
                        Image(systemName: "sparkles")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Skills Studio")
                            .font(.system(size: 15, weight: .bold))
                        Text("by Manus")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 24)

            // Navigation sections
            VStack(alignment: .leading, spacing: 20) {
                sidebarSection(title: "CAPTURE") {
                    sidebarItem(.recorder, icon: "record.circle.fill", label: "Recorder", color: .red)
                }

                sidebarSection(title: "LIBRARY") {
                    sidebarItem(.sessions, icon: "clock.arrow.circlepath", label: "Sessions", color: GlassDesign.glowCyan)
                    sidebarItem(.skillLibrary, icon: "books.vertical.fill", label: "Skills Library", color: GlassDesign.glowPurple, badge: skillsVM.skills.isEmpty ? nil : "\(skillsVM.skills.count)")
                }

                sidebarSection(title: "APP") {
                    sidebarItem(.settings, icon: "gearshape.fill", label: "Settings", color: .gray)
                }
            }
            .padding(.horizontal, 12)

            Spacer()

            // Version badge
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 6, height: 6)
                    .shadow(color: .green.opacity(0.5), radius: 3)
                Text("v3.0")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 16)
        }
        .background(
            ZStack {
                Color(nsColor: .windowBackgroundColor)
                Color.white.opacity(0.02)
            }
        )
    }

    // MARK: - Sidebar Helpers

    private func sidebarSection(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary.opacity(0.6))
                .tracking(1.5)
                .padding(.leading, 12)
                .padding(.bottom, 2)

            content()
        }
    }

    private func sidebarItem(_ item: NavigationItem, icon: String, label: String, color: Color, badge: String? = nil) -> some View {
        let isSelected = selectedItem == item
        let isHovered = hoverItem == item

        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedItem = item
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(isSelected ? color : .secondary)
                    .frame(width: 22)

                Text(label)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? .primary : .secondary)

                Spacer()

                if let badge = badge {
                    Text(badge)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(GlassDesign.accentGradient)
                        )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        isSelected
                            ? color.opacity(0.12)
                            : (isHovered ? Color.white.opacity(0.04) : Color.clear)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? color.opacity(0.2) : Color.clear, lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                hoverItem = hovering ? item : nil
            }
        }
    }

    // MARK: - Detail

    @ViewBuilder
    private var detailContent: some View {
        switch selectedItem {
        case .recorder:
            RecorderView()
        case .sessions:
            SessionsListView()
        case .skillLibrary:
            SkillsListView()
        case .settings:
            SettingsView()
        case nil:
            WelcomeView()
        }
    }
}
