import Foundation
import AppKit

class ManusAPIService {
    private let baseURL = "https://api.manus.ai/v2"

    // MARK: - Stage 1: OBSERVE — Describe what is literally visible in each screenshot

    func observeScreenshots(screenshots: [ScreenshotData], steps: [WorkflowStep], apiKey: String, onStatus: @escaping (String) -> Void) async throws -> [ScreenshotObservation] {
        // Build OCR context for reference
        var ocrContext = ""
        for (i, ss) in screenshots.enumerated() {
            if let ocrText = ss.ocrText, !ocrText.isEmpty {
                ocrContext += "\nScreenshot \(i + 1) OCR text (machine-extracted, may have errors): \(String(ocrText.prefix(400)))\n"
            }
            if let appName = ss.applicationName {
                ocrContext += "Screenshot \(i + 1) was captured while '\(appName)' was the frontmost application.\n"
            }
        }

        let prompt = """
        You are a precise screenshot analyst. You will be shown \(screenshots.count) screenshot(s) from a recorded user workflow.

        YOUR TASK: For each screenshot, describe ONLY what you can literally see. Do NOT guess, infer, or interpret the user's intent.

        RULES:
        - Describe the application window(s) visible
        - List the key UI elements you can see (buttons, menus, text fields, dialogs, tabs)
        - Transcribe any important text visible on screen
        - Note the cursor position or focus area if visible
        - If text is partially visible or blurry, write "[partially visible]" rather than guessing
        - If you cannot determine something, say "unclear" — do NOT fabricate
        - Compare with the previous screenshot: what changed?

        REFERENCE DATA (machine-extracted, may contain errors — use screenshots as ground truth):
        \(ocrContext)

        FORMAT your response as:

        === SCREENSHOT 1 ===
        APPLICATION: [what app is shown]
        VISIBLE_ELEMENTS: [comma-separated list of UI elements]
        SCREEN_TEXT: [key text content visible]
        CURSOR_CONTEXT: [what the cursor/focus is near, or "not visible"]
        CHANGE_FROM_PREVIOUS: [what changed since previous screenshot, or "first screenshot"]
        DESCRIPTION: [2-3 sentence factual description of what is on screen]

        === SCREENSHOT 2 ===
        ... (repeat for each screenshot)

        Remember: ONLY describe what you see. No interpretation.
        """

        onStatus("Sending \(screenshots.count) screenshots to Manus for observation...")
        let response = try await createTaskAndWaitForResult(prompt: prompt, screenshots: screenshots, apiKey: apiKey, onStatus: onStatus)

        // Parse observations
        return parseObservations(response: response, screenshots: screenshots)
    }

    // MARK: - Stage 2: INTERPRET — Connect observations into a user story

    func interpretWorkflow(observations: [ScreenshotObservation], events: [CapturedEvent], steps: [WorkflowStep], userTitle: String, userDescription: String, apiKey: String, onStatus: @escaping (String) -> Void) async throws -> String {
        // Build observation summary
        var observationText = ""
        for obs in observations {
            observationText += """
            --- Screenshot \(obs.screenshotIndex + 1) (at \(obs.formattedTimestamp)) ---
            Application: \(obs.applicationName)
            Visible elements: \(obs.visibleElements.joined(separator: ", "))
            Screen text: \(String(obs.screenText.prefix(300)))
            Cursor context: \(obs.cursorContext ?? "not visible")
            Change from previous: \(obs.changeFromPrevious ?? "first screenshot")
            Description: \(obs.rawDescription)

            """
        }

        let eventSummary = events.prefix(50).map { event in
            "[\(event.eventType.label)] \(event.description) (App: \(event.applicationName ?? "Unknown"))"
        }.joined(separator: "\n")

        let stepSummary = steps.map { step in
            "Step \(step.stepNumber): \(step.title) — \(step.description) (App: \(step.applicationName ?? "Unknown"), Time: \(step.formattedTimeRange))"
        }.joined(separator: "\n")

        let prompt = """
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
        Return ONLY the journey story text, nothing else.
        """

        onStatus("Manus is interpreting the workflow from observations...")
        return try await createTaskAndWaitForResult(prompt: prompt, screenshots: [], apiKey: apiKey, onStatus: onStatus)
    }

