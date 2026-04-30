import SwiftUI

struct RecorderView: View {
    @EnvironmentObject var recordingVM: RecordingViewModel
    @EnvironmentObject var skillsVM: SkillsViewModel
    @State private var showPlayback = false
    @State private var showDuplicates = false

    var body: some View {
        ScrollView {
            VStack(spacing: GlassDesign.sectionSpacing) {
                headerSection

                if recordingVM.currentSession == nil && !recordingVM.isRecording {
                    preRecordingForm
                } else if recordingVM.isRecording || recordingVM.isPaused {
                    recordingPanel
                } else if recordingVM.currentSession != nil {
                    postRecordingPanel
                }

                // Screenshot Timeline
                if let session = recordingVM.currentSession, !session.screenshots.isEmpty {
                    ScreenshotTimelineView(
                        screenshots: session.screenshots,
                        showDuplicates: showDuplicates
                    )
                    .padding(GlassDesign.panelPadding)
                    .glassPanel(glow: GlassDesign.glowCyan)

                    if session.screenshots.contains(where: { $0.isDuplicate }) {
                        Toggle("Show duplicate screenshots", isOn: $showDuplicates)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)
                    }
                }

                // App Segments
                if !recordingVM.appSegments.isEmpty && !recordingVM.isRecording {
                    appSegmentsPanel
                }

                if recordingVM.showAnalysisPanel {
                    analysisProgressPanel
                }

                if let skill = recordingVM.currentSession?.generatedSkill {
                    if let score = skill.qualityScore {
                        QualityScoreView(score: score)
                    }
                    skillResultPanel(skill: skill)
                }
            }
            .padding(30)
        }
        .background(Color.clear)
        .sheet(isPresented: $showPlayback) {
            if let skill = recordingVM.currentSession?.generatedSkill,
               let session = recordingVM.currentSession {
                PlaybackView(skill: skill, session: session)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Text("Skill Recorder")
                        .font(.system(size: 28, weight: .bold))
                    if recordingVM.isRecording {
                        PulseDot(color: .red, size: 8)
                    }
                }
                Text(recordingVM.statusMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 8) {
                if recordingVM.currentSession?.generatedSkill != nil {
                    Button(action: { showPlayback = true }) {
                        Label("Walkthrough", systemImage: "play.rectangle.fill")
                    }
                    .buttonStyle(GhostButtonStyle())
                }
                if recordingVM.currentSession?.generatedSkill != nil || (!recordingVM.isRecording && recordingVM.currentSession != nil) {
                    Button(action: { recordingVM.resetForNewRecording() }) {
                        Label("New Recording", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(GhostButtonStyle(accentColor: GlassDesign.glowCyan))
                }
            }
        }
    }

    // MARK: - Pre-Recording Form

    private var preRecordingForm: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 10) {
                    Image(systemName: "wand.and.stars")
                        .font(.title2)
                        .foregroundStyle(GlassDesign.accentGradient)
                    Text("What are you going to capture?")
                        .font(.title2)
                        .fontWeight(.semibold)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Skill Title")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                    TextField("e.g., Deploy React App to Vercel", text: $recordingVM.skillTitle)
                        .textFieldStyle(.plain)
                        .font(.body)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: GlassDesign.smallCornerRadius)
                                .fill(Color.white.opacity(0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: GlassDesign.smallCornerRadius)
                                .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                        )
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Description")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                    TextEditor(text: $recordingVM.skillDescription)
                        .font(.body)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 80, maxHeight: 120)
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: GlassDesign.smallCornerRadius)
                                .fill(Color.white.opacity(0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: GlassDesign.smallCornerRadius)
                                .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                        )
                    Text("Optional — describe the workflow steps, tools involved, or the goal")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(GlassDesign.panelPadding)
            .glassPanel(glow: GlassDesign.glowPurple)

            Button(action: { recordingVM.startRecording() }) {
                HStack(spacing: 10) {
                    Image(systemName: "record.circle")
                        .font(.title3)
                    Text("Start Recording")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(GlowButtonStyle(gradient: GlassDesign.dangerGradient))
            .disabled(!recordingVM.canStartRecording)
            .opacity(recordingVM.canStartRecording ? 1 : 0.5)

            if !recordingVM.canStartRecording {
                Text("Enter a skill title to begin recording")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    // MARK: - Recording Panel

    private var recordingPanel: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                HStack(spacing: 10) {
                    PulseDot(color: recordingVM.isPaused ? .yellow : .red, size: 10)
                    Text(recordingVM.isPaused ? "PAUSED" : "RECORDING")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(recordingVM.isPaused ? .yellow : .red)
                        .tracking(2)
                }

                Spacer()

                Text(formatDuration(recordingVM.recordingDuration))
                    .font(.system(size: 32, weight: .light, design: .monospaced))
                    .foregroundStyle(.primary)
            }

            // Stats row
            HStack(spacing: 10) {
                GlassStatCard(icon: "camera.viewfinder", value: "\(recordingVM.screenshotCount)", label: "Total", color: GlassDesign.glowCyan)
                GlassStatCard(icon: "camera.fill", value: "\(recordingVM.uniqueScreenshotCount)", label: "Unique", color: GlassDesign.glowPurple)
                if recordingVM.duplicatesRemoved > 0 {
                    GlassStatCard(icon: "rectangle.on.rectangle.slash", value: "\(recordingVM.duplicatesRemoved)", label: "Deduped", color: .orange)
                }
                GlassStatCard(icon: "hand.tap.fill", value: "\(recordingVM.eventCount)", label: "Events", color: GlassDesign.glowPink)
            }

            // Controls
            HStack(spacing: 12) {
                if recordingVM.isPaused {
                    Button(action: { recordingVM.resumeRecording() }) {
                        Label("Resume", systemImage: "play.fill")
                    }
                    .buttonStyle(GlowButtonStyle(gradient: GlassDesign.successGradient, isCompact: true))
                } else {
                    Button(action: { recordingVM.pauseRecording() }) {
                        Label("Pause", systemImage: "pause.fill")
                    }
                    .buttonStyle(GhostButtonStyle(accentColor: .yellow))
                }

                Button(action: { recordingVM.stopRecording() }) {
                    Label("Stop Recording", systemImage: "stop.fill")
                }
                .buttonStyle(GlowButtonStyle(gradient: GlassDesign.dangerGradient, isCompact: true))
            }
        }
        .padding(GlassDesign.panelPadding)
        .glassPanel(glow: recordingVM.isPaused ? .yellow : .red)
    }

    // MARK: - App Segments Panel

    private var appSegmentsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            GlassSectionHeader(title: "Workflow Segments", icon: "app.badge", subtitle: "Apps detected during recording")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(recordingVM.appSegments.enumerated()), id: \.offset) { index, segment in
                        VStack(spacing: 8) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(appColor(for: index).opacity(0.15))
                                    .frame(width: 42, height: 42)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(appColor(for: index).opacity(0.3), lineWidth: 0.5)
                                    )
                                Text(String(segment.applicationName.prefix(2)))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(appColor(for: index))
                            }

                            Text(segment.applicationName)
                                .font(.system(size: 10, weight: .medium))
                                .lineLimit(1)
                                .frame(width: 70)

                            HStack(spacing: 4) {
                                GlassPill(text: "\(segment.eventCount)", icon: "hand.tap", color: .secondary, size: .small)
                            }
                        }
                        .padding(10)
                        .glassCard()

                        if index < recordingVM.appSegments.count - 1 {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(GlassDesign.panelPadding)
        .glassPanel(glow: GlassDesign.glowCyan)
    }

    // MARK: - Post Recording Panel

    private var postRecordingPanel: some View {
        VStack(spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Recording Complete")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    Text(recordingVM.skillTitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(formatDuration(recordingVM.recordingDuration))
                    .font(.system(.title3, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                GlassStatCard(icon: "camera.viewfinder", value: "\(recordingVM.screenshotCount)", label: "Total", color: GlassDesign.glowCyan)
                GlassStatCard(icon: "camera.fill", value: "\(recordingVM.uniqueScreenshotCount)", label: "Unique", color: GlassDesign.glowPurple)
                GlassStatCard(icon: "hand.tap.fill", value: "\(recordingVM.eventCount)", label: "Events", color: GlassDesign.glowPink)
                GlassStatCard(icon: "list.number", value: "\(recordingVM.currentSession?.groupedSteps.count ?? 0)", label: "Steps", color: .orange)
                GlassStatCard(icon: "app.badge", value: "\(recordingVM.appSegments.count)", label: "Apps", color: GlassDesign.glowCyan)
            }

            Divider().opacity(0.2)

            HStack(spacing: 12) {
                Button(action: {
                    Task { await recordingVM.generateWithAI() }
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                        Text("Generate with AI")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(GlowButtonStyle())
                .disabled(recordingVM.isProcessing)

                Button(action: { recordingVM.generateTemplateSkill() }) {
                    Label("Template Skill", systemImage: "doc.badge.plus")
                }
                .buttonStyle(GhostButtonStyle())
                .disabled(recordingVM.isProcessing)
            }

            // AI Provider indicator
            HStack(spacing: 8) {
                Image(systemName: recordingVM.settings.selectedAIProvider.icon)
                    .font(.caption)
                    .foregroundStyle(recordingVM.settings.selectedAIProvider == .gemini ? .orange : GlassDesign.glowPurple)
                Text("Using \(recordingVM.settings.selectedAIProvider.displayName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                GlassPill(
                    text: recordingVM.settings.selectedAIProvider.speedLabel,
                    color: recordingVM.settings.selectedAIProvider == .gemini ? .orange : GlassDesign.glowPurple,
                    size: .small
                )
                Spacer()
                Text("Change in Settings")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(GlassDesign.panelPadding)
        .glassPanel(glow: .green)
    }

    // MARK: - Analysis Progress Panel

    private var analysisProgressPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            analysisHeader
            analysisProgressBar
            analysisStagesList
            analysisDetailBanner
        }
        .padding(GlassDesign.panelPadding)
        .glassPanel(glow: GlassDesign.glowPurple)
    }

    private var analysisHeader: some View {
        HStack {
            HStack(spacing: 10) {
                Image(systemName: "brain.head.profile")
                    .foregroundStyle(GlassDesign.accentGradient)
                Text("AI Analysis")
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            Spacer()
            if recordingVM.isProcessing {
                ProgressView()
                    .scaleEffect(0.7)
                    .tint(GlassDesign.glowPurple)
            }
            GlassPill(
                text: "Stage \(max(recordingVM.currentStageIndex + 1, 1))/\(recordingVM.analysisStages.count)",
                color: GlassDesign.glowPurple
            )
            Text("\(Int(recordingVM.processingProgress * 100))%")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(GlassDesign.accentGradient)
        }
    }

    private var analysisProgressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.06))
                    .frame(height: 6)
                RoundedRectangle(cornerRadius: 4)
                    .fill(GlassDesign.accentGradient)
                    .frame(width: geo.size.width * recordingVM.processingProgress, height: 6)
                    .shadow(color: GlassDesign.glowPurple.opacity(0.4), radius: 6)
            }
        }
        .frame(height: 6)
    }

    private var analysisStagesList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(recordingVM.analysisStages.enumerated()), id: \.element.id) { index, stage in
                analysisStageRow(index: index, stage: stage)
            }
        }
    }

    private func analysisStageRow(index: Int, stage: AnalysisStage) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                stageIndicator(stage: stage)
                if index < recordingVM.analysisStages.count - 1 {
                    Rectangle()
                        .fill(stageLineColor(stage: stage))
                        .frame(width: 2, height: 20)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(stage.title)
                    .font(.system(size: 13, weight: stage.status == .inProgress ? .semibold : .regular))
                    .foregroundStyle(stage.status == .pending ? Color.secondary.opacity(0.5) : Color.primary)
                Text(stage.description)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    @ViewBuilder
    private var analysisDetailBanner: some View {
        if !recordingVM.currentStageDetail.isEmpty {
            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(GlassDesign.glowCyan)
                Text(recordingVM.currentStageDetail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .glassCard(accent: GlassDesign.glowCyan)
        }
    }

    // MARK: - Skill Result Panel

    private func skillResultPanel(skill: GeneratedSkill) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Image(systemName: "doc.richtext")
                            .foregroundStyle(GlassDesign.accentGradient)
                        Text("Generated Skill")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    HStack(spacing: 8) {
                        Text(skill.name)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let score = skill.qualityScore {
                            QualityBadgeCompact(score: score)
                        }
                    }
                }
                Spacer()

                HStack(spacing: 8) {
                    Button(action: { showPlayback = true }) {
                        Label("Walkthrough", systemImage: "play.rectangle.fill")
                    }
                    .buttonStyle(GhostButtonStyle())

                    Button(action: { skillsVM.addSkill(skill) }) {
                        Label("Add to Library", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(GlowButtonStyle(isCompact: true))

                    Button(action: { ExportService().exportAsMarkdown(skill: skill) }) {
                        Label("Export", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(GhostButtonStyle(accentColor: GlassDesign.glowCyan))

                    Button(action: { ExportService().copyToClipboard(skill: skill) }) {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(GhostButtonStyle(accentColor: .secondary))
                }
            }

            Divider().opacity(0.2)

            ScrollView {
                Text(skill.markdownContent)
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            }
            .frame(maxHeight: 400)
            .background(
                RoundedRectangle(cornerRadius: GlassDesign.smallCornerRadius)
                    .fill(Color.black.opacity(0.2))
            )
            .overlay(
                RoundedRectangle(cornerRadius: GlassDesign.smallCornerRadius)
                    .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
            )
        }
        .padding(GlassDesign.panelPadding)
        .glassPanel(glow: GlassDesign.glowPurple)
    }

    // MARK: - Helpers

    @ViewBuilder
    private func stageIndicator(stage: AnalysisStage) -> some View {
        switch stage.status {
        case .pending:
            Circle()
                .stroke(Color.white.opacity(0.1), lineWidth: 1.5)
                .frame(width: 22, height: 22)
                .overlay(
                    Text("\(stage.index + 1)")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.tertiary)
                )
        case .inProgress:
            ZStack {
                Circle()
                    .fill(GlassDesign.glowPurple.opacity(0.15))
                    .frame(width: 22, height: 22)
                ProgressView()
                    .scaleEffect(0.5)
                    .tint(GlassDesign.glowPurple)
            }
        case .completed:
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.15))
                    .frame(width: 22, height: 22)
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.green)
            }
        case .failed:
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.15))
                    .frame(width: 22, height: 22)
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.red)
            }
        }
    }

    private func stageLineColor(stage: AnalysisStage) -> Color {
        switch stage.status {
        case .completed: return .green.opacity(0.3)
        case .inProgress: return GlassDesign.glowPurple.opacity(0.3)
        default: return .white.opacity(0.05)
        }
    }

    private func appColor(for index: Int) -> Color {
        let colors: [Color] = [GlassDesign.glowPurple, GlassDesign.glowCyan, .orange, .green, GlassDesign.glowPink, .teal, .indigo, .mint]
        return colors[index % colors.count]
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let m = Int(duration) / 60
        let s = Int(duration) % 60
        return String(format: "%02d:%02d", m, s)
    }
}
