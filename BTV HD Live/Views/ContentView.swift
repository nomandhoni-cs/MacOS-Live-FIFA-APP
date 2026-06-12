import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = PlayerViewModel()
    @State private var selectedChannel: Channel? = Channel.allChannels.first
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(selection: $selectedChannel) {
                ForEach(Channel.allChannels) { channel in
                    NavigationLink(value: channel) {
                        Label {
                            Text(channel.name)
                        } icon: {
                            Image(systemName: channel.symbol)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .modifier(SidebarGlassEffect())
            .navigationSplitViewColumnWidth(min: 240, ideal: 260, max: 300)
        } detail: {
            detailArea
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 950, minHeight: 600)
        .background(appBackground)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: selectedChannel?.id)
    }

    // MARK: - App Background

    private var appBackground: some View {
        ZStack {
            Color(white: 0.035)

            LinearGradient(
                colors: [
                    Color.accentColor.opacity(0.025),
                    Color.purple.opacity(0.015),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            GeometryReader { geo in
                Circle()
                    .fill(Color.accentColor.opacity(0.04))
                    .frame(width: 500, height: 500)
                    .blur(radius: 120)
                    .offset(x: geo.size.width * 0.15, y: -geo.size.height * 0.1)
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Detail

    private var detailArea: some View {
        Group {
            if let channel = selectedChannel {
                ChannelDetailView(channel: channel, viewModel: viewModel)
            } else {
                welcomeDashboard
            }
        }
    }

    // MARK: - Welcome Dashboard

    private var welcomeDashboard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroHeader

                systemStatusSection

                channelQuickLaunch

                howItWorksSection
            }
            .padding(32)
        }
    }

    private var heroHeader: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.accentColor.opacity(0.18),
                            Color.purple.opacity(0.12),
                            Color.pink.opacity(0.06),
                            Color(white: 0.07)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.12),
                                    Color.white.opacity(0.02)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.5
                        )
                )
                .overlay(
                    Circle()
                        .fill(Color.accentColor.opacity(0.06))
                        .frame(width: 320, height: 320)
                        .blur(radius: 90)
                        .offset(x: 120, y: -70)
                )

            VStack(alignment: .leading, spacing: 8) {
                Text("BANGLADESH TELEVISION")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.65)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .tracking(3.5)

                Text("Live HD Streaming\nPortal")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .lineSpacing(3)

                Text("Hardware-accelerated HLS streams\nrunning natively on macOS.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.45))
                    .lineSpacing(2)
            }
            .padding(30)
        }
        .frame(height: 250)
    }

    private var systemStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("System Status")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.5))

            HStack(spacing: 12) {
                StatusCard(
                    icon: "checkmark.shield.fill",
                    title: "API Handshake",
                    status: "Operational",
                    color: .green
                )
                StatusCard(
                    icon: "lock.open.fill",
                    title: "CORS Layer",
                    status: "Bypassed (Native)",
                    color: .blue
                )
                StatusCard(
                    icon: "cpu.fill",
                    title: "Video Decoder",
                    status: "AVFoundation HW",
                    color: .purple
                )
            }
        }
    }

    private var channelQuickLaunch: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Launch")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.5))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260))], spacing: 10) {
                ForEach(Channel.allChannels) { channel in
                    Button(action: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                            selectedChannel = channel
                        }
                    }) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color.accentColor.opacity(0.2),
                                                Color.accentColor.opacity(0.04)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 48, height: 48)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                                    )

                                Image(systemName: channel.symbol)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.accentColor)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(channel.name)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white)
                                    .lineLimit(1)

                                Text(channel.category)
                                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                                    .foregroundColor(.white.opacity(0.35))
                            }

                            Spacer()

                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [Color.accentColor, Color.accentColor.opacity(0.65)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        }
                        .padding(12)
                        .glass(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var howItWorksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How It Works")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.5))

            VStack(spacing: 0) {
                flowStep(
                    number: "1",
                    title: "Secure Handshake",
                    description: "Dynamic token fetched from BTV CloudFront API",
                    isLast: false
                )
                flowStep(
                    number: "2",
                    title: "Token Decryption",
                    description: "CloudFront cookie variables mapped to URL query parameters",
                    isLast: false
                )
                flowStep(
                    number: "3",
                    title: "HLS Assembly",
                    description: "Master index.m3u8 playlist URL fed into AVPlayer",
                    isLast: false
                )
                flowStep(
                    number: "4",
                    title: "Native Playback",
                    description: "AVPlayer processes HLS streams bypassing browser CORS sandbox",
                    isLast: true
                )
            }
            .padding(16)
            .glass(cornerRadius: 14)
        }
    }

    private func flowStep(number: String, title: String, description: String, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.accentColor, Color.accentColor.opacity(0.55)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 24, height: 24)
                .background(
                    Circle()
                        .fill(Color.accentColor.opacity(0.1))
                        .overlay(
                            Circle()
                                .stroke(Color.accentColor.opacity(0.18), lineWidth: 0.5)
                        )
                )

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.88))

                Text(description)
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.35))
            }
            .padding(.top, 2)

            Spacer()
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 4)
        .overlay(
            !isLast
            ? AnyView(
                Divider()
                    .background(Color.white.opacity(0.04))
                    .padding(.horizontal, 20)
                    .offset(y: 22)
              )
            : AnyView(EmptyView()),
            alignment: .bottom
        )
    }
}

// MARK: - Status Card

struct StatusCard: View {
    let icon: String
    let title: String
    let status: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(color)

                Spacer()

                Text("ACTIVE")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(color.opacity(0.12))
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(color.opacity(0.25), lineWidth: 0.5)
                            )
                    )
                    .foregroundColor(color)
            }

            Text(title)
                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.35))

            Text(status)
                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(cornerRadius: 13)
    }
}

// MARK: - Sidebar Glass Effect (macOS 26+)

struct SidebarGlassEffect: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content.glassEffect(in: .rect(cornerRadius: 0))
        } else {
            content
        }
    }
}
