import SwiftUI

// MARK: - Liquid Glass Modifier (macOS 26+ with fallback)

struct LiquidGlassModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var tint: Color?

    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content.glassEffect(
                glass(for: tint),
                in: .rect(cornerRadius: cornerRadius)
            )
        } else {
            content
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(.ultraThinMaterial)

                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(Color.white.opacity(0.04))

                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.2),
                                        Color.white.opacity(0.03)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.5
                            )
                    }
                )
        }
    }

    @available(macOS 26, *)
    private func glass(for tint: Color?) -> Glass {
        if let tint {
            return .regular.tint(tint)
        }
        return .regular
    }
}

// MARK: - Liquid Glass Capsule Modifier

struct LiquidGlassCapsuleModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .glassEffect(.regular, in: .capsule)
        } else {
            content
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    ZStack {
                        Capsule(style: .continuous)
                            .fill(.ultraThinMaterial)
                        Capsule(style: .continuous)
                            .fill(Color.white.opacity(0.06))
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                    }
                )
        }
    }
}

// MARK: - Liquid Glass Interactive Button Style

struct LiquidGlassButtonStyle: ButtonStyle {
    var size: CGFloat = 36
    var isActive: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size * 0.4, weight: .medium))
            .foregroundStyle(isActive ? .white : .primary)
            .frame(width: size, height: size)
            .background {
                if #available(macOS 26, *) {
                    Circle()
                        .glassEffect(
                            isActive
                                ? .regular.tint(.accentColor.opacity(0.3)).interactive()
                                : .regular.interactive(),
                            in: .circle
                        )
                } else {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                        Circle()
                            .fill(isActive
                                  ? Color.accentColor.opacity(0.2)
                                  : Color.white.opacity(0.05))
                        Circle()
                            .stroke(Color.white.opacity(isActive ? 0.18 : 0.08), lineWidth: 0.5)
                    }
                }
            }
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Floating Glass Card

struct FloatingGlassCard<Content: View>: View {
    let cornerRadius: CGFloat
    let content: Content

    init(cornerRadius: CGFloat = 20, @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .glass(cornerRadius: cornerRadius)
            .shadow(color: Color.black.opacity(0.2), radius: 24, y: 8)
    }
}

// MARK: - Glass Window Background (for sidebar/panels)

struct GlassPanelBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background {
                if #available(macOS 26, *) {
                    Rectangle()
                        .glassEffect(.regular, in: .rect(cornerRadius: 0))
                } else {
                    ZStack {
                        Color(white: 0.06)

                        VStack(spacing: 0) {
                            Color.white.opacity(0.03)
                                .frame(height: 200)
                            Color.clear
                        }

                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.02),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                }
            }
    }
}

// MARK: - View Extensions

extension View {
    func glass(cornerRadius: CGFloat = 16, tint: Color? = nil) -> some View {
        modifier(LiquidGlassModifier(cornerRadius: cornerRadius, tint: tint))
    }

    func glassCapsule() -> some View {
        modifier(LiquidGlassCapsuleModifier())
    }

    func glassPanel() -> some View {
        modifier(GlassPanelBackground())
    }
}

// MARK: - Glass Effect Container Wrapper

struct GlassToolbar<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: Content

    init(spacing: CGFloat = 8, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        if #available(macOS 26, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            content
        }
    }
}
