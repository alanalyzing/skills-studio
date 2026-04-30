import Foundation

/// Enhanced event grouping with App-Aware segmentation.
/// Automatically segments steps by which application was in focus,
/// creating natural chapter breaks (e.g., "Chrome -> Terminal -> VS Code").
class EventGroupingService {

    /// Build app segments from events — contiguous blocks of activity in the same app.
    func buildAppSegments(events: [CapturedEvent], screenshots: [ScreenshotData]) -> [AppSegment] {
        guard !events.isEmpty else { return [] }

        var segments: [AppSegment] = []
        var currentApp = events.first?.applicationName ?? "Unknown"
        var segmentStart = events.first?.timestamp ?? Date()
        var segmentEvents = 0
        var segmentScreenshots = 0

        for event in events {
            let app = event.applicationName ?? "Unknown"

            if app != currentApp {
                // Close current segment
                let relevantSS = screenshots.filter {
                    $0.timestamp >= segmentStart && $0.timestamp <= event.timestamp &&
                    ($0.applicationName ?? "Unknown") == currentApp
                }
                segments.append(AppSegment(
                    applicationName: currentApp,
                    startTime: segmentStart,
                    endTime: event.timestamp,
                    eventCount: segmentEvents,
                    screenshotCount: relevantSS.count
                ))

                // Start new segment
                currentApp = app
                segmentStart = event.timestamp
                segmentEvents = 1
                segmentScreenshots = 0
            } else {
                segmentEvents += 1
            }
        }

        // Close last segment
        let lastTime = events.last?.timestamp ?? Date()
        let lastSS = screenshots.filter {
            $0.timestamp >= segmentStart &&
            ($0.applicationName ?? "Unknown") == currentApp
        }
        segments.append(AppSegment(
            applicationName: currentApp,
            startTime: segmentStart,
            endTime: lastTime,
            eventCount: segmentEvents,
            screenshotCount: lastSS.count
        ))

        return segments
    }

    /// Group events into workflow steps with app-aware segmentation.
    func groupEvents(events: [CapturedEvent], screenshots: [ScreenshotData]) -> [WorkflowStep] {
        guard !events.isEmpty else { return [] }

        let segments = buildAppSegments(events: events, screenshots: screenshots)
        var steps: [WorkflowStep] = []
        var stepNumber = 1

        for segment in segments {
            let segmentEvents = events.filter {
                $0.timestamp >= segment.startTime && $0.timestamp <= segment.endTime &&
                ($0.applicationName ?? "Unknown") == segment.applicationName
            }

            guard !segmentEvents.isEmpty else { continue }

            // Sub-group within the same app by time gaps (>10s)
            var subGroups: [[CapturedEvent]] = []
            var currentGroup: [CapturedEvent] = [segmentEvents[0]]

            for i in 1..<segmentEvents.count {
                let gap = segmentEvents[i].timestamp.timeIntervalSince(segmentEvents[i-1].timestamp)
                if gap > 10 {
                    subGroups.append(currentGroup)
                    currentGroup = [segmentEvents[i]]
                } else {
                    currentGroup.append(segmentEvents[i])
                }
            }
            subGroups.append(currentGroup)

            for group in subGroups {
                let step = createStep(
                    number: stepNumber,
                    events: group,
                    screenshots: screenshots,
                    appName: segment.applicationName,
                    segment: segment
                )
                steps.append(step)
                stepNumber += 1
            }
        }

        return steps
    }

    private func createStep(number: Int, events: [CapturedEvent], screenshots: [ScreenshotData], appName: String?, segment: AppSegment) -> WorkflowStep {
        let startTime = events.first?.timestamp ?? Date()
        let endTime = events.last?.timestamp ?? Date()

        let relevantScreenshots = screenshots.filter { ss in
            ss.timestamp >= startTime && ss.timestamp <= endTime.addingTimeInterval(2)
        }

        let title = generateStepTitle(events: events, appName: appName)
        let description = generateStepDescription(events: events)

        return WorkflowStep(
            stepNumber: number,
            title: title,
            description: description,
            events: events,
            screenshots: relevantScreenshots,
            startTime: startTime,
            endTime: endTime,
            applicationName: appName,
            appSegment: segment
        )
    }

    private func generateStepTitle(events: [CapturedEvent], appName: String?) -> String {
        let app = appName ?? "Unknown App"
        let clickCount = events.filter { $0.eventType == .click }.count
        let keyCount = events.filter { $0.eventType == .keyPress }.count

        if events.first?.eventType == .appSwitch {
            return "Switch to \(app)"
        } else if keyCount > clickCount {
            return "Text input in \(app)"
        } else {
            return "Interaction in \(app)"
        }
    }

    private func generateStepDescription(events: [CapturedEvent]) -> String {
        let clicks = events.filter { $0.eventType == .click }.count
        let keys = events.filter { $0.eventType == .keyPress }.count
        let scrolls = events.filter { $0.eventType == .scroll }.count

        var parts: [String] = []
        if clicks > 0 { parts.append("\(clicks) click\(clicks == 1 ? "" : "s")") }
        if keys > 0 { parts.append("\(keys) keystroke\(keys == 1 ? "" : "s")") }
        if scrolls > 0 { parts.append("\(scrolls) scroll\(scrolls == 1 ? "" : "s")") }

        return parts.joined(separator: ", ")
    }
}
