import Foundation
import AppKit

/// Collaborative Skills: Export and import .skillpack bundles.
/// A .skillpack is a zip archive containing:
///   - manifest.json (metadata)
///   - SKILL.md (the skill content)
///   - screenshots/ (PNG files)
///   - references/README.md
class SkillPackService {

    /// Export a skill as a .skillpack bundle (zip archive).
    func exportSkillPack(skill: GeneratedSkill, screenshots: [NSImage] = []) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.init(filenameExtension: "skillpack")!]
        panel.nameFieldStringValue = "\(skill.skillDirectoryName).skillpack"
        panel.title = "Export Skill Pack"

        guard panel.runModal() == .OK, let saveURL = panel.url else { return }

        do {
            let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            let fm = FileManager.default
            try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
            let screenshotsDir = tempDir.appendingPathComponent("screenshots")
            try fm.createDirectory(at: screenshotsDir, withIntermediateDirectories: true)

            try skill.markdownContent.write(to: tempDir.appendingPathComponent("SKILL.md"), atomically: true, encoding: .utf8)

            for (index, image) in screenshots.enumerated() {
                if let tiffData = image.tiffRepresentation,
                   let bitmap = NSBitmapImageRep(data: tiffData),
                   let pngData = bitmap.representation(using: .png, properties: [:]) {
                    let filename = "screenshot_\(index + 1).png"
                    try pngData.write(to: screenshotsDir.appendingPathComponent(filename))
                }
            }

            let manifest = SkillPackManifest(skill: skill, screenshotCount: screenshots.count)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let manifestData = try encoder.encode(manifest)
            try manifestData.write(to: tempDir.appendingPathComponent("manifest.json"))

            let readme = """
            # \(skill.name)

            Category: \(skill.category.rawValue)
            Tags: \(skill.tags.joined(separator: ", "))
            Author: \(NSFullUserName())
            Created: \(skill.formattedDate)

            ## Description
            \(skill.description)
            """
            let refsDir = tempDir.appendingPathComponent("references")
            try fm.createDirectory(at: refsDir, withIntermediateDirectories: true)
            try readme.write(to: refsDir.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)

            let zipProcess = Process()
            zipProcess.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            zipProcess.arguments = ["-c", "-k", "--sequesterRsrc", "--keepParent", tempDir.path, saveURL.path]
            try zipProcess.run()
            zipProcess.waitUntilExit()

            try? fm.removeItem(at: tempDir)
            NSWorkspace.shared.activateFileViewerSelecting([saveURL])
        } catch {
            print("SkillPack export error: \(error)")
        }
    }

    /// Import a .skillpack bundle from a specific URL.
    func importSkillPack(from fileURL: URL) -> GeneratedSkill? {
        guard let result = importSkillPackInternal(from: fileURL) else { return nil }
        return result.0
    }

    /// Import a .skillpack bundle using an open panel.
    func importSkillPack() -> (GeneratedSkill, [NSImage])? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.init(filenameExtension: "skillpack")!]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.title = "Import Skill Pack"
        panel.prompt = "Import"

        guard panel.runModal() == .OK, let fileURL = panel.url else { return nil }
        return importSkillPackInternal(from: fileURL)
    }

    /// Internal import implementation.
    private func importSkillPackInternal(from fileURL: URL) -> (GeneratedSkill, [NSImage])? {
        do {
            let fm = FileManager.default
            let tempDir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)

            let unzipProcess = Process()
            unzipProcess.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            unzipProcess.arguments = ["-x", "-k", fileURL.path, tempDir.path]
            try unzipProcess.run()
            unzipProcess.waitUntilExit()

            let contents = try fm.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: nil)
            let contentDir = contents.first(where: { $0.hasDirectoryPath }) ?? tempDir

            let manifestURL = contentDir.appendingPathComponent("manifest.json")
            var name = "Imported Skill"
            var description = "Imported from .skillpack"
            var category = SkillCategory.other
            var tags: [String] = ["imported"]
            var qualityScore: Double? = nil

            if fm.fileExists(atPath: manifestURL.path) {
                let manifestData = try Data(contentsOf: manifestURL)
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                let manifest = try decoder.decode(SkillPackManifest.self, from: manifestData)
                name = manifest.name
                description = manifest.description
                category = SkillCategory(rawValue: manifest.category) ?? .other
                tags = manifest.tags + ["imported"]
                qualityScore = manifest.qualityScore
            }

            let skillMdURL = contentDir.appendingPathComponent("SKILL.md")
            guard fm.fileExists(atPath: skillMdURL.path) else {
                print("No SKILL.md found in skillpack")
                try? fm.removeItem(at: tempDir)
                return nil
            }
            let markdownContent = try String(contentsOf: skillMdURL, encoding: .utf8)

            var screenshots: [NSImage] = []
            let screenshotsDir = contentDir.appendingPathComponent("screenshots")
            if fm.fileExists(atPath: screenshotsDir.path) {
                let files = try fm.contentsOfDirectory(at: screenshotsDir, includingPropertiesForKeys: nil)
                    .filter { $0.pathExtension.lowercased() == "png" }
                    .sorted { $0.lastPathComponent < $1.lastPathComponent }
                for file in files {
                    if let image = NSImage(contentsOf: file) {
                        screenshots.append(image)
                    }
                }
            }

            var qScore: SkillQualityScore? = nil
            if let qs = qualityScore {
                qScore = SkillQualityScore(overall: qs, screenshotCoverage: qs, ocrDensity: qs, eventDiversity: qs, stepCompleteness: qs, aiConfidence: qs)
            }

            let skill = GeneratedSkill(
                name: name,
                description: description,
                markdownContent: markdownContent,
                category: category,
                tags: Array(Set(tags)),
                qualityScore: qScore
            )

            try? fm.removeItem(at: tempDir)
            return (skill, screenshots)
        } catch {
            print("SkillPack import error: \(error)")
            return nil
        }
    }
}
