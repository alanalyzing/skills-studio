import SwiftUI

/// Displays the Skill Quality Score as a glass card with breakdown.
struct QualityScoreView: View {
    let score: SkillQualityScore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header with grade
            HStack {
                GlassSectionHeader(title: "Quality Score", icon: "chart.bar.fill")
                Spacer()
                GlassGradeBadge(grade: score.grade, color: score.gradeColor)
            }

            // Overall score ring
            HStack(spacing: 20) {
                GlassScoreRing(value: score.overall, color: score.gradeColor)
                    .frame(width: 70, height: 70)

                VStack(alignment: .leading, spacing: 4) {
                    Text(score.summary)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Rectangle()
                .fill(Color.white.opacity(0.04))
                .frame(height: 1)

            // Breakdown
            VStack(spacing: 8) {
                GlassScoreBar(label: "Screenshot Coverage", value: score.screenshotCoverage, icon: "camera.fill", color: GlassDesign.glowCyan)
                GlassScoreBar(label: "OCR Text Density", value: score.ocrDensity, icon: "text.viewfinder", color: GlassDesign.glowPurple)
                GlassScoreBar(label: "Event Diversity", value: score.eventDiversity, icon: "hand.tap.fill", color: GlassDesign.glowPink)
                GlassScoreBar(label: "Step Completeness", value: score.stepCompleteness, icon: "list.number", color: .orange)
                GlassScoreBar(label: "AI Confidence", value: score.aiConfidence, icon: "brain", color: .green)
            }
        }
        .padding(14)
        .glassCard()
    }
}

// MARK: - Glass Grade Badge

struct GlassGradeBadge: View {
    let grade: String
    let color: Color

    var body: some View {
        Text(grade)
            .font(.system(size: 18, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(color)
                    .shadow(color: color.opacity(0.4), radius: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.3), Color.white.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.5
                    )
            )
    }
}

// MARK: - Glass Score Ring

struct GlassScoreRing: View {
    let value: Double
    let color: Color
    @State private var animatedValue: Double = 0

    var body: some View {
        ZStack {
            // Background ring
            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: 6)

            // Score arc
            Circle()
                .trim(from: 0, to: animatedValue / 100)
                .stroke(
                    AngularGradient(
                        colors: [color.opacity(0.6), color],
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: 6, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.3), radius: 4)

            VStack(spacing: 0) {
                Text("\(Int(animatedValue))")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Text("/ 100")
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.0)) {
                animatedValue = value
            }
        }
    }
}

// MARK: - Glass Score Bar

struct GlassScoreBar: View {
    let label: String
    let value: Double
    let icon: String
    var color: Color = GlassDesign.glowPurple

    private var barColor: Color {
        switch value {
        case 80...100: return .green
        case 60..<80: return .orange
        default: return .red
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(color.opacity(0.7))
                .frame(width: 16)

            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 130, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white.opacity(0.04))
                        .frame(height: 6)

                    RoundedRectangle(cornerRadius: 3)
                        .fill(
                            LinearGradient(
                                colors: [barColor.opacity(0.7), barColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, geo.size.width * value / 100), height: 6)
                        .shadow(color: barColor.opacity(0.3), radius: 2)
                }
            }
            .frame(height: 6)

            Text("\(Int(value))")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .trailing)
        }
    }
}

// MARK: - Compact Quality Badge (for list views)

struct QualityBadgeCompact: View {
    let score: SkillQualityScore

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 9))
            Text(score.grade)
                .font(.system(size: 10, weight: .bold))
            Text("\(Int(score.overall))")
                .font(.system(size: 9, design: .monospaced))
        }
        .foregroundStyle(score.gradeColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(score.gradeColor.opacity(0.1))
        )
        .overlay(
            Capsule()
                .stroke(score.gradeColor.opacity(0.2), lineWidth: 0.5)
        )
    }
}
