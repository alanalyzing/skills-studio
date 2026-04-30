import Foundation
import AppKit

class GeminiService {
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent"

    // MARK: - Stage 1: OBSERVE — Describe what is literally visible in each screenshot

    /// Sends screenshots in batches to AI and asks it to describe ONLY what it sees.
    /// Returns structured observations as a single text block (one observation per screenshot).
    func observeScreenshots(screenshots: [ScreenshotData], steps: [WorkflowStep], apiKey: String, onProgress: @escaping (String) -> Void) async throws -> [ScreenshotObservation] {
        var allObservations: [ScreenshotObservation] = []

        // Process in batches of 3 screenshots to stay within token limits
        let batchSize = 3
        let batches = stride(from: 0, to: screenshots.count, by: batchSize).map {
            Array(screenshots[$0..<min($0 + batchSize, screenshots.count)])
        }

        for (batchIndex, batch) in batches.enumerated() {
            let startIdx = batchIndex * batchSize
            onProgress("Observing screenshots \(startIdx + 1)-\(startIdx + batch.count) of \(screenshots.count)...")

            let prompt = buildObservationPrompt(batch: batch, startIndex: startIdx, totalCount: screenshots.count)
            let response = try await callGemini(prompt: prompt, screenshots: batch, apiKey: apiKey)

            // Parse the structured observations from the response
            let batchObservations = parseObservations(response: response, batch: batch, startIndex: startIdx)
            allObservations.append(contentsOf: batchObservations)
        }

        return allObservations
    }

    // MARK: - Stage 2: INTERPRET — Connect observations into a user story

    /// Takes the raw observations and connects them into a coherent journey story.
    /// Must cite specific screenshots/observations as evidence.
    func interpretWorkflow(observations: [ScreenshotObservation], events: [CapturedEvent], steps: [WorkflowStep], userTitle: String, userDescription: String, apiKey: String) async throws -> String {
        let prompt = buildInterpretationPrompt(
            observations: observations,
            events: events,
            steps: steps,
            userTitle: userTitle,
            userDescription: userDescription
        )

        // No screenshots needed for interpretation — it works from observation text
        return try await callGemini(prompt: prompt, screenshots: [], apiKey: apiKey)
    }

    // MARK: - Stage 3: GENERATE — Write the SKILL.md grounded in observations + interpretation

    func generateSkillMarkdown(observations: [ScreenshotObservation], interpretation: String, events: [CapturedEvent], steps: [WorkflowStep], userTitle: String, userDescription: String, apiKey: String) async throws -> String {
        let prompt = buildGenerationPrompt(
            observations: observations,
            interpretation: interpretation,
            events: events,
            steps: steps,
            userTitle: userTitle,
            userDescription: userDescription
        )

        // No screenshots needed — grounded in observations
        return try await callGemini(prompt: prompt, screenshots: [], apiKey: apiKey)
    }

    // MARK: - Legacy compatibility (journey story = interpret)

    func generateJourneyStory(events: [CapturedEvent], screenshots: [ScreenshotData], steps: [WorkflowStep], userTitle: String, userDescription: String) async throws -> String {
        // This is now a thin wrapper — the real pipeline uses observe → interpret
        // Kept for backward compatibility if called directly
        let prompt = """
        You are an expert workflow analyst. Describe what the user did based on the following workflow data.

        Skill Title: \(userTitle)
        \(!userDescription.isEmpty ? "Description: \(userDescription)" : "")

        WORKFLOW STEPS:
        \(steps.map { "Step \($0.stepNumber): \($0.title) — \($0.description) (App: \($0.applicationName ?? "Unknown"))" }.joined(separator: "\n"))

        Write a 3-5 sentence narrative describing the user's workflow. Be specific about applications and actions.
        """

        return try await callGemini(prompt: prompt, screenshots: Array(screenshots.prefix(5)), apiKey: "")
    }

    func generateSkillMarkdown(events: [CapturedEvent], screenshots: [ScreenshotData], steps: [WorkflowStep], journeyStory: String, userTitle: String, userDescription: String) async throws -> String {
        // Legacy compatibility wrapper
        let prompt = """
        Generate a SKILL.md for: \(userTitle)
        Journey: \(journeyStory)
        Steps: \(steps.map { "Step \($0.stepNumber): \($0.title) — \($0.description)" }.joined(separator: "\n"))
        """
        return try await callGemini(prompt: prompt, screenshots: Array(screenshots.prefix(8)), apiKey: "")
    }