    // MARK: - Stage 3: GENERATE — Write the SKILL.md grounded in observations + interpretation

    func generateSkillMarkdown(observations: [ScreenshotObservation], interpretation: String, events: [CapturedEvent], steps: [WorkflowStep], userTitle: String, userDescription: String, apiKey: String, onStatus: @escaping (String) -> Void) async throws -> String {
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

        let prompt = """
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

        Return ONLY the SKILL.md content, nothing else.
        """

        onStatus("Manus is generating the grounded SKILL.md...")
        return try await createTaskAndWaitForResult(prompt: prompt, screenshots: [], apiKey: apiKey, onStatus: onStatus)
    }

    // MARK: - Legacy compatibility wrappers

    func generateJourneyStory(events: [CapturedEvent], screenshots: [ScreenshotData], steps: [WorkflowStep], userTitle: String, userDescription: String, onStatus: @escaping (String) -> Void) async throws -> String {
        // Legacy wrapper — kept for backward compatibility
        let prompt = """
        Describe the user's workflow based on the following data.
        Skill Title: \(userTitle)
        Steps: \(steps.map { "Step \($0.stepNumber): \($0.title) — \($0.description)" }.joined(separator: "\n"))
        Write a 3-5 sentence narrative.
        """
        return try await createTaskAndWaitForResult(prompt: prompt, screenshots: Array(screenshots.prefix(5)), apiKey: "", onStatus: onStatus)
    }

    func generateSkillMarkdown(events: [CapturedEvent], screenshots: [ScreenshotData], steps: [WorkflowStep], journeyStory: String, userTitle: String, userDescription: String, onStatus: @escaping (String) -> Void) async throws -> String {
        // Legacy wrapper
        let prompt = "Generate a SKILL.md for: \(userTitle)\nJourney: \(journeyStory)"
        return try await createTaskAndWaitForResult(prompt: prompt, screenshots: Array(screenshots.prefix(8)), apiKey: "", onStatus: onStatus)
    }

    // MARK: - Observation Parser

    private func parseObservations(response: String, screenshots: [ScreenshotData]) -> [ScreenshotObservation] {
        var observations: [ScreenshotObservation] = []

        let sections = response.components(separatedBy: "=== SCREENSHOT")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        for (i, section) in sections.enumerated() {
            guard i < screenshots.count else { break }
            let screenshot = screenshots[i]

            let appName = extractField(from: section, field: "APPLICATION") ?? screenshot.applicationName ?? "Unknown"
            let elements = extractField(from: section, field: "VISIBLE_ELEMENTS")?.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) } ?? []
            let screenText = extractField(from: section, field: "SCREEN_TEXT") ?? screenshot.ocrText ?? ""
            let cursorContext = extractField(from: section, field: "CURSOR_CONTEXT")
            let changeFromPrevious = extractField(from: section, field: "CHANGE_FROM_PREVIOUS")
            let description = extractField(from: section, field: "DESCRIPTION") ?? "No description available"

