import SwiftUI

/// Skill Playback / Walkthrough Mode — Liquid Glass Edition.
/// An immersive guided replay with glass panels, glow effects, and smooth transitions.
struct PlaybackView: View {
    let skill: GeneratedSkill
    let session: RecordingSession?

    @State private var currentStepIndex = 0
    @State private var isPlaying = false
    @State private var playbackTimer: Timer?
    @State private var playbackSpeed: Double = 5.0
    @State private var showObservations = true
    @Environment(\.dismiss) var dismiss

    private var replaySteps: [ReplayStep] {
        buildReplaySteps()
    }

    var body: some View {
        ZStack {
            MeshBackground()

            VStack(spacing: 0) {
                // Top bar
                playbackHeader
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)

                // Main content
                HStack(spacing: 16) {
                    // Left: Screenshot
                    screenshotPanel
                        .frame(minWidth: 500)

                    // Right: Step content
                    stepContentPanel
                        .frame(width: 380)
                }
                .padding(.horizontal, 20)

                // Bottom: Controls
                playbackControls
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .padding(.top, 12)
            }
        }
        .frame(minWidth: 980, minHeight: 680)
        .onDisappear {
            stopPlayback()
        }
    }

    // MARK: - Header

    private var playbackHeader: some View {
        HStack(spacing: 12) {
            Image(systemName: "play.rectangle.fill")
                .font(.system(size: 16))
                .foregroundStyle(GlassDesign.accentGradient)

            Text("Skill Walkthrough")
                .font(.system(size: 15, weight: .semibold))

            Text("—")
                .foregroundStyle(.tertiary)

            Text(skill.name)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.secondary)

            Spacer()

            // Toggle observations
            HStack(spacing: 6) {
                Image(systemName: showObservations ? "eye.fill" : "eye.slash")
                    .font(.system(size: 11))
                    .foregroundStyle(showObservations ? GlassDesign.glowCyan : .secondary)
                Toggle("Observations", isOn: $showObservations)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .glassCard(cornerRadius: 8)

            if let score = skill.qualityScore {
                HStack(spacing: 4) {
                    Text(score.grade)
                        .font(.system(size: 13, weight: .bold))
                    Text("\(Int(score.overall))")
                        .font(.system(size: 11, design: .monospaced))
                }
                .foregroundStyle(score.gradeColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(score.gradeColor.opacity(0.12))
                )
                .overlay(
                    Capsule()
                        .stroke(score.gradeColor.opacity(0.2), lineWidth: 0.5)
                )
            }

            Button(action: { dismiss() }) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Color.white.opacity(0.06)))
                    .overlay(Circle().stroke(Color.white.opacity(0.1), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.escape)
        }
        .padding(14)
        .glassPanel(cornerRadius: 14)
    }

    // MARK: - Screenshot Panel

    private var screenshotPanel: some View {
        VStack(spacing: 0) {
            if !replaySteps.isEmpty && currentStepIndex < replaySteps.count {
                let step = replaySteps[currentStepIndex]

                if !step.screenshots.isEmpty {
                    VStack(spacing: 10) {
                        // Screenshot with glass frame
                        Image(nsImage: step.screenshots[0].image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.12), Color.white.opacity(0.03)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                            .shadow(color: GlassDesign.glowPurple.opacity(0.1), radius: 15)
                            .shadow(color: Color.black.opacity(0.2), radius: 8)
                            .padding(16)
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                            .id(currentStepIndex)
                            .animation(.easeInOut(duration: 0.3), value: currentStepIndex)

                        // Metadata bar
                        HStack(spacing: 12) {
                            if let appName = step.screenshots[0].applicationName {
                                GlassPill(text: appName, icon: "app.badge.checkmark", color: GlassDesign.glowCyan, size: .small)
                            }

                            let f = DateFormatter()
                            let _ = f.timeStyle = .medium
                            GlassPill(text: f.string(from: step.screenshots[0].timestamp), icon: "clock", color: .secondary, size: .small)

                            if step.screenshots[0].ocrText != nil {
                                GlassPill(text: "OCR", icon: "text.viewfinder", color: GlassDesign.glowPurple, size: .small)
                            }

                            if step.screenshots.count > 1 {
                                GlassPill(text: "\(step.screenshots.count) screenshots", icon: "photo.stack", color: .orange, size: .small)
                            }
                        }
                        .padding(.bottom, 12)
                    }
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 48))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.15), Color.white.opacity(0.05)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        Text("No screenshot for this step")
                            .font(.system(size: 14))
                            .foregroundStyle(.tertiary)
                        if let appName = step.applicationName {
                            GlassPill(text: appName, icon: "app.fill", color: GlassDesign.glowCyan, size: .small)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassPanel(cornerRadius: 16, glow: GlassDesign.glowPurple, intensity: 0.5)
    }

    // MARK: - Step Content Panel

    private var stepContentPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Step counter header
            HStack {
                HStack(spacing: 6) {
                    Text("Step")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("\(currentStepIndex + 1)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(GlassDesign.accentGradient)
                    Text("of \(max(replaySteps.count, 1))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if !replaySteps.isEmpty {
                    Text("\(Int(Double(currentStepIndex + 1) / Double(replaySteps.count) * 100))%")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(GlassDesign.glowCyan)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Rectangle()
                .fill(Color.white.opacity(0.04))
                .frame(height: 1)

            // Step list
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(replaySteps.enumerated()), id: \.offset) { index, step in
                            GlassReplayStepRow(
                                step: step,
                                index: index,
                                isCurrent: index == currentStepIndex,
                                isCompleted: index < currentStepIndex,
                                showObservations: showObservations && index == currentStepIndex
                            )
                            .id(index)
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    currentStepIndex = index
                                }
                            }
                        }
                    }
                    .padding(10)
                }
                .onChange(of: currentStepIndex) { _, newValue in
                    withAnimation {
                        proxy.scrollTo(newValue, anchor: .center)
                    }
                }
            }
        }
        .glassPanel(cornerRadius: 16, intensity: 0.7)
    }

    // MARK: - Playback Controls

    private var playbackControls: some View {
        VStack(spacing: 10) {
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white.opacity(0.06))
                        .frame(height: 5)

                    RoundedRectangle(cornerRadius: 3)
                        .fill(GlassDesign.accentGradient)
                        .frame(
                            width: replaySteps.isEmpty ? 0 : geo.size.width * CGFloat(currentStepIndex + 1) / CGFloat(replaySteps.count),
                            height: 5
                        )
                        .shadow(color: GlassDesign.glowPurple.opacity(0.4), radius: 4)
                        .animation(.easeInOut(duration: 0.3), value: currentStepIndex)
                }
            }
            .frame(height: 5)

            // Controls
            HStack(spacing: 20) {
                // Speed control
                HStack(spacing: 6) {
                    Image(systemName: "gauge.with.dots.needle.33percent")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                    Picker("", selection: $playbackSpeed) {
                        Text("2s").tag(2.0)
                        Text("5s").tag(5.0)
                        Text("8s").tag(8.0)
                        Text("12s").tag(12.0)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                }

                Spacer()

                // Navigation buttons
                glassNavButton(icon: "backward.end.fill", action: goToFirst, disabled: currentStepIndex == 0)

                glassNavButton(icon: "backward.fill", action: goBack, disabled: currentStepIndex == 0)
                    .keyboardShortcut(.leftArrow, modifiers: [])

                // Play/Pause — larger, glowing
                Button(action: { togglePlayback() }) {
                    ZStack {
                        Circle()
                            .fill(GlassDesign.accentGradient)
                            .frame(width: 44, height: 44)
                            .shadow(color: GlassDesign.glowPurple.opacity(isPlaying ? 0.5 : 0.3), radius: isPlaying ? 12 : 8)

                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.space, modifiers: [])

                glassNavButton(icon: "forward.fill", action: goForward, disabled: currentStepIndex >= replaySteps.count - 1)
                    .keyboardShortcut(.rightArrow, modifiers: [])

                glassNavButton(icon: "forward.end.fill", action: goToLast, disabled: currentStepIndex >= replaySteps.count - 1)

                Spacer()

                // Step indicator
                Text("\(currentStepIndex + 1) / \(replaySteps.count)")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(.tertiary)
                    .frame(width: 60)
            }
        }
        .padding(14)
        .glassPanel(cornerRadius: 14)
    }

    // MARK: - Glass Nav Button

    private func glassNavButton(icon: String, action: @escaping () -> Void, disabled: Bool) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(disabled ? .tertiary : .secondary)
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(Color.white.opacity(disabled ? 0.02 : 0.06))
                )
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(disabled ? 0.04 : 0.1), lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    // MARK: - Playback Logic

    private func togglePlayback() {
        if isPlaying { stopPlayback() } else { startPlayback() }
    }

    private func startPlayback() {
        isPlaying = true
        playbackTimer = Timer.scheduledTimer(withTimeInterval: playbackSpeed, repeats: true) { _ in
            DispatchQueue.main.async {
                if currentStepIndex < replaySteps.count - 1 {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        currentStepIndex += 1
                    }
                } else {
                    stopPlayback()
                }
            }
        }
    }

    private func stopPlayback() {
        isPlaying = false
        playbackTimer?.invalidate()
        playbackTimer = nil
    }

    private func goBack() {
        stopPlayback()
        withAnimation { currentStepIndex = max(0, currentStepIndex - 1) }
    }

    private func goForward() {
        stopPlayback()
        withAnimation { currentStepIndex = min(replaySteps.count - 1, currentStepIndex + 1) }
    }

    private func goToFirst() {
        stopPlayback()
        withAnimation { currentStepIndex = 0 }
    }

    private func goToLast() {
        stopPlayback()
        withAnimation { currentStepIndex = replaySteps.count - 1 }
    }

    // MARK: - Build Replay Steps from Session Data

    private func buildReplaySteps() -> [ReplayStep] {
        guard let session = session else {
            return parseMarkdownSteps()
        }

        let workflowSteps = session.groupedSteps
        let allScreenshots = session.screenshots.filter { !$0.isDuplicate }
        let observations = session.screenshotObservations

        if !workflowSteps.isEmpty {
            var replaySteps: [ReplayStep] = []

            for step in workflowSteps {
                let stepScreenshots = allScreenshots.filter { ss in
                    ss.timestamp >= step.startTime.addingTimeInterval(-2) &&
                    ss.timestamp <= step.endTime.addingTimeInterval(2)
                }

                let stepObservations = observations.filter { obs in
                    stepScreenshots.contains { ss in
                        abs(ss.timestamp.timeIntervalSince(obs.timestamp)) < 3
                    }
                }

                let replayStep = ReplayStep(
                    title: step.title,
                    description: step.description,
                    applicationName: step.applicationName,
                    timeRange: step.formattedTimeRange,
                    screenshots: stepScreenshots,
                    observations: stepObservations,
                    stepNumber: step.stepNumber
                )
                replaySteps.append(replayStep)
            }

            let assignedTimestamps = Set(replaySteps.flatMap { $0.screenshots.map { $0.timestamp } })
            let unassigned = allScreenshots.filter { !assignedTimestamps.contains($0.timestamp) }

            if !unassigned.isEmpty && replaySteps.isEmpty {
                for (i, ss) in unassigned.enumerated() {
                    let obs = observations.first { abs($0.timestamp.timeIntervalSince(ss.timestamp)) < 3 }
                    let replayStep = ReplayStep(
                        title: obs?.applicationName ?? ss.applicationName ?? "Screenshot \(i + 1)",
                        description: obs?.rawDescription ?? ss.ocrText?.prefix(100).description ?? "Captured screenshot",
                        applicationName: ss.applicationName,
                        timeRange: nil,
                        screenshots: [ss],
                        observations: obs != nil ? [obs!] : [],
                        stepNumber: i + 1
                    )
                    replaySteps.append(replayStep)
                }
            }

            return replaySteps.isEmpty ? fallbackSteps(allScreenshots: allScreenshots, observations: observations) : replaySteps
        }

        return fallbackSteps(allScreenshots: allScreenshots, observations: observations)
    }

    private func fallbackSteps(allScreenshots: [ScreenshotData], observations: [ScreenshotObservation]) -> [ReplayStep] {
        if allScreenshots.isEmpty {
            return parseMarkdownSteps()
        }

        return allScreenshots.enumerated().map { (i, ss) in
            let obs = observations.first { abs($0.timestamp.timeIntervalSince(ss.timestamp)) < 3 }
            return ReplayStep(
                title: obs?.applicationName ?? ss.applicationName ?? "Screenshot \(i + 1)",
                description: obs?.rawDescription ?? ss.ocrText?.prefix(200).description ?? "Captured screenshot",
                applicationName: ss.applicationName,
                timeRange: nil,
                screenshots: [ss],
                observations: obs != nil ? [obs!] : [],
                stepNumber: i + 1
            )
        }
    }

    private func parseMarkdownSteps() -> [ReplayStep] {
        let lines = skill.markdownContent.components(separatedBy: "\n")
        var parsedSteps: [ReplayStep] = []
        var currentTitle = ""
        var currentBody = ""
        var inStep = false
        var stepNum = 0

        for line in lines {
            if line.hasPrefix("### ") {
                if inStep && !currentTitle.isEmpty {
                    stepNum += 1
                    parsedSteps.append(ReplayStep(
                        title: currentTitle,
                        description: currentBody.trimmingCharacters(in: .whitespacesAndNewlines),
                        applicationName: nil, timeRange: nil,
                        screenshots: [], observations: [],
                        stepNumber: stepNum
                    ))
                }
                currentTitle = String(line.dropFirst(4))
                currentBody = ""
                inStep = true
            } else if inStep {
                currentBody += line + "\n"
            }
        }

        if inStep && !currentTitle.isEmpty {
            stepNum += 1
            parsedSteps.append(ReplayStep(
                title: currentTitle,
                description: currentBody.trimmingCharacters(in: .whitespacesAndNewlines),
                applicationName: nil, timeRange: nil,
                screenshots: [], observations: [],
                stepNumber: stepNum
            ))
        }

        if parsedSteps.isEmpty {
            parsedSteps.append(ReplayStep(
                title: skill.name,
                description: "Full skill content",
                applicationName: nil, timeRange: nil,
                screenshots: [], observations: [],
                stepNumber: 1
            ))
        }

        return parsedSteps
    }
}

