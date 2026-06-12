import SwiftUI
import AVKit

struct ChannelDetailView: View {
    let channel: Channel
    @ObservedObject var viewModel: PlayerViewModel

    @State private var videoGravity: AVLayerVideoGravity = .resizeAspect
    @State private var isFloating = false
    @State private var showConsole = false
    @State private var isMuted = false
    @State private var isReloading = false
    @State private var lastRefreshTime: Date?

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                ZStack {
                    Color.black

                    if viewModel.isLoading {
                        loadingView
                    } else if let player = viewModel.player {
                        playerArea(player: player, geometry: geo)
                    } else {
                        errorView
                    }

                    reloadToast
                }
                .frame(height: geo.size.height)
            }

            if showConsole {
                Divider()
                    .background(Color.white.opacity(0.05))
                DevConsoleView(viewModel: viewModel)
            }
        }
        .background(Color(white: 0.035))
        .toolbar {
            ToolbarItem(placement: .principal) {
                toolbarChannelBadge
            }

            ToolbarItemGroup(placement: .automatic) {
                liveBadge
                aspectRatioMenu
                reloadButton
                floatButton
                consoleButton
            }
        }
        .onAppear {
            viewModel.loadChannel(channel)
        }
        .onChange(of: channel) { newChannel in
            lastRefreshTime = nil
            viewModel.loadChannel(newChannel)
        }
        .onDisappear {
            if isFloating {
                isFloating = false
                toggleAlwaysOnTop()
            }
        }
    }

    // MARK: - Toolbar Items

    private var toolbarChannelBadge: some View {
        HStack(spacing: 8) {
            Image(systemName: channel.symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.accentColor)

            Text(channel.name)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
        }
    }

    private var liveBadge: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color.red)
                .frame(width: 5, height: 5)
            Text("LIVE")
                .font(.system(size: 8, weight: .bold, design: .rounded))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(
            Capsule(style: .continuous)
                .fill(Color.red.opacity(0.85))
        )
        .foregroundColor(.white)
    }

    private var aspectRatioMenu: some View {
        Menu {
            Button("Fit (Letterbox)") { withAnimation { videoGravity = .resizeAspect } }
            Button("Fill (Crop)") { withAnimation { videoGravity = .resizeAspectFill } }
            Button("Stretch") { withAnimation { videoGravity = .resize } }
        } label: {
            Image(systemName: "aspectratio")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.55))
                .frame(width: 26, height: 26)
        }
        .menuStyle(.borderlessButton)
        .frame(width: 26)
    }

    private var reloadButton: some View {
        Button(action: {
            performReload()
        }) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isReloading ? .accentColor : .white.opacity(0.55))
                .frame(width: 26, height: 26)
                .rotationEffect(.degrees(isReloading ? 360 : 0))
        }
        .buttonStyle(.plain)
        .help("Reload Stream (Cmd+R)")
        .keyboardShortcut("r", modifiers: .command)
        .animation(
            isReloading
            ? .linear(duration: 0.8).repeatForever(autoreverses: false)
            : .default,
            value: isReloading
        )
    }

    private var floatButton: some View {
        Button(action: {
            withAnimation(.spring(response: 0.2)) {
                isFloating.toggle()
                toggleAlwaysOnTop()
            }
        }) {
            Image(systemName: isFloating ? "pin.fill" : "pin")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isFloating ? .yellow : .white.opacity(0.55))
                .frame(width: 26, height: 26)
        }
        .buttonStyle(.plain)
        .help(isFloating ? "Disable Float on Top" : "Enable Float on Top")
    }

    private var consoleButton: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                showConsole.toggle()
            }
        }) {
            Image(systemName: "terminal")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(showConsole ? .accentColor : .white.opacity(0.55))
                .frame(width: 26, height: 26)
        }
        .buttonStyle(.plain)
        .help(showConsole ? "Hide Console" : "Show Console")
    }

    // MARK: - Reload Feature

    private func performReload() {
        withAnimation(.spring(response: 0.3)) {
            isReloading = true
        }
        lastRefreshTime = Date()
        viewModel.retry()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation { isReloading = false }
        }
    }

    // MARK: - Player Area

    private func playerArea(player: AVPlayer, geometry: GeometryProxy) -> some View {
        NativePlayerView(player: player, gravity: videoGravity)
            .onAppear { player.isMuted = isMuted }
            .onChange(of: videoGravity) { _ in }
    }

    // MARK: - Reload Toast

    private var reloadToast: some View {
        VStack {
            if isReloading {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .rotationEffect(.degrees(isReloading ? 360 : 0))
                        .animation(
                            .linear(duration: 0.8).repeatForever(autoreverses: false),
                            value: isReloading
                        )

                    Text("Reloading stream")
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                }
                .foregroundColor(.white.opacity(0.82))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .glass(cornerRadius: 14, tint: Color.accentColor.opacity(0.18))
                .shadow(color: .black.opacity(0.24), radius: 16, y: 5)
                .transition(.move(edge: .top).combined(with: .opacity))
                .padding(.top, 16)
            }

            Spacer()
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: isReloading)
        .allowsHitTesting(false)
    }

    // MARK: - Loading View

    private var loadingView: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.06), lineWidth: 2.5)
                    .frame(width: 52, height: 52)

                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.25)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .frame(width: 52, height: 52)
                    .rotationEffect(.degrees(viewModel.isLoading ? 360 : 0))
                    .animation(
                        .linear(duration: 1).repeatForever(autoreverses: false),
                        value: viewModel.isLoading
                    )
            }

            VStack(spacing: 5) {
                Text(viewModel.statusMessage)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.78))

                Text("Establishing secure connection")
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.3))
            }
        }
    }

    // MARK: - Error View

    private var errorView: some View {
        VStack(spacing: 22) {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.08))
                    .frame(width: 76, height: 76)
                    .overlay(
                        Circle()
                            .stroke(Color.red.opacity(0.18), lineWidth: 1)
                    )

                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(.red.opacity(0.75))
            }

            VStack(spacing: 7) {
                Text("Stream Unavailable")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(viewModel.statusMessage)
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.45))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }

            Button(action: { performReload() }) {
                HStack(spacing: 7) {
                    Image(systemName: "arrow.clockwise")
                        .rotationEffect(.degrees(isReloading ? 360 : 0))
                    Text("Re-authenticate & Retry")
                }
                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                .padding(.horizontal, 22)
                .padding(.vertical, 11)
                .glassCapsule()
            }
            .buttonStyle(.plain)
            .animation(
                isReloading
                ? .linear(duration: 0.8).repeatForever(autoreverses: false)
                : .default,
                value: isReloading
            )
        }
    }

    // MARK: - Helpers

    private func toggleAlwaysOnTop() {
        if let window = NSApplication.shared.windows.first(where: { $0.isKeyWindow })
            ?? NSApplication.shared.windows.first {
            window.level = isFloating ? .floating : .normal
        }
    }
}

// MARK: - Native Player View

struct NativePlayerView: NSViewRepresentable {
    let player: AVPlayer
    var gravity: AVLayerVideoGravity

    func makeNSView(context: Context) -> AVPlayerView {
        let playerView = AVPlayerView()
        playerView.player = player
        playerView.videoGravity = gravity
        playerView.controlsStyle = .floating
        playerView.allowsPictureInPicturePlayback = true
        playerView.showsFullScreenToggleButton = true
        playerView.showsSharingServiceButton = false
        playerView.showsFrameSteppingButtons = false
        return playerView
    }

    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        nsView.player = player
        nsView.videoGravity = gravity
        nsView.controlsStyle = .floating
        nsView.allowsPictureInPicturePlayback = true
        nsView.showsFullScreenToggleButton = true
    }
}