            let observation = ScreenshotObservation(
                screenshotIndex: i,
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

        // Fallback if parsing failed
        if observations.isEmpty {
            for (i, screenshot) in screenshots.enumerated() {
                let observation = ScreenshotObservation(
                    screenshotIndex: i,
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

    // MARK: - Core API Methods

    private func createTaskAndWaitForResult(prompt: String, screenshots: [ScreenshotData], apiKey: String, onStatus: @escaping (String) -> Void) async throws -> String {
        let key = apiKey.isEmpty ? "" : apiKey
        guard !key.isEmpty else {
            throw ManusAPIError.apiError("No Manus API key configured")
        }

        var content: [[String: Any]] = [
            [
                "type": "text",
                "text": prompt
            ]
        ]

        for (index, screenshot) in screenshots.prefix(6).enumerated() {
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
                    content.append([
                        "type": "file",
                        "file_data": "data:image/jpeg;base64,\(base64)",
                        "filename": "screenshot_\(index + 1).jpg",
                        "mime_type": "image/jpeg"
                    ])
                }
            }
        }

        onStatus("Creating Manus task with \(min(screenshots.count, 6)) screenshots...")

        let taskId = try await createTask(content: content, apiKey: key)
        onStatus("Task created (ID: \(String(taskId.prefix(8)))...). Waiting for analysis...")

        let maxPolls = 60
        for i in 1...maxPolls {
            try await Task.sleep(nanoseconds: 5_000_000_000)

            let status = try await getTaskStatus(taskId: taskId, apiKey: key)
            onStatus("Manus is working... (poll \(i), status: \(status))")

            if status == "completed" || status == "stopped" {
                onStatus("Analysis complete. Retrieving results...")
                break
            } else if status == "failed" {
                throw ManusAPIError.taskFailed("Task failed during execution")
            }

            if i == maxPolls {
                throw ManusAPIError.timeout("Task did not complete within 5 minutes")
            }
        }

        let result = try await getTaskResult(taskId: taskId, apiKey: key)
        onStatus("Results retrieved successfully.")
        return result
    }

    private func createTask(content: [[String: Any]], apiKey: String) async throws -> String {
        let url = URL(string: "\(baseURL)/task.create")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-manus-api-key")
        request.timeoutInterval = 60

        let body: [String: Any] = [
            "message": [
                "content": content
            ],
            "hide_in_task_list": true,
            "agent_profile": "manus-1.6-lite"
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ManusAPIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw ManusAPIError.apiError("Status \(httpResponse.statusCode): \(errorBody)")
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let ok = json["ok"] as? Bool, ok,
              let taskId = json["task_id"] as? String else {
            throw ManusAPIError.parseError("Failed to parse task.create response")
        }

        return taskId
    }

    private func getTaskStatus(taskId: String, apiKey: String) async throws -> String {
        let urlString = "\(baseURL)/task.detail?task_id=\(taskId)"
        guard let url = URL(string: urlString) else {
            throw ManusAPIError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "x-manus-api-key")
        request.timeoutInterval = 30

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ManusAPIError.invalidResponse
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let task = json["task"] as? [String: Any],
              let status = task["status"] as? String else {
            throw ManusAPIError.parseError("Failed to parse task.detail response")
        }

        return status
    }

    private func getTaskResult(taskId: String, apiKey: String) async throws -> String {
        let urlString = "\(baseURL)/task.listMessages?task_id=\(taskId)"
        guard let url = URL(string: urlString) else {
            throw ManusAPIError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "x-manus-api-key")
        request.timeoutInterval = 30

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ManusAPIError.invalidResponse
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let messages = json["messages"] as? [[String: Any]] else {
            throw ManusAPIError.parseError("Failed to parse task.listMessages response")
        }

        var resultText = ""
        for message in messages {
            if let assistantMsg = message["assistant_message"] as? [String: Any],
               let content = assistantMsg["content"] as? String {
                if content.count > resultText.count {
                    resultText = content
                }
            }
        }

        if resultText.isEmpty {
            throw ManusAPIError.noResult("No assistant response found in task messages")
        }

        return resultText
    }
}

// MARK: - Errors

enum ManusAPIError: Error, LocalizedError {
    case invalidResponse
    case apiError(String)
    case parseError(String)
    case taskFailed(String)
    case timeout(String)
    case noResult(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Invalid response from Manus API"
        case .apiError(let msg): return "Manus API error: \(msg)"
        case .parseError(let msg): return "Failed to parse Manus response: \(msg)"
        case .taskFailed(let msg): return "Manus task failed: \(msg)"
        case .timeout(let msg): return "Manus task timed out: \(msg)"
        case .noResult(let msg): return "No result from Manus: \(msg)"
        }
    }
}
