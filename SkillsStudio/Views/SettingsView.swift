import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        ScrollView {
            VStack(spacing: GlassDesign.sectionSpacing) {
                // Header
                VStack(spacing: 6) {
                    HStack(spacing: 10) {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .foregroundStyle(GlassDesign.accentGradient)
                        Text("Settings")
                            .font(.system(size: 28, weight: .bold))
                    }
                    Text("Configure capture, AI, and export preferences")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 20)

                // Capture Settings
                VStack(alignment: .leading, spacing: 16) {
                    GlassSectionHeader(title: "Capture Settings", icon: "camera.viewfinder")

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Screenshot Interval")
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                            GlassPill(text: "\(String(format: "%.1f", settings.captureInterval))s", color: GlassDesign.glowCyan)
                        }
                        Slider(value: $settings.captureInterval, in: 1...10, step: 0.5)
                            .tint(GlassDesign.glowPurple)
                        Text("How often screenshots are captured during recording")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }

                    glassToggle("Enable OCR (Text Recognition)", icon: "text.viewfinder", isOn: $settings.enableOCR, color: GlassDesign.glowCyan)
                    glassToggle("Enable Event Monitoring", icon: "hand.tap.fill", isOn: $settings.enableEventMonitoring, color: GlassDesign.glowPink)

                    HStack {
                        Text("Max Screenshots per Session")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        TextField("100", value: $settings.maxScreenshots, format: .number)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13, design: .monospaced))
                            .frame(width: 60)
                            .padding(6)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.white.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                            )
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(GlassDesign.panelPadding)
                .glassPanel()

                // Deduplication
                VStack(alignment: .leading, spacing: 16) {
                    GlassSectionHeader(title: "Smart Deduplication", icon: "rectangle.on.rectangle.slash")

                    glassToggle("Enable Screenshot Deduplication", icon: "sparkle.magnifyingglass", isOn: $settings.enableDeduplication, color: .orange)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Similarity Threshold")
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                            GlassPill(text: "\(String(format: "%.0f%%", settings.deduplicationThreshold * 100))", color: .orange)
                        }
                        Slider(value: $settings.deduplicationThreshold, in: 0.7...0.99, step: 0.01)
                            .tint(.orange)
                        Text("Higher = stricter matching (fewer removed). Lower = more aggressive.")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }
                    .opacity(settings.enableDeduplication ? 1 : 0.4)
                    .disabled(!settings.enableDeduplication)
                }
                .padding(GlassDesign.panelPadding)
                .glassPanel()

                // AI Provider
                VStack(alignment: .leading, spacing: 16) {
                    GlassSectionHeader(title: "AI Provider", icon: "brain.head.profile", subtitle: "Choose which AI engine analyzes your workflows")

                    ForEach(AIProvider.allCases) { provider in
                        glassProviderCard(provider)
                    }
                }
                .padding(GlassDesign.panelPadding)
                .glassPanel(glow: GlassDesign.glowPurple)

                // API Keys
                VStack(alignment: .leading, spacing: 16) {
                    GlassSectionHeader(title: "API Keys", icon: "key.fill")

                    glassApiKeyField(
                        name: "Gemini API Key",
                        icon: "bolt.fill",
                        color: .orange,
                        binding: $settings.geminiApiKey,
                        hint: "Used for Gemini 2.5 Flash. Get one at ai.google.dev"
                    )

                    Rectangle().fill(Color.white.opacity(0.04)).frame(height: 1)

                    glassApiKeyField(
                        name: "Manus API Key",
                        icon: "brain.head.profile",
                        color: GlassDesign.glowPurple,
                        binding: $settings.manusApiKey,
                        hint: "Used for Manus AI Agent. Get one at open.manus.im"
                    )

                    Rectangle().fill(Color.white.opacity(0.04)).frame(height: 1)

                    glassApiKeyField(
                        name: "OpenAI API Key",
                        icon: "circle.hexagongrid",
                        color: .green,
                        binding: $settings.openaiApiKey,
                        hint: "Optional. Reserved for future OpenAI-based features."
                    )
                }
                .padding(GlassDesign.panelPadding)
                .glassPanel()

                // Export Settings
                VStack(alignment: .leading, spacing: 16) {
                    GlassSectionHeader(title: "Export Settings", icon: "square.and.arrow.up.fill")

                    HStack(spacing: 10) {
                        Text("Default Export Path")
                            .font(.system(size: 13, weight: .medium))
                        TextField("Path", text: $settings.skillsExportPath)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12, design: .monospaced))
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                            )
                        Button("Browse...") {
                            let panel = NSOpenPanel()
                            panel.canChooseDirectories = true
                            panel.canChooseFiles = false
                            panel.canCreateDirectories = true
                            if panel.runModal() == .OK, let url = panel.url {
                                settings.skillsExportPath = url.path
                            }
                        }
                        .buttonStyle(GhostButtonStyle(accentColor: GlassDesign.glowCyan))
                    }
                }
                .padding(GlassDesign.panelPadding)
                .glassPanel()

                // About
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(GlassDesign.glowPurple.opacity(0.08))
                            .frame(width: 80, height: 80)
                            .blur(radius: 15)
                        RoundedRectangle(cornerRadius: 16)
                            .fill(GlassDesign.accentGradient)
                            .frame(width: 48, height: 48)
                            .shadow(color: GlassDesign.glowPurple.opacity(0.4), radius: 12)
                        Image(systemName: "sparkles")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Text("Manus Skills Studio")
                        .font(.system(size: 18, weight: .bold))
                    GlassPill(text: "Version 3.0", color: GlassDesign.glowPurple)
                    Text("Capture desktop workflows and convert them into reusable Manus Skills with AI.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 400)
                }
                .padding(GlassDesign.panelPadding)
                .frame(maxWidth: .infinity)
                .glassPanel()

                Spacer(minLength: 20)
            }
            .padding(.horizontal, 40)
        }
        .background(Color.clear)
    }

    // MARK: - Glass Toggle

    private func glassToggle(_ label: String, icon: String, isOn: Binding<Bool>, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(color)
                .frame(width: 18)
            Text(label)
                .font(.system(size: 13, weight: .medium))
            Spacer()
            Toggle("", isOn: isOn)
                .toggleStyle(.switch)
                .tint(color)
                .labelsHidden()
        }
    }

    // MARK: - Glass API Key Field

    private func glassApiKeyField(name: String, icon: String, color: Color, binding: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundStyle(color)
                Text(name)
                    .font(.system(size: 13, weight: .semibold))
            }
            SecureField("Enter API key", text: binding)
                .textFieldStyle(.plain)
                .font(.system(size: 12, design: .monospaced))
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                )
            Text(hint)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Glass Provider Card

    @ViewBuilder
    private func glassProviderCard(_ provider: AIProvider) -> some View {
        let isSelected = settings.selectedAIProvider == provider
        let color: Color = provider == .gemini ? .orange : GlassDesign.glowPurple

        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                settings.selectedAIProvider = provider
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(isSelected ? color.opacity(0.15) : Color.white.opacity(0.04))
                        .frame(width: 44, height: 44)
                        .overlay(
                            Circle()
                                .stroke(isSelected ? color.opacity(0.3) : Color.white.opacity(0.06), lineWidth: 0.5)
                        )
                    Image(systemName: provider.icon)
                        .font(.system(size: 18))
                        .foregroundStyle(isSelected ? color : .secondary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(provider.displayName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(isSelected ? .primary : .secondary)
                        GlassPill(text: provider.speedLabel, color: color, size: .small)
                    }
                    Text(provider.description)
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }

                Spacer()

                ZStack {
                    Circle()
                        .stroke(isSelected ? color : Color.white.opacity(0.1), lineWidth: 2)
                        .frame(width: 20, height: 20)
                    if isSelected {
                        Circle()
                            .fill(color)
                            .frame(width: 12, height: 12)
                            .shadow(color: color.opacity(0.4), radius: 4)
                    }
                }
            }
            .padding(14)
            .glassCard(selected: isSelected, accent: color)
        }
        .buttonStyle(.plain)
    }
}
