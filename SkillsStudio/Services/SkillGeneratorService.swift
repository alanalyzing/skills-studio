import Foundation

class SkillGeneratorService {
    private let geminiService = GeminiService()
    private let manusService = ManusAPIService()

    /// New pipeline: Observe → Interpret → Generate
    /// Each stage is separate to prevent hallucination.
    func generateSkill(from session: RecordingSession, userTitle: String, userDescription: String, provider: AIProvider, apiKey: String, onProgress: @escaping (Int, String) -> Void) async throws -> GeneratedSkill {
        // Stage 0: Preparing data
        onProgress(0, "Collecting screenshots, events, and OCR data...")

        let events = session.rawEvents
        let screenshots = session.screenshots
        let steps = session.groupedSteps

        // Stage 1: Deduplicating
        onProgress(1, "Filtering \(screenshots.count) screenshots (removing duplicates)...")
        try await Task.sleep(nanoseconds: 300_000_000)

        let uniqueScreenshots = screenshots.filter { !$0.isDuplicate }

        // Stage 2: OBSERVE — AI describes what it literally sees in each screenshot
        let providerName = provider == .gemini ? "Gemini" : "Manus"
        onProgress(2, "\(providerName) is observing \(uniqueScreenshots.count) screenshots (describe only what is visible)...")

        let observations: [ScreenshotObservation]

        switch provider {
        case .gemini:
            observations = try await geminiService.observeScreenshots(
                screenshots: uniqueScreenshots,
                steps: steps,
                apiKey: apiKey,
                onProgress: { detail in
                    Task { @MainActor in
                        onProgress(2, "Observe: \(detail)")
                    }
                }
            )
        case .manus:
            observations = try await manusService.observeScreenshots(
                screenshots: uniqueScreenshots,
                steps: steps,
                apiKey: apiKey,
                onStatus: { status in
                    Task { @MainActor in
                        onProgress(2, "Observe: \(status)")
                    }
                }
            )
        }

        // Store observations on the session for later reference
        session.screenshotObservations = observations

        // Stage 3: Building context (summarize what we have)
        onProgress(3, "Organizing \(observations.count) observations with \(events.count) events and \(steps.count) steps...")
        try await Task.sleep(nanoseconds: 200_000_000)

        // Stage 4: INTERPRET — Connect observations into a coherent user story
        onProgress(4, "\(providerName) is interpreting the workflow from \(observations.count) observations...")

        let journeyStory: String

        switch provider {
        case .gemini:
            journeyStory = try await geminiService.interpretWorkflow(
                observations: observations,
                events: events,
                steps: steps,
                userTitle: userTitle,
                userDescription: userDescription,
                apiKey: apiKey
            )
        case .manus:
            journeyStory = try await manusService.interpretWorkflow(
                observations: observations,
                events: events,
                steps: steps,
                userTitle: userTitle,
                userDescription: userDescription,
                apiKey: apiKey,
                onStatus: { status in
                    Task { @MainActor in
                        onProgress(4, "Interpret: \(status)")
                    }
                }
            )
        }

        session.journeyStory = journeyStory

        // Stage 5: GENERATE — Write the SKILL.md grounded in observations + interpretation
        onProgress(5, "\(providerName) is generating the grounded SKILL.md document...")

        let markdown: String

        switch provider {
        case .gemini:
            markdown = try await geminiService.generateSkillMarkdown(
                observations: observations,
                interpretation: journeyStory,
                events: events,
                steps: steps,
                userTitle: userTitle,
                userDescription: userDescription,
                apiKey: apiKey
            )
        case .manus:
            markdown = try await manusService.generateSkillMarkdown(
                observations: observations,
                interpretation: journeyStory,
                events: events,
                steps: steps,
                userTitle: userTitle,
                userDescription: userDescription,
                apiKey: apiKey,
                onStatus: { status in
                    Task { @MainActor in
                        onProgress(5, "Generate: \(status)")
                    }
                }
            )
        }

        // Stage 6 & 7 are handled by the caller (quality score + finalize)
        onProgress(5, "Parsing output, extracting metadata...")

        let category = inferCategory(from: markdown, title: userTitle, description: userDescription)

        let skill = GeneratedSkill(
            name: userTitle,
            description: userDescription.isEmpty ? extractDescription(from: markdown) : userDescription,
            markdownContent: markdown,
            category: category,
            tags: inferTags(from: markdown, steps: steps),
            sessionId: session.id
        )

        return skill
    }