    // MARK: - Prompt Builders

    private func buildObservationPrompt(batch: [ScreenshotData], startIndex: Int, totalCount: Int) -> String {
        var ocrContext = ""
        for (i, ss) in batch.enumerated() {
            let idx = startIndex + i + 1
            if let ocrText = ss.ocrText, !ocrText.isEmpty {
                ocrContext += "\nScreenshot \(idx) OCR text (machine-extracted, may have errors): \(String(ocrText.prefix(400)))\n"
            }
            if let appName = ss.applicationName {
                ocrContext += "Screenshot \(idx) was captured while '\(appName)' was the frontmost application.\n"
            }
        }

        return """
        You are a precise screenshot analyst. You will be shown \(batch.count) screenshot(s) (numbered \(startIndex + 1) to \(startIndex + batch.count) out of \(totalCount) total).

        YOUR TASK: For each screenshot, describe ONLY what you can literally see. Do NOT guess, infer, or interpret the user's intent.

        RULES:
        - Describe the application window(s) visible
        - List the key UI elements you can see (buttons, menus, text fields, dialogs, tabs)
        - Transcribe any important text visible on screen
        - Note the cursor position or focus area if visible
        - If text is partially visible or blurry, write "[partially visible]" rather than guessing
        - If you cannot determine something, say "unclear" — do NOT fabricate
        - Compare with the previous screenshot if multiple are shown: what changed?

        REFERENCE DATA (machine-extracted, may contain errors — use screenshots as ground truth):
        \(ocrContext)

        FORMAT your response as:

        === SCREENSHOT \(startIndex + 1) ===
        APPLICATION: [what app is shown]
        VISIBLE_ELEMENTS: [comma-separated list of UI elements]
        SCREEN_TEXT: [key text content visible]
        CURSOR_CONTEXT: [what the cursor/focus is near, or "not visible"]
        CHANGE_FROM_PREVIOUS: [what changed since previous screenshot, or "first screenshot"]
        DESCRIPTION: [2-3 sentence factual description of what is on screen]

        === SCREENSHOT \(startIndex + 2) ===
        ... (repeat for each screenshot)

        Remember: ONLY describe what you see. No interpretation.
        """
    }

    private func buildInterpretationPrompt(observations: [ScreenshotObservation], events: [CapturedEvent], steps: [WorkflowStep], userTitle: String, userDescription: String) -> String {
        // Build observation summary
        var observationText = ""
        for obs in observations {
            observationText += """
            --- Screenshot \(obs.screenshotIndex + 1) (at \(obs.formattedTimestamp)) ---
            Application: \(obs.applicationName)
            Visible elements: \(obs.visibleElements.joined(separator: ", "))
            Screen text: \(obs.screenText.prefix(300))
            Cursor context: \(obs.cursorContext ?? "not visible")
            Change from previous: \(obs.changeFromPrevious ?? "first screenshot")
            Description: \(obs.rawDescription)

            """
        }

        // Build event summary
        let eventSummary = events.prefix(50).map { event in
            "[\(event.eventType.label)] \(event.description) (App: \(event.applicationName ?? "Unknown"))"
        }.joined(separator: "\n")

        // Build step summary
        let stepSummary = steps.map { step in
            "Step \(step.stepNumber): \(step.title) — \(step.description) (App: \(step.applicationName ?? "Unknown"), Time: \(step.formattedTimeRange))"
        }.joined(separator: "\n")

        return """
        You are an expert workflow analyst. You have been given FACTUAL OBSERVATIONS from \(observations.count) screenshots, plus captured events and workflow steps.

        YOUR TASK: Connect these observations into a coherent user story. Explain what the user was doing and why.

        RULES:
        - Every claim MUST be supported by a specific observation. Cite screenshots like "[Screenshot 3]".
        - If something is ambiguous, say "likely" or "appears to" — do NOT state uncertain things as facts.
        - Focus on the user's goal and the sequence of actions.
        - Do NOT add details that aren't in the observations.

        USER CONTEXT:
        Skill Title: \(userTitle)
        \(!userDescription.isEmpty ? "User Description: \(userDescription)" : "")

        SCREENSHOT OBSERVATIONS:
        \(observationText)

        CAPTURED EVENTS:
        \(eventSummary)

        WORKFLOW STEPS:
        \(stepSummary)

        Write a detailed journey story (5-8 sentences) that:
        1. States what the user was trying to accomplish
        2. Describes the sequence of actions with evidence from observations
        3. Notes which applications were used and what was done in each
        4. Cites specific screenshots as evidence for key claims

        Format: A narrative paragraph with [Screenshot N] citations inline.
        """
    }

