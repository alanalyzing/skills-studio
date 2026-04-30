import Foundation
import SwiftUI

@MainActor
class SkillsViewModel: ObservableObject {
    @Published var skills: [GeneratedSkill] = []
    @Published var selectedSkill: GeneratedSkill?
    @Published var searchText: String = ""
    @Published var selectedCategory: SkillCategory?
    @Published var selectedTag: String?
    @Published var showFavoritesOnly: Bool = false

    private let storageKey = "skills_library"

    init() {
        loadSkills()
    }

    var allTags: [String] {
        Array(Set(skills.flatMap { $0.tags })).sorted()
    }

    var filteredSkills: [GeneratedSkill] {
        var result = skills

        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }

        if let category = selectedCategory {
            result = result.filter { $0.category == category }
        }

        if let tag = selectedTag {
            result = result.filter { $0.tags.contains(tag) }
        }

        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter {
                $0.name.lowercased().contains(query) ||
                $0.description.lowercased().contains(query) ||
                $0.tags.contains(where: { $0.lowercased().contains(query) }) ||
                $0.remarks.contains(where: { $0.text.lowercased().contains(query) })
            }
        }

        return result
    }

    var groupedSkills: [(SkillCategory, [GeneratedSkill])] {
        let grouped = Dictionary(grouping: filteredSkills) { $0.category }
        return SkillCategory.allCases.compactMap { category in
            if let skills = grouped[category], !skills.isEmpty {
                return (category, skills)
            }
            return nil
        }
    }

    func addSkill(_ skill: GeneratedSkill) {
        skills.insert(skill, at: 0)
        saveSkills()
    }

    func removeSkill(_ skill: GeneratedSkill) {
        skills.removeAll { $0.id == skill.id }
        if selectedSkill?.id == skill.id {
            selectedSkill = nil
        }
        saveSkills()
    }

    func toggleFavorite(_ skill: GeneratedSkill) {
        if let index = skills.firstIndex(where: { $0.id == skill.id }) {
            skills[index].isFavorite.toggle()
            skills[index].updatedAt = Date()
            if selectedSkill?.id == skill.id {
                selectedSkill = skills[index]
            }
            saveSkills()
        }
    }

    func updateCategory(_ skill: GeneratedSkill, category: SkillCategory) {
        if let index = skills.firstIndex(where: { $0.id == skill.id }) {
            skills[index].category = category
            skills[index].updatedAt = Date()
            if selectedSkill?.id == skill.id {
                selectedSkill = skills[index]
            }
            saveSkills()
        }
    }

    func addTag(_ skill: GeneratedSkill, tag: String) {
        if let index = skills.firstIndex(where: { $0.id == skill.id }) {
            let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !trimmed.isEmpty, !skills[index].tags.contains(trimmed) else { return }
            skills[index].tags.append(trimmed)
            skills[index].updatedAt = Date()
            if selectedSkill?.id == skill.id {
                selectedSkill = skills[index]
            }
            saveSkills()
        }
    }

    func removeTag(_ skill: GeneratedSkill, tag: String) {
        if let index = skills.firstIndex(where: { $0.id == skill.id }) {
            skills[index].tags.removeAll { $0 == tag }
            skills[index].updatedAt = Date()
            if selectedSkill?.id == skill.id {
                selectedSkill = skills[index]
            }
            saveSkills()
        }
    }

    func addRemark(_ skill: GeneratedSkill, text: String, attachedToStep: Int? = nil) {
        if let index = skills.firstIndex(where: { $0.id == skill.id }) {
            let remark = SkillRemark(text: text, attachedToStep: attachedToStep)
            skills[index].remarks.append(remark)
            skills[index].updatedAt = Date()
            if selectedSkill?.id == skill.id {
                selectedSkill = skills[index]
            }
            saveSkills()
        }
    }

    func removeRemark(_ skill: GeneratedSkill, remarkId: UUID) {
        if let index = skills.firstIndex(where: { $0.id == skill.id }) {
            skills[index].remarks.removeAll { $0.id == remarkId }
            skills[index].updatedAt = Date()
            if selectedSkill?.id == skill.id {
                selectedSkill = skills[index]
            }
            saveSkills()
        }
    }

    private func saveSkills() {
        if let data = try? JSONEncoder().encode(skills) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadSkills() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let loaded = try? JSONDecoder().decode([GeneratedSkill].self, from: data) {
            skills = loaded
        }
    }
}