    func generateTemplateSkill(from session: RecordingSession, userTitle: String, userDescription: String) -> GeneratedSkill {
        var markdown = """
        ---
        name: \(userTitle.lowercased().replacingOccurrences(of: " ", with: "-"))
        description: \(userDescription.isEmpty ? "A workflow skill captured by Skills Studio" : userDescription)
        ---

        # \(userTitle)

        ## Overview
        \(userDescription.isEmpty ? "This skill was captured using Manus Skills Studio." : userDescription)

        ## When to Use
        - When you need to perform this workflow
        - When automating this repetitive task

        ## Workflow Steps

        """

        for step in session.groupedSteps {
            markdown += """
            ### Step \(step.stepNumber): \(step.title)
            **Application:** \(step.applicationName ?? "Unknown")
            **Actions:** \(step.description)
            **Time:** \(step.formattedTimeRange)


            """
        }

        markdown += """

        ## Key Details
        - Total events captured: \(session.rawEvents.count)
        - Screenshots taken: \(session.screenshots.count)
        - Duration: \(session.formattedDuration)

        ## Best Practices
        - Follow the steps in order
        - Ensure all required applications are open before starting
        - Verify each step completes before moving to the next

        ## Common Issues
        - Application may need to be in the foreground
        - Network connectivity required for web-based steps
        """

        return GeneratedSkill(
            name: userTitle,
            description: userDescription.isEmpty ? "A workflow skill captured by Skills Studio" : userDescription,
            markdownContent: markdown,
            category: .other,
            tags: ["template", "captured"],
            sessionId: session.id
        )
    }

    private func inferCategory(from markdown: String, title: String, description: String) -> SkillCategory {
        let text = (title + " " + description + " " + markdown).lowercased()

        let categoryKeywords: [(SkillCategory, [String])] = [
            (.development, ["code", "programming", "xcode", "terminal", "git", "deploy", "build", "debug", "swift", "python", "javascript", "api", "npm", "docker"]),
            (.design, ["figma", "sketch", "design", "photoshop", "illustrator", "canva", "ui", "ux", "mockup", "wireframe"]),
            (.dataAnalysis, ["excel", "spreadsheet", "data", "chart", "analytics", "sql", "database", "tableau", "csv", "pivot"]),
            (.writing, ["document", "write", "blog", "article", "notion", "docs", "content", "draft", "edit"]),
            (.communication, ["email", "slack", "teams", "zoom", "meeting", "message", "calendar", "gmail"]),
            (.devops, ["aws", "azure", "gcp", "kubernetes", "ci/cd", "pipeline", "server", "infrastructure", "monitoring"]),
            (.research, ["research", "search", "google", "browse", "investigate", "analyze", "compare", "review"]),
            (.productivity, ["organize", "automate", "workflow", "task", "project", "manage", "schedule", "plan"]),
            (.testing, ["test", "qa", "quality", "bug", "verify", "validate", "selenium", "cypress"]),
            (.sales, ["sales", "crm", "lead", "prospect", "outreach", "pipeline", "deal", "customer", "trustpilot", "review"])
        ]

        var bestCategory = SkillCategory.other
        var bestScore = 0

        for (category, keywords) in categoryKeywords {
            let score = keywords.filter { text.contains($0) }.count
            if score > bestScore {
                bestScore = score
                bestCategory = category
            }
        }

        return bestCategory
    }

    private func inferTags(from markdown: String, steps: [WorkflowStep]) -> [String] {
        var tags: [String] = []

        let apps = Set(steps.compactMap { $0.applicationName })
        tags.append(contentsOf: apps.map { $0.lowercased() })

        if markdown.lowercased().contains("browser") || apps.contains(where: { ["Safari", "Chrome", "Firefox", "Arc"].contains($0) }) {
            tags.append("browser")
        }
        if steps.count > 5 {
            tags.append("multi-step")
        }

        return Array(Set(tags)).sorted()
    }

    private func extractDescription(from markdown: String) -> String {
        if let overviewRange = markdown.range(of: "## Overview"),
           let nextSection = markdown.range(of: "## ", range: markdown.index(overviewRange.upperBound, offsetBy: 1)..<markdown.endIndex) {
            let overview = String(markdown[overviewRange.upperBound..<nextSection.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            return String(overview.prefix(200))
        }
        return "A workflow skill captured by Skills Studio"
    }
}