    private func buildGenerationPrompt(observations: [ScreenshotObservation], interpretation: String, events: [CapturedEvent], steps: [WorkflowStep], userTitle: String, userDescription: String) -> String {
        // Compact observation summary for the generation prompt
        var observationSummary = ""
        for obs in observations {
            observationSummary += "Screenshot \(obs.screenshotIndex + 1) (\(obs.applicationName)): \(obs.rawDescription)\n"
        }

        let stepDetails = steps.map { step in
            var detail = "Step \(step.stepNumber): \(step.title)\n"
            detail += "  Application: \(step.applicationName ?? "Unknown")\n"
            detail += "  Actions: \(step.description)\n"
            detail += "  Time: \(step.formattedTimeRange)\n"
            return detail
        }.joined(separator: "\n")

        return """
        You are an expert at creating Manus AI Skills. Generate a complete SKILL.md based on the following VERIFIED information.

        IMPORTANT: This skill document must be grounded in actual observations. Do NOT add steps, tools, or details that were not observed in the screenshots.

        USER CONTEXT:
        Skill Title: \(userTitle)
        \(!userDescription.isEmpty ? "Description: \(userDescription)" : "")

        VERIFIED OBSERVATIONS (what was actually seen on screen):
        \(observationSummary)

        INTERPRETED WORKFLOW (evidence-based story):
        \(interpretation)

        DETAILED STEPS:
        \(stepDetails)

        Generate a SKILL.md with this exact structure:

        ---
        name: \(userTitle.lowercased().replacingOccurrences(of: " ", with: "-"))
        description: [one-line description based on observations]
        ---

        # \(userTitle)

        ## Overview
        [2-3 sentence overview based on the interpreted workflow. Only include what was observed.]

        ## When to Use
        [Bullet points of trigger conditions — inferred from the observed workflow context]

        ## Workflow Steps

        ### Step 1: [Title from observations]
        [Detailed instructions grounded in what was seen on screen. Reference specific UI elements, text, and actions that were observed.]

        ### Step 2: [Title]
        [Continue for all observed steps...]

        ## Key Details
        [Important configuration, URLs, or settings that were ACTUALLY VISIBLE on screen. Do not fabricate URLs or settings.]

        ## Best Practices
        [Tips based on the observed workflow patterns]

        ## Common Issues
        [Potential problems inferred from the workflow complexity]

        RULES:
        - Every step must correspond to something observed in the screenshots
        - Do NOT invent URLs, file paths, or configuration values unless they were visible on screen
        - If a detail is unclear from observations, note it as "[verify: ...]" rather than guessing
        - Use the exact application names and UI element names from the observations
        """
    }

    // MARK: - Observation Parser

    private func parseObservations(response: String, batch: [ScreenshotData], startIndex: Int) -> [ScreenshotObservation] {
        var observations: [ScreenshotObservation] = []

        // Split response by screenshot sections
        let sections = response.components(separatedBy: "=== SCREENSHOT")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        for (i, section) in sections.enumerated() {
            let idx = startIndex + i
            guard idx < startIndex + batch.count else { break }

            let screenshot = batch[i]

            let appName = extractField(from: section, field: "APPLICATION") ?? screenshot.applicationName ?? "Unknown"
            let elements = extractField(from: section, field: "VISIBLE_ELEMENTS")?.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) } ?? []
            let screenText = extractField(from: section, field: "SCREEN_TEXT") ?? screenshot.ocrText ?? ""
            let cursorContext = extractField(from: section, field: "CURSOR_CONTEXT")
            let changeFromPrevious = extractField(from: section, field: "CHANGE_FROM_PREVIOUS")
            let description = extractField(from: section, field: "DESCRIPTION") ?? "No description available"

