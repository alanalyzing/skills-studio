import Foundation
import SwiftUI

@MainActor
class RecordingViewModel: ObservableObject {
    // Pre-recording metadata
    @Published var skillTitle: String = ""
    @Published var skillDescription: String = ""

    // Recording state
    @Published var isRecording = false
    @Published var isPaused = false
    @Published var recordingState: RecordingState = .idle
    @Published var recordingDuration: TimeInterval = 0
    @Published var currentSession: RecordingSession?
    @Published var statusMessage = "Ready to record"

    // Processing state
    @Published var isProcessing = false
    @Published var processingProgress: Double = 0
    @Published var showAnalysisPanel = false
    @Published var analysisStages: [AnalysisStage] = []
    @Published var currentStageIndex: Int = -1
    @Published var currentStageDetail: String = ""

    // Counts
    @Published var eventCount = 0
    @Published var screenshotCount = 0
    @Published var uniqueScreenshotCount = 0
    @Published var duplicatesRemoved = 0

    // App segments (for app-aware grouping)
    @Published var appSegments: [AppSegment] = []

    // Services
    let screenCaptureService = ScreenCaptureService()
    let eventMonitorService = EventMonitorService()
    let ocrService = OCRService()
    let eventGroupingService = EventGroupingService()
    let skillGeneratorService = SkillGeneratorService()
    let deduplicationService = ScreenshotDeduplicationService()
    let qualityService = SkillQualityService()

    // Dynamic Island
    let dynamicIslandController = DynamicIslandController()

    private var durationTimer: Timer?
    var settings: AppSettings

    var canStartRecording: Bool {
        !skillTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(settings: AppSettings) {
        self.settings = settings
        initializeAnalysisStages()
    }

    private func initializeAnalysisStages() {
        analysisStages = [
            AnalysisStage(index: 0, title: "Preparing Data", description: "Collecting screenshots, events, and OCR data", icon: "doc.on.clipboard", status: .pending),
            AnalysisStage(index: 1, title: "Deduplicating Screenshots", description: "Removing near-duplicate screenshots using perceptual hashing", icon: "rectangle.on.rectangle.slash", status: .pending),
            AnalysisStage(index: 2, title: "Observing Screenshots", description: "AI describes exactly what is visible in each screenshot (no guessing)", icon: "eye", status: .pending),
            AnalysisStage(index: 3, title: "Building Context", description: "Organizing observations with events and workflow steps", icon: "text.alignleft", status: .pending),
            AnalysisStage(index: 4, title: "Interpreting Workflow", description: "AI connects observations into a coherent user story with evidence", icon: "brain.head.profile", status: .pending),
            AnalysisStage(index: 5, title: "Generating SKILL.md", description: "AI writes the skill document grounded in verified observations", icon: "doc.text", status: .pending),
            AnalysisStage(index: 6, title: "Computing Quality Score", description: "Evaluating skill quality across 5 dimensions", icon: "chart.bar.fill", status: .pending),
            AnalysisStage(index: 7, title: "Finalizing Skill", description: "Parsing output, extracting metadata, saving", icon: "checkmark.seal", status: .pending)
        ]
    }

    func startRecording() {
        guard canStartRecording else { return }

        let session = RecordingSession()
        session.userTitle = skillTitle
        session.userDescription = skillDescription
        currentSession = session
        isRecording = true
        isPaused = false
        recordingState = .recording
        recordingDuration = 0
        eventCount = 0
        screenshotCount = 0
        uniqueScreenshotCount = 0
        duplicatesRemoved = 0
        statusMessage = "Recording..."

        // Show Dynamic Island
        dynamicIslandController.show(recordingVM: self)

        durationTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self, self.isRecording, !self.isPaused else { return }
                self.recordingDuration += 1
            }
        }

        eventMonitorService.startMonitoring()

