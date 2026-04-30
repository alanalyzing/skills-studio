import SwiftUI

struct WelcomeView: View {
    @State private var animateGlow = false
    @State private var animateCards = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Hero section
            VStack(spacing: 24) {
                // Animated logo
                ZStack {
                    // Outer glow rings
                    Circle()
                        .fill(GlassDesign.glowPurple.opacity(0.06))
                        .frame(width: 160, height: 160)
                        .blur(radius: 30)
                        .scaleEffect(animateGlow ? 1.1 : 0.9)

                    Circle()
                        .fill(GlassDesign.glowCyan.opacity(0.04))
                        .frame(width: 120, height: 120)
                        .blur(radius: 20)
                        .scaleEffect(animateGlow ? 0.95 : 1.05)

                    // Glass icon container
                    ZStack {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.08),
                                        Color.white.opacity(0.02)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 80, height: 80)
                            .overlay(
                                RoundedRectangle(cornerRadius: 24)
                                    .stroke(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.15), Color.white.opacity(0.03)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                            .shadow(color: GlassDesign.glowPurple.opacity(0.3), radius: 20)

                        Image(systemName: "sparkles")
                            .font(.system(size: 34, weight: .medium))
                            .foregroundStyle(GlassDesign.accentGradient)
                    }
                }

                // Title
                VStack(spacing: 8) {
                    Text("Manus Skills Studio")
                        .font(.system(size: 34, weight: .bold))

                    Text("Capture your desktop workflows and convert them\ninto reusable Manus AI Skills")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }

                // Feature cards
                HStack(spacing: 14) {
                    GlassFeatureCard(
                        icon: "record.circle",
                        color: GlassDesign.glowPink,
                        title: "Record",
                        description: "Capture screenshots, clicks, and keystrokes"
                    )
                    .offset(y: animateCards ? 0 : 20)
                    .opacity(animateCards ? 1 : 0)

                    GlassFeatureCard(
                        icon: "sparkles",
                        color: GlassDesign.glowPurple,
                        title: "Generate",
                        description: "AI analyzes your workflow into a structured skill"
                    )
                    .offset(y: animateCards ? 0 : 20)
                    .opacity(animateCards ? 1 : 0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1), value: animateCards)

                    GlassFeatureCard(
                        icon: "books.vertical.fill",
                        color: GlassDesign.glowCyan,
                        title: "Organize",
                        description: "Tag, categorize, and annotate your skills library"
                    )
                    .offset(y: animateCards ? 0 : 20)
                    .opacity(animateCards ? 1 : 0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2), value: animateCards)

                    GlassFeatureCard(
                        icon: "square.and.arrow.up.fill",
                        color: .green,
                        title: "Export",
                        description: "Install skills directly to Manus or export as markdown"
                    )
                    .offset(y: animateCards ? 0 : 20)
                    .opacity(animateCards ? 1 : 0)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.3), value: animateCards)
                }
                .padding(.top, 10)
            }
            .padding(.horizontal, 40)

            Spacer()

            // Bottom hint
            HStack(spacing: 6) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 10))
                Text("Select Recorder from the sidebar to get started")
                    .font(.system(size: 12))
            }
            .foregroundStyle(.tertiary)
            .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity)
        .background(Color.clear)
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                animateGlow = true
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                animateCards = true
            }
        }
    }
}

// MARK: - Glass Feature Card

struct GlassFeatureCard: View {
    let icon: String
    let color: Color
    let title: String
    let description: String
    @State private var isHovered = false

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(isHovered ? 0.15 : 0.08))
                    .frame(width: 48, height: 48)
                    .overlay(
                        Circle()
                            .stroke(color.opacity(0.2), lineWidth: 0.5)
                    )
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(color)
            }

            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                Text(description)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .padding(.horizontal, 14)
        .glassCard(selected: isHovered)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}