            let observation = ScreenshotObservation(
                screenshotIndex: idx,
                timestamp: screenshot.timestamp,
                applicationName: appName,
                visibleElements: elements,
                screenText: screenText,
                cursorContext: cursorContext == "not visible" ? nil : cursorContext,
                changeFromPrevious: changeFromPrevious == "first screenshot" ? nil : changeFromPrevious,
                rawDescription: description
            )
            observations.append(observation)
        }

        // If parsing failed, create basic observations from OCR/metadata
        if observations.isEmpty {
            for (i, screenshot) in batch.enumerated() {
                let idx = startIndex + i
                let observation = ScreenshotObservation(
                    screenshotIndex: idx,
                    timestamp: screenshot.timestamp,
                    applicationName: screenshot.applicationName ?? "Unknown",
                    visibleElements: [],
                    screenText: screenshot.ocrText ?? "",
                    cursorContext: nil,
                    changeFromPrevious: nil,
                    rawDescription: response.isEmpty ? "AI observation unavailable" : String(response.prefix(200))
                )
                observations.append(observation)
            }
        }

        return observations
    }

    private func extractField(from section: String, field: String) -> String? {
        let pattern = "\(field):"
        guard let range = section.range(of: pattern, options: .caseInsensitive) else { return nil }
        let afterField = section[range.upperBound...]
        // Take until the next field label or end of section
        let nextFieldPatterns = ["APPLICATION:", "VISIBLE_ELEMENTS:", "SCREEN_TEXT:", "CURSOR_CONTEXT:", "CHANGE_FROM_PREVIOUS:", "DESCRIPTION:", "==="]
        var endIndex = afterField.endIndex
        for nextPattern in nextFieldPatterns {
            if nextPattern != pattern, let nextRange = afterField.range(of: nextPattern, options: .caseInsensitive) {
                if nextRange.lowerBound < endIndex {
                    endIndex = nextRange.lowerBound
                }
            }
        }
        let value = String(afterField[afterField.startIndex..<endIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    // MARK: - Gemini API Call

    func callGemini(prompt: String, screenshots: [ScreenshotData], apiKey: String) async throws -> String {
        // Use provided apiKey, or fall back to empty (legacy callers should provide key via settings)
        let key = apiKey.isEmpty ? "" : apiKey
        guard !key.isEmpty else {
            throw GeminiError.apiError("No Gemini API key configured")
        }

        let url = URL(string: "\(baseURL)?key=\(key)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 120

        var parts: [[String: Any]] = [
            ["text": prompt]
        ]

        for screenshot in screenshots.prefix(4) {
            if let tiffData = screenshot.image.tiffRepresentation,
               let bitmap = NSBitmapImageRep(data: tiffData) {
                let maxDim: CGFloat = 1024
                let scale = min(maxDim / bitmap.size.width, maxDim / bitmap.size.height, 1.0)
                let newSize = NSSize(width: bitmap.size.width * scale, height: bitmap.size.height * scale)
                let resized = NSImage(size: newSize)
                resized.lockFocus()
                screenshot.image.draw(in: NSRect(origin: .zero, size: newSize))
                resized.unlockFocus()

                if let resizedTiff = resized.tiffRepresentation,
                   let resizedBitmap = NSBitmapImageRep(data: resizedTiff),
                   let jpegData = resizedBitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.6]) {
                    let base64 = jpegData.base64EncodedString()
                    parts.append([
                        "inlineData": [
                            "mimeType": "image/jpeg",
                            "data": base64
                        ]
                    ])
                }
            }
        }

        let body: [String: Any] = [
            "contents": [
                ["parts": parts]
            ],
            "generationConfig": [
                "temperature": 0.3,  // Lower temperature for factual observation
                "maxOutputTokens": 8192
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeminiError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw GeminiError.apiError("Status \(httpResponse.statusCode): \(errorBody)")
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let first = candidates.first,
              let content = first["content"] as? [String: Any],
              let responseParts = content["parts"] as? [[String: Any]],
              let text = responseParts.first?["text"] as? String else {
            throw GeminiError.parseError
        }

        return text
    }
}

enum GeminiError: Error, LocalizedError {
    case invalidResponse
    case apiError(String)
    case parseError

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Invalid response from Gemini API"
        case .apiError(let msg): return "Gemini API error: \(msg)"
        case .parseError: return "Failed to parse Gemini response"
        }
    }
}
