import SwiftUI

struct SkillsListView: View {
    @EnvironmentObject var skillsVM: SkillsViewModel
    @State private var showImportPanel = false
    @State private var importMessage = ""
    @State private var showPlayback = false
    @State private var playbackSkill: GeneratedSkill?
    var onSelectSkill: ((GeneratedSkill) -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 16) {
                HStack {
                    HStack(spacing: 10) {
                        Image(systemName: "books.vertical.fill")
                            .font(.title2)
                            .foregroundStyle(GlassDesign.accentGradient)
                        Text("Skills Library")
                            .font(.system(size: 28, weight: .bold))
                    }
                    Spacer()

                    Button(action: { importSkillPack() }) {
                        Label("Import .skillpack", systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(GhostButtonStyle(accentColor: GlassDesign.glowCyan))

                    GlassPill(
                        text: "\(skillsVM.filteredSkills.count) skill\(skillsVM.filteredSkills.count == 1 ? "" : "s")",
                        color: GlassDesign.glowPurple
                    )
                }

                if !importMessage.isEmpty {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text(importMessage)
                            .font(.caption)
                        Spacer()
                        Button(action: { importMessage = "" }) {
                            Image(systemName: "xmark")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(10)
                    .glassCard(accent: .green)
                }

                // Search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search skills, tags, remarks...", text: $skillsVM.searchText)
                        .textFieldStyle(.plain)
                        .font(.body)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: GlassDesign.smallCornerRadius)
                        .fill(Color.white.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: GlassDesign.smallCornerRadius)
                        .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                )

                // Filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        GlassFilterChip(label: "All", isSelected: skillsVM.selectedCategory == nil && !skillsVM.showFavoritesOnly) {
                            skillsVM.selectedCategory = nil
                            skillsVM.showFavoritesOnly = false
                            skillsVM.selectedTag = nil
                        }

                        GlassFilterChip(label: "Favorites", icon: "star.fill", isSelected: skillsVM.showFavoritesOnly, accentColor: .yellow) {
                            skillsVM.showFavoritesOnly.toggle()
                        }

                        Rectangle()
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 1, height: 20)

                        ForEach(SkillCategory.allCases, id: \.self) { category in
                            let count = skillsVM.skills.filter { $0.category == category }.count
                            if count > 0 {
                                GlassFilterChip(
                                    label: "\(category.rawValue) (\(count))",
                                    icon: category.icon,
                                    isSelected: skillsVM.selectedCategory == category,
                                    accentColor: category.color
                                ) {
                                    skillsVM.selectedCategory = skillsVM.selectedCategory == category ? nil : category
                                }
                            }
                        }
                    }
                }

                // Tag filters
                if !skillsVM.allTags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            Image(systemName: "tag.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                            ForEach(skillsVM.allTags, id: \.self) { tag in
                                Button(action: {
                                    skillsVM.selectedTag = skillsVM.selectedTag == tag ? nil : tag
                                }) {
                                    Text(tag)
                                        .font(.system(size: 11, weight: .medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            Capsule()
                                                .fill(skillsVM.selectedTag == tag ? GlassDesign.glowPurple.opacity(0.2) : Color.white.opacity(0.04))
                                        )
                                        .overlay(
                                            Capsule()
                                                .stroke(skillsVM.selectedTag == tag ? GlassDesign.glowPurple.opacity(0.4) : Color.white.opacity(0.06), lineWidth: 0.5)
                                        )
                                        .foregroundStyle(skillsVM.selectedTag == tag ? GlassDesign.glowPurple : .secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(24)

            Rectangle()
                .fill(Color.white.opacity(0.04))
                .frame(height: 1)

            // Skills list
            if skillsVM.filteredSkills.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(GlassDesign.glowPurple.opacity(0.06))
                            .frame(width: 100, height: 100)
                            .blur(radius: 20)
                        Image(systemName: skillsVM.skills.isEmpty ? "books.vertical" : "magnifyingglass")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                    }
                    Text(skillsVM.skills.isEmpty ? "No skills yet" : "No matching skills")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    Text(skillsVM.skills.isEmpty ? "Record a workflow and generate a skill to get started" : "Try adjusting your search or filters")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        ForEach(skillsVM.groupedSkills, id: \.0) { category, skills in
                            Section {
                                ForEach(skills) { skill in
                                    GlassSkillRow(skill: skill, onPlayback: {
                                        playbackSkill = skill
                                        showPlayback = true
                                    })
                                    .onTapGesture {
                                        if let onSelectSkill = onSelectSkill {
                                            onSelectSkill(skill)
                                        } else {
                                            skillsVM.selectedSkill = skill
                                        }
                                    }
                                }
                            } header: {
                                HStack(spacing: 8) {
                                    Image(systemName: category.icon)
                                        .foregroundStyle(category.color)
                                    Text(category.rawValue)
                                        .font(.system(size: 14, weight: .bold))
                                    GlassPill(text: "\(skills.count)", color: category.color, size: .small)
                                }
                                .padding(.top, 8)
                            }
                        }
                    }
                    .padding(24)
                }
            }
        }
        .background(Color.clear)
        .sheet(item: $skillsVM.selectedSkill) { skill in
            GlassSkillDetailSheet(skill: skill)
                .environmentObject(skillsVM)
        }
        .sheet(isPresented: $showPlayback) {
            if let skill = playbackSkill {
                PlaybackView(skill: skill, session: nil)
            }
        }
    }

    private func importSkillPack() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.init(filenameExtension: "skillpack")].compactMap { $0 }
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.message = "Select a .skillpack file to import"

        if panel.runModal() == .OK, let url = panel.url {
            if let skill = SkillPackService().importSkillPack(from: url) {
                skillsVM.addSkill(skill)
                importMessage = "Successfully imported \"\(skill.name)\""
            } else {
                importMessage = "Failed to import skill pack"
            }
        }
    }
}

