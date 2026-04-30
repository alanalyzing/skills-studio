import Foundation
import AppKit

class ExportService {
    func exportAsMarkdown(skill: GeneratedSkill) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.init(filenameExtension: "md")!]
        panel.nameFieldStringValue = "SKILL.md"
        panel.title = "Export Skill as Markdown"

        if panel.runModal() == .OK, let url = panel.url {
            do {
                try skill.markdownContent.write(to: url, atomically: true, encoding: .utf8)
            } catch {
                print("Export error: \(error)")
            }
        }
    }

    func exportAsSkillDirectory(skill: GeneratedSkill, screenshots: [NSImage] = []) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.title = "Choose Export Location"
        panel.prompt = "Export Skill Here"

        if panel.runModal() == .OK, let baseURL = panel.url {
            do {
                let skillDir = baseURL.appendingPathComponent(skill.skillDirectoryName)
                let fm = FileManager.default

                try fm.createDirectory(at: skillDir, withIntermediateDirectories: true)
                try fm.createDirectory(at: skillDir.appendingPathComponent("scripts"), withIntermediateDirectories: true)
                try fm.createDirectory(at: skillDir.appendingPathComponent("references"), withIntermediateDirectories: true)
                try fm.createDirectory(at: skillDir.appendingPathComponent("templates"), withIntermediateDirectories: true)

                let skillMdURL = skillDir.appendingPathComponent("SKILL.md")
                try skill.markdownContent.write(to: skillMdURL, atomically: true, encoding: .utf8)

                // Save screenshots to templates/
                for (index, image) in screenshots.enumerated() {
                    if let tiffData = image.tiffRepresentation,
                       let bitmap = NSBitmapImageRep(data: tiffData),
                       let pngData = bitmap.representation(using: .png, properties: [:]) {
                        let filename = "screenshot_\(index + 1).png"
                        let screenshotURL = skillDir.appendingPathComponent("templates").appendingPathComponent(filename)
                        try pngData.write(to: screenshotURL)
                    }
                }

                // Create a README in references
                let readmeContent = """
                # \(skill.name)

                Category: \(skill.category.rawValue)
                Tags: \(skill.tags.joined(separator: ", "))
                Created: \(skill.formattedDate)

                ## Description
                \(skill.description)
                """
                try readmeContent.write(to: skillDir.appendingPathComponent("references").appendingPathComponent("README.md"), atomically: true, encoding: .utf8)

                NSWorkspace.shared.open(skillDir)
            } catch {
                print("Export directory error: \(error)")
            }
        }
    }

    func installToSkillsDirectory(skill: GeneratedSkill, screenshots: [NSImage] = []) -> Bool {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let skillsDir = homeDir.appendingPathComponent("skills")
        let skillDir = skillsDir.appendingPathComponent(skill.skillDirectoryName)
        let fm = FileManager.default

        do {
            try fm.createDirectory(at: skillDir, withIntermediateDirectories: true)
            try fm.createDirectory(at: skillDir.appendingPathComponent("scripts"), withIntermediateDirectories: true)
            try fm.createDirectory(at: skillDir.appendingPathComponent("references"), withIntermediateDirectories: true)
            try fm.createDirectory(at: skillDir.appendingPathComponent("templates"), withIntermediateDirectories: true)

            let skillMdURL = skillDir.appendingPathComponent("SKILL.md")
            try skill.markdownContent.write(to: skillMdURL, atomically: true, encoding: .utf8)

            for (index, image) in screenshots.enumerated() {
                if let tiffData = image.tiffRepresentation,
                   let bitmap = NSBitmapImageRep(data: tiffData),
                   let pngData = bitmap.representation(using: .png, properties: [:]) {
                    let filename = "screenshot_\(index + 1).png"
                    let screenshotURL = skillDir.appendingPathComponent("templates").appendingPathComponent(filename)
                    try pngData.write(to: screenshotURL)
                }
            }

            return true
        } catch {
            print("Install error: \(error)")
            return false
        }
    }

    func copyToClipboard(skill: GeneratedSkill) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(skill.markdownContent, forType: .string)
    }
}
