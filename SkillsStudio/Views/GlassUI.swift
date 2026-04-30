import SwiftUI

// MARK: - Design Tokens

enum GlassDesign {
    // Accent gradients
    static let accentGradient = LinearGradient(
        colors: [Color(hex: "6C5CE7"), Color(hex: "A29BFE")],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let warmGradient = LinearGradient(
        colors: [Color(hex: "FD79A8"), Color(hex: "FDCB6E")],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let coolGradient = LinearGradient(
        colors: [Color(hex: "00CEC9"), Color(hex: "6C5CE7")],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let successGradient = LinearGradient(
        colors: [Color(hex: "00B894"), Color(hex: "55EFC4")],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let dangerGradient = LinearGradient(
        colors: [Color(hex: "FF6B6B"), Color(hex: "FFA07A")],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let meshGradient = LinearGradient(
        colors: [
            Color(hex: "6C5CE7").opacity(0.15),
            Color(hex: "A29BFE").opacity(0.08),
            Color(hex: "00CEC9").opacity(0.12),
            Color(hex: "FD79A8").opacity(0.06)
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    // Glass properties
    static let glassOpacity: Double = 0.08
    static let glassBorderOpacity: Double = 0.15
    static let glassBlur: CGFloat = 20
    static let glowRadius: CGFloat = 12
    static let cornerRadius: CGFloat = 16
    static let cardCornerRadius: CGFloat = 14
    static let smallCornerRadius: CGFloat = 10
    static let microCornerRadius: CGFloat = 8

    // Spacing
    static let panelPadding: CGFloat = 24
    static let cardPadding: CGFloat = 16
    static let sectionSpacing: CGFloat = 24
    static let itemSpacing: CGFloat = 12

    // Colors
    static let surfaceColor = Color(nsColor: .windowBackgroundColor)
    static let elevatedSurface = Color.white.opacity(0.04)
    static let subtleBorder = Color.white.opacity(0.08)
    static let glowPurple = Color(hex: "6C5CE7")
    static let glowCyan = Color(hex: "00CEC9")
    static let glowPink = Color(hex: "FD79A8")
    static let glowOrange = Color(hex: "FDCB6E")
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Glass Panel Modifier

struct GlassPanel: ViewModifier {
    var cornerRadius: CGFloat = GlassDesign.cornerRadius
    var glowColor: Color? = nil
    var intensity: Double = 1.0

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    // Base frosted glass
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(.ultraThinMaterial)

                    // Subtle gradient overlay
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.06 * intensity),
                                    Color.white.opacity(0.02 * intensity)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.18 * intensity),
                                Color.white.opacity(0.05 * intensity)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: (glowColor ?? .clear).opacity(0.15), radius: GlassDesign.glowRadius, x: 0, y: 4)
            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Glass Card Modifier (lighter weight)

struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = GlassDesign.cardCornerRadius
    var selected: Bool = false
    var accentColor: Color = GlassDesign.glowPurple

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(.ultraThinMaterial)

                    if selected {
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .fill(accentColor.opacity(0.08))
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        selected
                            ? accentColor.opacity(0.4)
                            : Color.white.opacity(0.1),
                        lineWidth: selected ? 1.5 : 0.5
                    )
            )
            .shadow(color: selected ? accentColor.opacity(0.12) : Color.black.opacity(0.05), radius: selected ? 8 : 4, x: 0, y: 2)
    }
}

// MARK: - Glow Button Style

struct GlowButtonStyle: ButtonStyle {
    var gradient: LinearGradient = GlassDesign.accentGradient
    var isCompact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(isCompact ? .subheadline.weight(.semibold) : .body.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, isCompact ? 16 : 24)
            .padding(.vertical, isCompact ? 8 : 12)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: isCompact ? 10 : 12)
                        .fill(gradient)

                    RoundedRectangle(cornerRadius: isCompact ? 10 : 12)
                        .fill(Color.white.opacity(configuration.isPressed ? 0.15 : 0))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: isCompact ? 10 : 12)
                    .stroke(Color.white.opacity(0.2), lineWidth: 0.5)
            )
            .shadow(color: GlassDesign.glowPurple.opacity(configuration.isPressed ? 0.1 : 0.3), radius: configuration.isPressed ? 4 : 10, x: 0, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Ghost Button Style

struct GhostButtonStyle: ButtonStyle {
    var accentColor: Color = GlassDesign.glowPurple

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(accentColor)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(accentColor.opacity(configuration.isPressed ? 0.12 : 0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(accentColor.opacity(0.2), lineWidth: 0.5)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Pill Badge

struct GlassPill: View {
    let text: String
    var icon: String? = nil
    var color: Color = GlassDesign.glowPurple
    var size: PillSize = .regular

    enum PillSize {
        case small, regular
        var font: Font {
            switch self {
            case .small: return .system(size: 10, weight: .semibold)
            case .regular: return .system(size: 11, weight: .semibold)
            }
        }
        var hPad: CGFloat { self == .small ? 6 : 10 }
        var vPad: CGFloat { self == .small ? 2 : 4 }
    }

    var body: some View {
        HStack(spacing: 3) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: size == .small ? 8 : 10))
            }
            Text(text)
                .font(size.font)
        }
        .foregroundStyle(color)
        .padding(.horizontal, size.hPad)
        .padding(.vertical, size.vPad)
        .background(
            Capsule()
                .fill(color.opacity(0.12))
        )
        .overlay(
            Capsule()
                .stroke(color.opacity(0.2), lineWidth: 0.5)
        )
    }
}

// MARK: - Glowing Stat Card

struct GlassStatCard: View {
    let icon: String
    let value: String
    let label: String
    var color: Color = .secondary

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(color)

            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 70)
        .padding(.vertical, 12)
        .padding(.horizontal, 10)
        .modifier(GlassCard())
    }
}

