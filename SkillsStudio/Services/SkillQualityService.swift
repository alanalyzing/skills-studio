import Foundation

/// Computes a quality score for a generated skill based on multiple dimensions.
class SkillQualityService {

    func computeScore(
        session: RecordingSession,
        skill: GeneratedSkill
    ) -> SkillQualityScore {
        let screenshotCoverage = computeScreenshotCoverage(session: session)
        let ocrDensity = computeOCRDensity(session: session)
        let eventDiversity = computeEventDiversity(session: session)
        let stepCompleteness = computeStepCompleteness(session: session, skill: skill)
        let aiConfidence = computeAIConfidence(skill: skill)

        // Weighted average
        let overall = (
            screenshotCoverage * 0.25 +
            ocrDensity * 0.15 +
            eventDiversity * 0.20 +
            stepCompleteness * 0.25 +
            aiConfidence * 0.15
        )

        return SkillQualityScore(
            overall: min(100, max(0, overall)),
            screenshotCoverage: screenshotCoverage,
            ocrDensity: ocrDensity,
            eventDiversity: eventDiversity,
            stepCompleteness: stepCompleteness,
            aiConfidence: aiConfidence
        )
    }

    /// Score based on how many unique screenshots were captured relative to duration.
    private func computeScreenshotCoverage(session: RecordingSession) -> Double {
        let uniqueCount = session.screenshots.filter { !$0.isDuplicate }.count
        let duration = max(1, session.duration)
        let screenshotsPerMinute = Double(uniqueCount) / (duration / 60.0)

        // Ideal: 5-20 screenshots per minute
        if screenshotsPerMinute >= 5 && screenshotsPerMinute <= 20 {
            return 100.0
        } else if screenshotsPerMinute > 20 {
            return max(70, 100 - (screenshotsPerMinute - 20) * 2)
        } else {
            return max(20, screenshotsPerMinute / 5.0 * 100.0)
        }
    }

    /// Score based on how much OCR text was extracted.
    private func computeOCRDensity(session: RecordingSession) -> Double {
        let screenshotsWithOCR = session.screenshots.filter { $0.ocrText != nil && !($0.ocrText?.isEmpty ?? true) }
        let ratio = Double(screenshotsWithOCR.count) / max(1, Double(session.screenshots.count))

        let avgTextLength = screenshotsWithOCR.isEmpty ? 0 :
            screenshotsWithOCR.reduce(0) { $0 + ($1.ocrText?.count ?? 0) } / screenshotsWithOCR.count

        let ratioScore = ratio * 60.0
        let lengthScore = min(40.0, Double(avgTextLength) / 100.0 * 40.0)
        return ratioScore + lengthScore
    }

    /// Score based on variety of event types captured.
    private func computeEventDiversity(session: RecordingSession) -> Double {
        let eventTypes = Set(session.rawEvents.map { $0.eventType })
        let totalTypes = EventType.allCases.count
        let typeScore = Double(eventTypes.count) / Double(totalTypes) * 50.0

        let apps = Set(session.rawEvents.compactMap { $0.applicationName })
        let appScore = min(50.0, Double(apps.count) * 12.5)

        return typeScore + appScore
    }

    /// Score based on how well-structured the steps are.
    private func computeStepCompleteness(session: RecordingSession, skill: GeneratedSkill) -> Double {
        let steps = session.groupedSteps
        guard !steps.isEmpty else { return 20.0 }

        // Steps with screenshots
        let stepsWithScreenshots = steps.filter { !$0.screenshots.isEmpty }.count
        let screenshotScore = Double(stepsWithScreenshots) / Double(steps.count) * 40.0

        // Steps with meaningful titles
        let stepsWithTitles = steps.filter { !$0.title.isEmpty && $0.title != "Unknown" }.count
        let titleScore = Double(stepsWithTitles) / Double(steps.count) * 30.0

        // Markdown content length
        let contentLength = skill.markdownContent.count
        let contentScore = min(30.0, Double(contentLength) / 100.0)

        return screenshotScore + titleScore + contentScore
    }

    /// Score based on AI-generated content quality indicators.
    private func computeAIConfidence(skill: GeneratedSkill) -> Double {
        let content = skill.markdownContent
        var score = 50.0

        // Has YAML frontmatter
        if content.hasPrefix("---") { score += 10 }
        // Has multiple sections
        let sectionCount = content.components(separatedBy: "## ").count - 1
        score += min(20.0, Double(sectionCount) * 4.0)
        // Has step-by-step instructions
        if content.contains("### Step") || content.contains("### 1") { score += 10 }
        // Has best practices
        if content.lowercased().contains("best practice") || content.lowercased().contains("tips") { score += 5 }
        // Has common issues / troubleshooting
        if content.lowercased().contains("common issue") || content.lowercased().contains("troubleshoot") { score += 5 }

        return min(100, score)
    }
}
