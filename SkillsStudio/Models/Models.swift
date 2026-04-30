import Foundation
import SwiftUI

// MARK: - Recording Session

class RecordingSession: Identifiable, ObservableObject {
    let id = UUID()
    let startTime: Date
    var endTime: Date?
    var rawEvents: [CapturedEvent] = []
    var screenshots: [ScreenshotData] = []
    var groupedSteps: [WorkflowStep] = []
    var journeyStory: String?
    var generatedSkill: GeneratedSkill?
    var screenshotObservations: [ScreenshotObservation] = []
    var userTitle: String = ""
    var userDescription: String = ""

    init(startTime: Date = Date()) {
        self.startTime = startTime
    }

    var duration: TimeInterval {
        (endTime ?? Date()).timeIntervalSince(startTime)
    }

    var formattedDuration: String {
        let m = Int(duration) / 60
        let s = Int(duration) % 60
        return String(format: "%02d:%02d", m, s)
    }

    var formattedDate: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: startTime)
    }
}

// MARK: - Captured Event

struct CapturedEvent: Identifiable {
    let id = UUID()
    let timestamp: Date
    let eventType: EventType
    let description: String
    let applicationName: String?
    let metadata: [String: String]

    init(timestamp: Date = Date(), eventType: EventType, description: String, applicationName: String? = nil, metadata: [String: String] = [:]) {
        self.timestamp = timestamp
        self.eventType = eventType
        self.description = description
        self.applicationName = applicationName
        self.metadata = metadata
    }
}

enum EventType: String, CaseIterable {
    case click
    case keyPress
    case appSwitch
    case screenshot
    case scroll
    case textInput

    var icon: String {
        switch self {
        case .click: return "cursorarrow.click"
        case .keyPress: return "keyboard"
        case .appSwitch: return "app.badge.checkmark"
        case .screenshot: return "camera.viewfinder"
        case .scroll: return "scroll"
        case .textInput: return "character.cursor.ibeam"
        }
    }

    var label: String {
        switch self {
        case .click: return "Click"
        case .keyPress: return "Key Press"
        case .appSwitch: return "App Switch"
        case .screenshot: return "Screenshot"
        case .scroll: return "Scroll"
        case .textInput: return "Text Input"
        }
    }
}

// MARK: - Screenshot Data

struct ScreenshotData: Identifiable {
    let id = UUID()
    let timestamp: Date
    let image: NSImage
    var ocrText: String?
    var applicationName: String?
    var perceptualHash: UInt64?
    var isDuplicate: Bool = false

    init(timestamp: Date = Date(), image: NSImage, ocrText: String? = nil, applicationName: String? = nil) {
        self.timestamp = timestamp
        self.image = image
        self.ocrText = ocrText
        self.applicationName = applicationName
    }
}

// MARK: - Workflow Step (App-Aware)

struct WorkflowStep: Identifiable {
    let id = UUID()
    let stepNumber: Int
    let title: String
    let description: String
    let events: [CapturedEvent]
    let screenshots: [ScreenshotData]
    let startTime: Date
    let endTime: Date
    let applicationName: String?
    let appSegment: AppSegment?

    init(stepNumber: Int, title: String, description: String, events: [CapturedEvent], screenshots: [ScreenshotData], startTime: Date, endTime: Date, applicationName: String?, appSegment: AppSegment? = nil) {
        self.stepNumber = stepNumber
        self.title = title
        self.description = description
        self.events = events
        self.screenshots = screenshots
        self.startTime = startTime
        self.endTime = endTime
        self.applicationName = applicationName
        self.appSegment = appSegment
    }

    var formattedTimeRange: String {
        let f = DateFormatter()
        f.timeStyle = .medium
        return "\(f.string(from: startTime)) - \(f.string(from: endTime))"
    }
}

// MARK: - App Segment (for App-Aware Grouping)

struct AppSegment: Identifiable {
    let id = UUID()
    let applicationName: String
    let startTime: Date
    let endTime: Date
    let eventCount: Int
    let screenshotCount: Int

    var duration: TimeInterval {
        endTime.timeIntervalSince(startTime)
    }

    var formattedDuration: String {
        let s = Int(duration)
        if s < 60 { return "\(s)s" }
        return "\(s / 60)m \(s % 60)s"
    }
}