// MARK: - Section Header

struct GlassSectionHeader: View {
    let title: String
    var icon: String? = nil
    var subtitle: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(GlassDesign.accentGradient)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Animated Glow Ring

struct GlowRing: View {
    let progress: Double
    var lineWidth: CGFloat = 6
    var gradient: LinearGradient = GlassDesign.accentGradient
    var size: CGFloat = 60

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: lineWidth)
                .frame(width: size, height: size)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))
                .shadow(color: GlassDesign.glowPurple.opacity(0.3), radius: 6)
        }
    }
}

// MARK: - Animated Pulse Dot

struct PulseDot: View {
    let color: Color
    var size: CGFloat = 10
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.3))
                .frame(width: size * 2, height: size * 2)
                .scaleEffect(isPulsing ? 1.3 : 0.8)
                .opacity(isPulsing ? 0 : 0.6)

            Circle()
                .fill(color)
                .frame(width: size, height: size)
                .shadow(color: color.opacity(0.5), radius: 4)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
    }
}

// MARK: - View Extensions

extension View {
    func glassPanel(cornerRadius: CGFloat = GlassDesign.cornerRadius, glow: Color? = nil, intensity: Double = 1.0) -> some View {
        modifier(GlassPanel(cornerRadius: cornerRadius, glowColor: glow, intensity: intensity))
    }

    func glassCard(cornerRadius: CGFloat = GlassDesign.cardCornerRadius, selected: Bool = false, accent: Color = GlassDesign.glowPurple) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius, selected: selected, accentColor: accent))
    }
}

// MARK: - Mesh Background

struct MeshBackground: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        ZStack {
            // Base dark
            Color(nsColor: .windowBackgroundColor)

            // Animated gradient orbs
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(GlassDesign.glowPurple.opacity(0.06))
                        .frame(width: 400, height: 400)
                        .blur(radius: 80)
                        .offset(
                            x: geo.size.width * 0.2 + sin(phase) * 30,
                            y: geo.size.height * 0.15 + cos(phase) * 20
                        )

                    Circle()
                        .fill(GlassDesign.glowCyan.opacity(0.04))
                        .frame(width: 350, height: 350)
                        .blur(radius: 70)
                        .offset(
                            x: geo.size.width * 0.7 + cos(phase * 0.8) * 25,
                            y: geo.size.height * 0.6 + sin(phase * 0.8) * 30
                        )

                    Circle()
                        .fill(GlassDesign.glowPink.opacity(0.03))
                        .frame(width: 300, height: 300)
                        .blur(radius: 60)
                        .offset(
                            x: geo.size.width * 0.4 + sin(phase * 1.2) * 20,
                            y: geo.size.height * 0.8 + cos(phase * 1.2) * 25
                        )
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: true)) {
                phase = .pi * 2
            }
        }
    }
}
