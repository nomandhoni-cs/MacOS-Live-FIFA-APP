import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = PlayerViewModel()
    @State private var selectedChannel: Channel? = Channel.allChannels.first
    @State private var hoverChannelId: String?
    @State private var showSidebar = true

    var body: some View {
        HStack(spacing: 0) {
            if showSidebar {
                sidebarView
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            detailArea
        }
        .frame(minWidth: 950, minHeight: 600)
        .background(backgroundLayer)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: showSidebar)
    }

    // MARK: - Background

    private var backgroundLayer: some View {
        ZStack {
            Color(white: 0.04)

            LinearGradient(
                colors: [
                    Color.accentColor.opacity(0.03),
                    Color.purple.opacity(0.02),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea()
    }

    // MARK: - Sidebar

    private var sidebarView: some View {
        VStack(alignment: .leading, spacing: 0) {
            sidebarHeader

            Divider()
                .background(Color.white.opacity(0.08))
                .padding(.horizontal, 16)

            channelList

            Spacer(minLength: 0)

            sidebarFooter
        }
        .frame(width: 260)
        .background(
            ZStack {
                Color(white: 0.07)

                VStack {
                    Color.white.opacity(0.04)
                    Color.clear
                }

                LinearGradient(
                    colors: [
                        Color.white.opacity(0.03),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        )
        .overlay(
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.06),
                            Color.white.opacity(0.01)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 1),
            alignment: .trailing
        )
    }

    private var sidebarHeader: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.accentColor.opacity(0.3),
                                    Color.accentColor.opacity(0.1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 42, height: 42)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                        )

                    Image(systemName: "tv.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.white, Color.accentColor.opacity(0.8)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text("BTV HD Live")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text("macOS Streaming Client")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                }

                Spacer()

                Button(action: { withAnimation { showSidebar = false } }) {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
        }
        .padding(.bottom, 14)
    }

    private var channelList: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(Channel.allChannels) { channel in
                    channelRow(channel)
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 8)
        }
    }

    private func channelRow(_ channel: Channel) -> some View {
        let isSelected = selectedChannel?.id == channel.id
        let isHovered = hoverChannelId == channel.id

        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                selectedChannel = channel
            }
        }) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            isSelected
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: [
                                        Color.accentColor.opacity(0.3),
                                        Color.accentColor.opacity(0.15)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                              )
                            : AnyShapeStyle(Color.white.opacity(isHovered ? 0.08 : 0.04))
                        )
                        .frame(width: 34, height: 34)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(
                                    Color.white.opacity(isSelected ? 0.2 : 0.06),
                                    lineWidth: 0.5
                                )
                        )

                    Image(systemName: channel.symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(isSelected ? .white : .accentColor.opacity(0.8))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(channel.name)
                        .font(.system(size: 13, weight: isSelected ? .semibold : .regular, design: .rounded))
                        .foregroundColor(isSelected ? .white : .white.opacity(0.85))
                        .lineLimit(1)

                    Text(channel.category)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.35))
                }

                Spacer()

                if isSelected {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 6, height: 6)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected
                          ? Color.white.opacity(0.06)
                          : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                hoverChannelId = hovering ? channel.id : nil
            }
        }
    }

    private var sidebarFooter: some View {
        VStack(spacing: 10) {
            Divider()
                .background(Color.white.opacity(0.08))
                .padding(.horizontal, 16)

            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                        .shadow(color: .green.opacity(0.5), radius: 4)
                    Text("Secure Stream")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                }

                Spacer()

                Text("AVFoundation")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.25))
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
    }

    // MARK: - Detail

    private var detailArea: some View {
        Group {
            if let channel = selectedChannel {
                ChannelDetailView(channel: channel, viewModel: viewModel, showSidebar: $showSidebar)
            } else {
                welcomeDashboard
            }
        }
    }

    // MARK: - Welcome Dashboard

    private var welcomeDashboard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                heroHeader

                systemStatusSection

                channelQuickLaunch

                howItWorksSection
            }
            .padding(36)
        }
        .overlay(alignment: .topLeading) {
            if !showSidebar {
                sidebarToggleButton
            }
        }
    }

    private var sidebarToggleButton: some View {
        Button(action: { withAnimation { showSidebar = true } }) {
            Image(systemName: "sidebar.left")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
                .frame(width: 32, height: 32)
                .glass()
        }
        .buttonStyle(.plain)
        .padding(.leading, 16)
        .padding(.top, 12)
    }

    private var heroHeader: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.accentColor.opacity(0.2),
                            Color.purple.opacity(0.15),
                            Color.pink.opacity(0.08),
                            Color(white: 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.15),
                                    Color.white.opacity(0.03)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.5
                        )
                )
                .overlay(
                    Circle()
                        .fill(Color.accentColor.opacity(0.08))
                        .frame(width: 300, height: 300)
                        .blur(radius: 80)
                        .offset(x: 100, y: -60)
                )

            VStack(alignment: .leading, spacing: 10) {
                Text("BANGLADESH TELEVISION")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.7)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .tracking(3)

                Text("Live HD Streaming\nPortal")
                    .font(.system(size: 38, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .lineSpacing(4)

                Text("Hardware-accelerated HLS streams\nrunning natively on macOS.")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                    .lineSpacing(2)
            }
            .padding(32)
        }
        .frame(height: 260)
    }

    private var systemStatusSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("System Status")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.6))

            HStack(spacing: 14) {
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
        VStack(alignment: .leading, spacing: 14) {
            Text("Quick Launch")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.6))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 280))], spacing: 12) {
                ForEach(Channel.allChannels) { channel in
                    Button(action: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            selectedChannel = channel
                        }
                    }) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color.accentColor.opacity(0.2),
                                                Color.accentColor.opacity(0.05)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 52, height: 52)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                                    )

                                Image(systemName: channel.symbol)
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(.accentColor)
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text(channel.name)
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white)
                                    .lineLimit(1)

                                Text(channel.category)
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundColor(.white.opacity(0.4))
                            }

                            Spacer()

                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [Color.accentColor, Color.accentColor.opacity(0.7)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        }
                        .padding(14)
                        .glass(cornerRadius: 16)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var howItWorksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("How It Works")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.6))

            VStack(spacing: 2) {
                flowStep(
                    number: "1",
                    title: "Secure Handshake",
                    description: "Dynamic token fetched from BTV CloudFront API"
                )
                flowStep(
                    number: "2",
                    title: "Token Decryption",
                    description: "CloudFront cookie variables mapped to URL query parameters"
                )
                flowStep(
                    number: "3",
                    title: "HLS Assembly",
                    description: "Master index.m3u8 playlist URL fed into AVPlayer"
                )
                flowStep(
                    number: "4",
                    title: "Native Playback",
                    description: "AVPlayer processes HLS streams bypassing browser CORS sandbox"
                )
            }
            .padding(18)
            .glass(cornerRadius: 16, opacity: 0.4)
        }
    }

    private func flowStep(number: String, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.accentColor, Color.accentColor.opacity(0.6)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 26, height: 26)
                .background(
                    Circle()
                        .fill(Color.accentColor.opacity(0.12))
                        .overlay(
                            Circle()
                                .stroke(Color.accentColor.opacity(0.2), lineWidth: 0.5)
                        )
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))

                Text(description)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.4))
            }
            .padding(.top, 2)

            Spacer()
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
    }
}

// MARK: - Status Card

struct StatusCard: View {
    let icon: String
    let title: String
    let status: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(color)

                Spacer()

                Text("ACTIVE")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        Capsule(style: .continuous)
                            .fill(color.opacity(0.15))
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(color.opacity(0.3), lineWidth: 0.5)
                            )
                    )
                    .foregroundColor(color)
            }

            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.4))

            Text(status)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(cornerRadius: 14, opacity: 0.4)
    }
}