// MARK: - Screenshot Observation (AI-generated factual description)

struct ScreenshotObservation: Identifiable, Codable {
    let id: UUID
    let screenshotIndex: Int
    let timestamp: Date
    let applicationName: String
    let visibleElements: [String]
    let screenText: String
    let cursorContext: String?
    let changeFromPrevious: String?
    let rawDescription: String

    init(id: UUID = UUID(), screenshotIndex: Int, timestamp: Date, applicationName: String, visibleElements: [String] = [], screenText: String = "", cursorContext: String? = nil, changeFromPrevious: String? = nil, rawDescription: String = "") {
        self.id = id
        self.screenshotIndex = screenshotIndex
        self.timestamp = timestamp
        self.applicationName = applicationName
        self.visibleElements = visibleElements
        self.screenText = screenText
        self.cursorContext = cursorContext
        self.changeFromPrevious = changeFromPrevious
        self.rawDescription = rawDescription
    }

    var formattedTimestamp: String {
        let f = DateFormatter()
        f.timeStyle = .medium
        return f.string(from: timestamp)
    }

    /// Summary for display in UI
    var summary: String {
        var parts: [String] = []
        parts.append(applicationName)
        if !visibleElements.isEmpty {
            parts.append("\(visibleElements.count) UI elements")
        }
        if !screenText.isEmpty {
            parts.append("OCR: \(String(screenText.prefix(50)))...")
        }
        return parts.joined(separator: " | ")
    }
}

// MARK: - Skill Quality Score

struct SkillQualityScore: Codable {
    let overall: Double // 0-100
    let screenshotCoverage: Double // 0-100
    let ocrDensity: Double // 0-100
    let eventDiversity: Double // 0-100
    let stepCompleteness: Double // 0-100
    let aiConfidence: Double // 0-100

    var grade: String {
        switch overall {
        case 90...100: return "A+"
        case 80..<90: return "A"
        case 70..<80: return "B"
        case 60..<70: return "C"
        case 50..<60: return "D"
        default: return "F"
        }
    }

    var gradeColor: Color {
        switch overall {
        case 80...100: return .green
        case 60..<80: return .orange
        default: return .red
        }
    }

    var summary: String {
        switch overall {
        case 90...100: return "Excellent skill quality. Ready to share."
        case 80..<90: return "Good quality. Minor improvements possible."
        case 70..<80: return "Decent quality. Consider re-recording some steps."
        case 60..<70: return "Fair quality. More screenshots or detail recommended."
        default: return "Low quality. Consider re-recording with more detail."
        }
    }
}

// MARK: - Skill Pack Manifest (for Collaborative Skills)

struct SkillPackManifest: Codable {
    let version: String
    let name: String
    let description: String
    let category: String
    let tags: [String]
    let author: String
    let createdAt: Date
    let screenshotCount: Int
    let qualityScore: Double?

    init(skill: GeneratedSkill, screenshotCount: Int) {
        self.version = "1.0"
        self.name = skill.name
        self.description = skill.description
        self.category = skill.category.rawValue
        self.tags = skill.tags
        self.author = NSFullUserName()
        self.createdAt = skill.createdAt
        self.screenshotCount = screenshotCount
        self.qualityScore = skill.qualityScore?.overall
    }
}

// MARK: - Generated Skill

struct GeneratedSkill: Identifiable, Codable {
    let id: UUID
    var name: String
    var description: String
    var markdownContent: String
    var category: SkillCategory
    var tags: [String]
    var remarks: [SkillRemark]
    var isFavorite: Bool
    let createdAt: Date
    var updatedAt: Date
    var sessionId: UUID?
    var screenshotPaths: [String]
    var qualityScore: SkillQualityScore?

    init(id: UUID = UUID(), name: String, description: String, markdownContent: String, category: SkillCategory = .other, tags: [String] = [], remarks: [SkillRemark] = [], isFavorite: Bool = false, createdAt: Date = Date(), updatedAt: Date = Date(), sessionId: UUID? = nil, screenshotPaths: [String] = [], qualityScore: SkillQualityScore? = nil) {
        self.id = id
        self.name = name
        self.description = description
        self.markdownContent = markdownContent
        self.category = category
        self.tags = tags
        self.remarks = remarks
        self.isFavorite = isFavorite
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.sessionId = sessionId
        self.screenshotPaths = screenshotPaths
        self.qualityScore = qualityScore
    }