// MARK: - Replay Step Model

struct ReplayStep {
    let title: String
    let description: String
    let applicationName: String?
    let timeRange: String?
    let screenshots: [ScreenshotData]
    let observations: [ScreenshotObservation]
    let stepNumber: Int
}

// MARK: - Glass Replay Step Row

struct GlassReplayStepRow: View {
    let step: ReplayStep
    let index: Int
    let isCurrent: Bool
    let isCompleted: Bool
    let showObservations: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            // Step indicator
            ZStack {
                Circle()
                    .fill(
                        isCurrent ? AnyShapeStyle(GlassDesign.accentGradient) :
                        isCompleted ? AnyShapeStyle(GlassDesign.successGradient) :
                        AnyShapeStyle(Color.white.opacity(0.06))
                    )
                    .frame(width: 28, height: 28)
                    .shadow(color: isCurrent ? GlassDesign.glowPurple.opacity(0.3) : Color.clear, radius: 6)

                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    Text("\(index + 1)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(isCurrent ? Color.white : Color.gray)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                // Title
                Text(step.title)
                    .font(.system(size: 12, weight: isCurrent ? .bold : .medium))
                    .foregroundStyle(isCurrent ? .primary : .secondary)
                    .lineLimit(2)

                // Metadata
                if isCurrent {
                    HStack(spacing: 6) {
                        if let appName = step.applicationName {
                            GlassPill(text: appName, icon: "app.badge.checkmark", color: GlassDesign.glowCyan, size: .small)
                        }
                        if let timeRange = step.timeRange {
                            GlassPill(text: timeRange, icon: "clock", color: .secondary, size: .small)
                        }
                        if !step.screenshots.isEmpty {
                            GlassPill(text: "\(step.screenshots.count)", icon: "photo", color: .orange, size: .small)
                        }
                    }
                }

                // Description
                if isCurrent && !step.description.isEmpty {
                    Text(String(step.description.prefix(200)) + (step.description.count > 200 ? "..." : ""))
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .lineLimit(4)
                        .padding(.top, 2)
                }

                // AI Observations
                if showObservations && !step.observations.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            Image(systemName: "eye.fill")
                                .font(.system(size: 9))
                            Text("AI Observations")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(GlassDesign.glowCyan)

                        ForEach(step.observations) { obs in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(obs.rawDescription)
                                    .font(.system(size: 9))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(3)

                                if !obs.visibleElements.isEmpty {
                                    Text("UI: " + obs.visibleElements.prefix(5).joined(separator: ", "))
                                        .font(.system(size: 9))
                                        .foregroundStyle(.tertiary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(GlassDesign.glowCyan.opacity(0.04))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(GlassDesign.glowCyan.opacity(0.1), lineWidth: 0.5)
                    )
                    .padding(.top, 4)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .glassCard(cornerRadius: 10, selected: isCurrent, accent: GlassDesign.glowPurple)
    }
}