// MARK: - Glass Skill Row

struct GlassSkillRow: View {
    let skill: GeneratedSkill
    var onPlayback: (() -> Void)? = nil
    @EnvironmentObject var skillsVM: SkillsViewModel
    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(skill.category.color.opacity(0.12))
                    .frame(width: 40, height: 40)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(skill.category.color.opacity(0.2), lineWidth: 0.5)
                    )
                Image(systemName: skill.category.icon)
                    .font(.system(size: 16))
                    .foregroundStyle(skill.category.color)
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(skill.name)
                        .font(.system(size: 14, weight: .semibold))
                    if skill.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.yellow)
                    }
                    if let score = skill.qualityScore {
                        QualityBadgeCompact(score: score)
                    }
                }
                Text(skill.description)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                if !skill.tags.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(skill.tags.prefix(4), id: \.self) { tag in
                            GlassPill(text: tag, color: .secondary, size: .small)
                        }
                        if skill.tags.count > 4 {
                            GlassPill(text: "+\(skill.tags.count - 4)", color: .gray, size: .small)
                        }
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text(skill.formattedDate)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)

                HStack(spacing: 6) {
                    if let onPlayback = onPlayback {
                        Button(action: onPlayback) {
                            Image(systemName: "play.rectangle.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(GlassDesign.glowPurple)
                        }
                        .buttonStyle(.plain)
                        .help("Walkthrough")
                    }

                    Button(action: { SkillPackService().exportSkillPack(skill: skill) }) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Export")

                    Button(action: { skillsVM.toggleFavorite(skill) }) {
                        Image(systemName: skill.isFavorite ? "star.fill" : "star")
                            .font(.system(size: 12))
                            .foregroundStyle(skill.isFavorite ? .yellow : .secondary)
                    }
                    .buttonStyle(.plain)

                    Button(action: { skillsVM.removeSkill(skill) }) {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                            .foregroundStyle(.red.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .glassCard(selected: isHovered)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Glass Filter Chip

struct GlassFilterChip: View {
    let label: String
    var icon: String? = nil
    let isSelected: Bool
    var accentColor: Color = GlassDesign.glowPurple
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 10))
                }
                Text(label)
                    .font(.system(size: 11, weight: .medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(isSelected ? accentColor.opacity(0.18) : Color.white.opacity(0.04))
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? accentColor.opacity(0.4) : Color.white.opacity(0.06), lineWidth: 0.5)
            )
            .foregroundStyle(isSelected ? accentColor : .secondary)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Glass Skill Detail Sheet

struct GlassSkillDetailSheet: View {
    let skill: GeneratedSkill
    @EnvironmentObject var skillsVM: SkillsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var newTag: String = ""
    @State private var newRemark: String = ""
    @State private var selectedCategory: SkillCategory
    @State private var showPlayback = false

    init(skill: GeneratedSkill) {
        self.skill = skill
        _selectedCategory = State(initialValue: skill.category)
    }

    var body: some View {
        ZStack {
            MeshBackground()

            VStack(spacing: 0) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(skill.category.color.opacity(0.12))
                                    .frame(width: 36, height: 36)
                                Image(systemName: skill.category.icon)
                                    .foregroundStyle(skill.category.color)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 8) {
                                    Text(skill.name)
                                        .font(.system(size: 20, weight: .bold))
                                    if let score = skill.qualityScore {
                                        QualityBadgeCompact(score: score)
                                    }
                                }
                                Text(skill.description)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Spacer()

                    HStack(spacing: 8) {
                        Button(action: { showPlayback = true }) {
                            Label("Walkthrough", systemImage: "play.rectangle.fill")
                        }
                        .buttonStyle(GhostButtonStyle())

                        Button("Done") { dismiss() }
                            .buttonStyle(GlowButtonStyle(isCompact: true))
                    }
                }
                .padding(20)

                Rectangle()
                    .fill(Color.white.opacity(0.04))
                    .frame(height: 1)

                HStack(alignment: .top, spacing: 0) {
                    // Markdown content
                    ScrollView {
                        Text(skill.markdownContent)
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(20)
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color.black.opacity(0.15))

                    Rectangle()
                        .fill(Color.white.opacity(0.04))
                        .frame(width: 1)

                    // Right sidebar
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            // Quality Score
                            if let score = skill.qualityScore {
                                QualityScoreView(score: score)
                            }

                            // Category
                            VStack(alignment: .leading, spacing: 8) {
                                GlassSectionHeader(title: "Category", icon: "folder.fill")
                                Picker("Category", selection: $selectedCategory) {
                                    ForEach(SkillCategory.allCases, id: \.self) { cat in
                                        Label(cat.rawValue, systemImage: cat.icon).tag(cat)
                                    }
                                }
                                .labelsHidden()
                                .onChange(of: selectedCategory) { _, newValue in
                                    skillsVM.updateCategory(skill, category: newValue)
                                }
                            }

                            Rectangle().fill(Color.white.opacity(0.04)).frame(height: 1)

                            // Tags
                            VStack(alignment: .leading, spacing: 10) {
                                GlassSectionHeader(title: "Tags", icon: "tag.fill")
                                FlowLayout(spacing: 4) {
                                    ForEach(skill.tags, id: \.self) { tag in
                                        HStack(spacing: 3) {
                                            Text(tag)
                                                .font(.system(size: 11, weight: .medium))
                                            Button(action: { skillsVM.removeTag(skill, tag: tag) }) {
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 8, weight: .bold))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            Capsule()
                                                .fill(GlassDesign.glowPurple.opacity(0.12))
                                        )
                                        .overlay(
                                            Capsule()
                                                .stroke(GlassDesign.glowPurple.opacity(0.2), lineWidth: 0.5)
                                        )
                                        .foregroundStyle(GlassDesign.glowPurple)
                                    }
                                }
                                HStack(spacing: 6) {
                                    TextField("Add tag...", text: $newTag)
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 12))
                                        .padding(8)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(Color.white.opacity(0.04))
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                                        )
                                        .onSubmit {
                                            if !newTag.isEmpty {
                                                skillsVM.addTag(skill, tag: newTag)
                                                newTag = ""
                                            }
                                        }
                                    Button(action: {
                                        if !newTag.isEmpty {
                                            skillsVM.addTag(skill, tag: newTag)
                                            newTag = ""
                                        }
                                    }) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 12, weight: .bold))
                                    }
                                    .buttonStyle(GhostButtonStyle(accentColor: GlassDesign.glowPurple))
                                }
                            }

                            Rectangle().fill(Color.white.opacity(0.04)).frame(height: 1)

                            // Remarks
                            VStack(alignment: .leading, spacing: 10) {
                                GlassSectionHeader(title: "Remarks", icon: "text.bubble.fill")

                                ForEach(skill.remarks) { remark in
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(remark.text)
                                                .font(.system(size: 12))
                                            if let step = remark.attachedToStep {
                                                GlassPill(text: "Step \(step)", icon: "number", color: GlassDesign.glowCyan, size: .small)
                                            }
                                            Text(remark.createdAt, style: .relative)
                                                .font(.system(size: 10))
                                                .foregroundStyle(.tertiary)
                                        }
                                        Spacer()
                                        Button(action: { skillsVM.removeRemark(skill, remarkId: remark.id) }) {
                                            Image(systemName: "trash")
                                                .font(.system(size: 10))
                                                .foregroundStyle(.red.opacity(0.5))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(10)
                                    .glassCard(accent: .yellow)
                                }

                                HStack(spacing: 6) {
                                    TextField("Add remark...", text: $newRemark)
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 12))
                                        .padding(8)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(Color.white.opacity(0.04))
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                                        )
                                        .onSubmit {
                                            if !newRemark.isEmpty {
                                                skillsVM.addRemark(skill, text: newRemark)
                                                newRemark = ""
                                            }
                                        }
                                    Button(action: {
                                        if !newRemark.isEmpty {
                                            skillsVM.addRemark(skill, text: newRemark)
                                            newRemark = ""
                                        }
                                    }) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 12, weight: .bold))
                                    }
                                    .buttonStyle(GhostButtonStyle(accentColor: .yellow))
                                }
                            }

                            Rectangle().fill(Color.white.opacity(0.04)).frame(height: 1)

                            // Export actions
                            VStack(alignment: .leading, spacing: 8) {
                                GlassSectionHeader(title: "Export", icon: "square.and.arrow.up.fill")

                                GlassExportButton(label: "Save as SKILL.md", icon: "doc.text", color: GlassDesign.glowPurple) {
                                    ExportService().exportAsMarkdown(skill: skill)
                                }
                                GlassExportButton(label: "Export Skill Directory", icon: "folder.badge.plus", color: GlassDesign.glowCyan) {
                                    ExportService().exportAsSkillDirectory(skill: skill)
                                }
                                GlassExportButton(label: "Export .skillpack", icon: "square.and.arrow.up.on.square", color: .orange) {
                                    SkillPackService().exportSkillPack(skill: skill)
                                }
                                GlassExportButton(label: "Install to ~/skills/", icon: "arrow.down.to.line", color: .green, isPrimary: true) {
                                    _ = ExportService().installToSkillsDirectory(skill: skill)
                                }
                                GlassExportButton(label: "Copy to Clipboard", icon: "doc.on.doc", color: .secondary) {
                                    ExportService().copyToClipboard(skill: skill)
                                }
                            }
                        }
                        .padding(16)
                    }
                    .frame(width: 280)
                }
            }
        }
        .frame(minWidth: 900, minHeight: 600)
        .sheet(isPresented: $showPlayback) {
            PlaybackView(skill: skill, session: nil)
        }
    }
}

// MARK: - Glass Export Button

struct GlassExportButton: View {
    let label: String
    let icon: String
    var color: Color = GlassDesign.glowPurple
    var isPrimary: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundStyle(color)
                    .frame(width: 18)
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isPrimary ? color.opacity(0.12) : Color.white.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isPrimary ? color.opacity(0.3) : Color.white.opacity(0.06), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        for (index, offset) in result.offsets.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + offset.x, y: bounds.minY + offset.y), proposal: .unspecified)
        }
    }

    private func computeLayout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, offsets: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var offsets: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            offsets.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            maxX = max(maxX, currentX)
        }

        return (CGSize(width: maxX, height: currentY + lineHeight), offsets)
    }
}