    var skillDirectoryName: String {
        name.lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "[^a-z0-9\\-]", with: "", options: .regularExpression)
    }

    var formattedDate: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: createdAt)
    }
}

// MARK: - Skill Category

enum SkillCategory: String, CaseIterable, Codable {
    case development = "Development"
    case design = "Design"
    case dataAnalysis = "Data Analysis"
    case writing = "Writing"
    case communication = "Communication"
    case devops = "DevOps"
    case research = "Research"
    case productivity = "Productivity"
    case testing = "Testing"
    case sales = "Sales"
    case other = "Other"

    var icon: String {
        switch self {
        case .development: return "chevron.left.forwardslash.chevron.right"
        case .design: return "paintbrush"
        case .dataAnalysis: return "chart.bar"
        case .writing: return "doc.text"
        case .communication: return "bubble.left.and.bubble.right"
        case .devops: return "server.rack"
        case .research: return "magnifyingglass"
        case .productivity: return "bolt"
        case .testing: return "checkmark.shield"
        case .sales: return "dollarsign.circle"
        case .other: return "ellipsis.circle"
        }
    }

    var color: Color {
        switch self {
        case .development: return .blue
        case .design: return .purple
        case .dataAnalysis: return .orange
        case .writing: return .green
        case .communication: return .cyan
        case .devops: return .red
        case .research: return .indigo
        case .productivity: return .yellow
        case .testing: return .mint
        case .sales: return .pink
        case .other: return .gray
        }
    }
}

// MARK: - Skill Remark

struct SkillRemark: Identifiable, Codable {
    let id: UUID
    let text: String
    let createdAt: Date
    let attachedToStep: Int?

    init(id: UUID = UUID(), text: String, createdAt: Date = Date(), attachedToStep: Int? = nil) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
        self.attachedToStep = attachedToStep
    }
}

// MARK: - Analysis Stage

struct AnalysisStage: Identifiable {
    let id = UUID()
    let index: Int
    let title: String
    let description: String
    let icon: String
    var status: AnalysisStatus

    enum AnalysisStatus: Equatable {
        case pending
        case inProgress
        case completed
        case failed(String)

        static func == (lhs: AnalysisStatus, rhs: AnalysisStatus) -> Bool {
            switch (lhs, rhs) {
            case (.pending, .pending): return true
            case (.inProgress, .inProgress): return true
            case (.completed, .completed): return true
            case (.failed(let a), .failed(let b)): return a == b
            default: return false
            }
        }
    }
}

// MARK: - AI Provider

enum AIProvider: String, CaseIterable, Identifiable {
    case gemini = "Gemini"
    case manus = "Manus"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .gemini: return "Gemini 2.5 Flash"
        case .manus: return "Manus AI Agent"
        }
    }

    var description: String {
        switch self {
        case .gemini: return "Fast, direct API call. Best for quick skill captures."
        case .manus: return "Deep analysis with full agent reasoning. Best for complex multi-app workflows."
        }
    }

    var icon: String {
        switch self {
        case .gemini: return "bolt.fill"
        case .manus: return "brain.head.profile"
        }
    }

    var speedLabel: String {
        switch self {
        case .gemini: return "~5-10s"
        case .manus: return "~30-90s"
        }
    }
}

// MARK: - App Settings

class AppSettings: ObservableObject {
    @Published var captureInterval: Double = 3.0
    @Published var enableOCR: Bool = true
    @Published var enableEventMonitoring: Bool = true
    @Published var enableDeduplication: Bool = true
    @Published var deduplicationThreshold: Double = 0.92
    @Published var selectedAIProvider: AIProvider = .gemini
    @Published var geminiApiKey: String = ""
    @Published var manusApiKey: String = ""
    @Published var openaiApiKey: String = ""
    @Published var skillsExportPath: String = ""
    @Published var maxScreenshots: Int = 100

    init() {
        if let path = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            skillsExportPath = path.appendingPathComponent("SkillsStudio").path
        }
    }
}

// MARK: - Navigation

enum NavigationItem: Hashable {
    case recorder
    case sessions
    case skillLibrary
    case settings
}

enum RecordingState: Equatable {
    case idle
    case recording
    case paused
    case stopped
    case processing
}
