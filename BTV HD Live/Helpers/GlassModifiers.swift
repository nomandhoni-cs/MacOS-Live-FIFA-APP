import SwiftUI

struct GlassModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var opacity: Double = 0.6

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color.white.opacity(0.05))

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.25),
                                    Color.white.opacity(0.05)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.5
                        )
                }
                .opacity(opacity)
            )
    }
}

struct GlassCapsuleModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                ZStack {
                    Capsule(style: .continuous)
                        .fill(.ultraThinMaterial)
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.08))
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                }
            )
    }
}

struct GlassButtonStyle: ButtonStyle {
    var size: CGFloat = 36
    var isActive: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size * 0.4, weight: .medium))
            .foregroundStyle(isActive ? .white : .primary)
            .frame(width: size, height: size)
            .background(
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                    Circle()
                        .fill(isActive
                              ? Color.accentColor.opacity(0.25)
                              : Color.white.opacity(0.06))
                    Circle()
                        .stroke(Color.white.opacity(isActive ? 0.2 : 0.1), lineWidth: 0.5)
                }
            )
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct FloatingGlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .glassModifier(cornerRadius: 20)
            .shadow(color: .black.opacity(0.25), radius: 20, y: 8)
    }
}

extension View {
    func glass(cornerRadius: CGFloat = 16, opacity: Double = 0.6) -> some View {
        modifier(GlassModifier(cornerRadius: cornerRadius, opacity: opacity))
    }

    func glassCapsule() -> some View {
        modifier(GlassCapsuleModifier())
    }
}