        screenCaptureService.startCapturing(interval: settings.captureInterval) { [weak self] image in
            Task { @MainActor [weak self] in
                guard let self = self, let session = self.currentSession else { return }

                var ocrText: String? = nil
                if self.settings.enableOCR {
                    ocrText = await self.ocrService.recognizeText(from: image)
                }

                var screenshot = ScreenshotData(
                    image: image,
                    ocrText: ocrText,
                    applicationName: NSWorkspace.shared.frontmostApplication?.localizedName
                )

                // Real-time deduplication check
                if self.settings.enableDeduplication {
                    screenshot.perceptualHash = self.deduplicationService.computePerceptualHash(for: image)
                    if let lastScreenshot = session.screenshots.last,
                       let lastHash = lastScreenshot.perceptualHash,
                       let currentHash = screenshot.perceptualHash {
                        let sim = self.deduplicationService.similarity(lastHash, currentHash)
                        if sim >= self.settings.deduplicationThreshold {
                            screenshot.isDuplicate = true
                            self.duplicatesRemoved += 1
                        }
                    }
                }

                session.screenshots.append(screenshot)
                self.screenshotCount = session.screenshots.count
                self.uniqueScreenshotCount = session.screenshots.filter { !$0.isDuplicate }.count

                let event = CapturedEvent(
                    eventType: .screenshot,
                    description: "Screenshot captured" + (screenshot.isDuplicate ? " (duplicate)" : "") + (ocrText != nil ? " (OCR: \(ocrText!.prefix(50))...)" : ""),
                    applicationName: screenshot.applicationName
                )
                session.rawEvents.append(event)
                self.eventCount = session.rawEvents.count
            }
        }
    }

    func pauseRecording() {
        isPaused = true
        recordingState = .paused
        statusMessage = "Paused"
        screenCaptureService.stopCapturing()
    }

    func resumeRecording() {
        isPaused = false
        recordingState = .recording
        statusMessage = "Recording..."
        screenCaptureService.startCapturing(interval: settings.captureInterval) { [weak self] image in
            Task { @MainActor [weak self] in
                guard let self = self, let session = self.currentSession else { return }
                var screenshot = ScreenshotData(image: image, applicationName: NSWorkspace.shared.frontmostApplication?.localizedName)

                if self.settings.enableDeduplication {
                    screenshot.perceptualHash = self.deduplicationService.computePerceptualHash(for: image)
                    if let lastScreenshot = session.screenshots.last,
                       let lastHash = lastScreenshot.perceptualHash,
                       let currentHash = screenshot.perceptualHash {
                        let sim = self.deduplicationService.similarity(lastHash, currentHash)
                        if sim >= self.settings.deduplicationThreshold {
                            screenshot.isDuplicate = true
                            self.duplicatesRemoved += 1
                        }
                    }
                }

                session.screenshots.append(screenshot)
                self.screenshotCount = session.screenshots.count
                self.uniqueScreenshotCount = session.screenshots.filter { !$0.isDuplicate }.count
            }
        }
    }

    func stopRecording() {
        isRecording = false
        isPaused = false
        recordingState = .stopped
        statusMessage = "Recording stopped"
        durationTimer?.invalidate()
        durationTimer = nil
        screenCaptureService.stopCapturing()
        eventMonitorService.stopMonitoring()

        // Dismiss Dynamic Island
        dynamicIslandController.dismiss()

        if let session = currentSession {
            session.endTime = Date()
            session.rawEvents.append(contentsOf: eventMonitorService.recentEvents)
            eventCount = session.rawEvents.count

            // App-aware step grouping
            let steps = eventGroupingService.groupEvents(events: session.rawEvents, screenshots: session.screenshots)
            session.groupedSteps = steps

            // Build app segments
            appSegments = eventGroupingService.buildAppSegments(events: session.rawEvents, screenshots: session.screenshots)
        }
    }

    func generateWithAI() async {
        guard let session = currentSession else { return }

        let provider = settings.selectedAIProvider
        isProcessing = true
        recordingState = .processing
        showAnalysisPanel = true
        processingProgress = 0
        initializeAnalysisStages()
        currentStageIndex = -1
        currentStageDetail = ""
        statusMessage = "Generating skill with \(provider.displayName)..."

        // Get the appropriate API key for the selected provider
        let apiKey: String
        switch provider {
        case .gemini:
            apiKey = settings.geminiApiKey
        case .manus:
            apiKey = settings.manusApiKey
        }

        do {
            let skill = try await skillGeneratorService.generateSkill(
                from: session,
                userTitle: skillTitle,
                userDescription: skillDescription,
                provider: provider,
                apiKey: apiKey
            ) { [weak self] stageIndex, detail in
                Task { @MainActor [weak self] in
                    guard let self = self else { return }

                    // Complete previous stage
                    if self.currentStageIndex >= 0 && self.currentStageIndex < self.analysisStages.count {
                        self.analysisStages[self.currentStageIndex].status = .completed
                    }

                    // Start new stage
                    self.currentStageIndex = stageIndex
                    self.currentStageDetail = detail
                    if stageIndex < self.analysisStages.count {
                        self.analysisStages[stageIndex].status = .inProgress
                    }
                    self.processingProgress = Double(stageIndex + 1) / Double(self.analysisStages.count)
                }
            }

            // Compute quality score
            updateStage(6, detail: "Evaluating skill quality across 5 dimensions...")
            let qualityScore = qualityService.computeScore(session: session, skill: skill)
            var finalSkill = skill
            finalSkill.qualityScore = qualityScore

            // Complete quality stage
            updateStage(7, detail: "Saving skill and metadata...")

            // Complete the last stage
            if currentStageIndex >= 0 && currentStageIndex < analysisStages.count {
                analysisStages[currentStageIndex].status = .completed
            }
            processingProgress = 1.0
            currentStageDetail = ""

            session.generatedSkill = finalSkill
            statusMessage = "Skill generated! Quality: \(qualityScore.grade) (\(Int(qualityScore.overall))/100)"
        } catch {
            statusMessage = "Error: \(error.localizedDescription)"
            if currentStageIndex >= 0 && currentStageIndex < analysisStages.count {
                analysisStages[currentStageIndex].status = .failed(error.localizedDescription)
            }
        }

        isProcessing = false
    }

    private func updateStage(_ index: Int, detail: String) {
        if currentStageIndex >= 0 && currentStageIndex < analysisStages.count {
            analysisStages[currentStageIndex].status = .completed
        }
        currentStageIndex = index
        currentStageDetail = detail
        if index < analysisStages.count {
            analysisStages[index].status = .inProgress
        }
        processingProgress = Double(index + 1) / Double(analysisStages.count)
    }

    func generateTemplateSkill() {
        guard let session = currentSession else { return }

        var skill = skillGeneratorService.generateTemplateSkill(
            from: session,
            userTitle: skillTitle.isEmpty ? "Untitled Skill" : skillTitle,
            userDescription: skillDescription
        )

        // Compute quality score for template too
        let qualityScore = qualityService.computeScore(session: session, skill: skill)
        skill.qualityScore = qualityScore

        session.generatedSkill = skill
        statusMessage = "Template skill generated. Quality: \(qualityScore.grade)"
    }

    func resetForNewRecording() {
        currentSession = nil
        skillTitle = ""
        skillDescription = ""
        isRecording = false
        isPaused = false
        recordingState = .idle
        isProcessing = false
        showAnalysisPanel = false
        processingProgress = 0
        recordingDuration = 0
        eventCount = 0
        screenshotCount = 0
        uniqueScreenshotCount = 0
        duplicatesRemoved = 0
        appSegments = []
        statusMessage = "Ready to record"
        initializeAnalysisStages()
        currentStageIndex = -1
        currentStageDetail = ""
        dynamicIslandController.dismiss()
    }
}
