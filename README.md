# Skills Studio

A native macOS app that records your screen workflows and uses AI to automatically generate structured **Manus Skill files** (SKILL.md). Think of it as a screen recorder that produces documentation instead of video.

![macOS](https://img.shields.io/badge/macOS-14.0%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Features

- **Screen Recording** — Captures screenshots at configurable intervals with OCR text extraction
- **Event Monitoring** — Tracks clicks, keystrokes, app switches, and scroll events
- **Smart Deduplication** — Removes near-identical screenshots using perceptual hashing
- **AI-Powered Analysis** — 3-stage anti-hallucination pipeline:
  1. **Observe** — AI describes exactly what it sees in each screenshot (no guessing)
  2. **Interpret** — AI connects observations into a coherent user story with evidence citations
  3. **Generate** — AI writes the SKILL.md grounded in verified observations
- **Multiple AI Providers** — Gemini 2.5 Flash or Manus AI Agent
- **Quality Scoring** — Rates generated skills on coverage, OCR density, event diversity, and AI confidence
- **Walkthrough Replay** — Step-by-step playback with screenshot-to-step mapping and observation display
- **Skills Library** — Browse, search, filter, tag, and manage all generated skills
- **Export Options** — Markdown, skill directory, .skillpack bundle, or clipboard
- **Liquid Glass UI** — Premium translucent design with frosted glass panels, glow effects, and animated mesh backgrounds

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15.0+
- Screen Recording permission
- Accessibility permission (for event monitoring)

## Getting Started

1. Clone the repository:
   ```bash
   git clone https://github.com/YOUR_USERNAME/skills-studio.git
   cd skills-studio
   ```

2. Open in Xcode:
   ```bash
   open SkillsStudio.xcodeproj
   ```

3. Build and run (⌘R)

4. Grant permissions when prompted:
   - **Screen Recording** — Required for screenshot capture
   - **Accessibility** — Required for event monitoring

5. Configure your AI provider in Settings:
   - Enter your **Gemini API key** (from [ai.google.dev](https://ai.google.dev))
   - Or enter your **Manus API key** (from [open.manus.im](https://open.manus.im))

## Usage

1. **Record** — Enter a skill title, optionally describe it, then click "Start Recording"
2. **Perform** — Do your workflow on your Mac; the app captures everything
3. **Stop** — Click "Stop Recording" when done
4. **Generate** — The AI analyzes your screenshots and events through the 3-stage pipeline
5. **Review** — View the generated SKILL.md, quality score, and walkthrough replay
6. **Export** — Save to your skills library, export as markdown, or copy to clipboard

## Architecture

```
SkillsStudio/
├── Models/           — Data models (RecordingSession, GeneratedSkill, etc.)
├── Services/         — Business logic (AI, capture, export, OCR, dedup)
├── ViewModels/       — MVVM view models
├── Views/            — SwiftUI views with Liquid Glass design system
└── Utilities/        — Markdown rendering helpers
```

## Security

- **No API keys are stored in source code** — Keys are entered by the user in Settings
- API keys are stored locally on the user's machine via `@Published` properties
- For production use, consider migrating to macOS Keychain storage

## License

MIT License — see [LICENSE](LICENSE) for details.
