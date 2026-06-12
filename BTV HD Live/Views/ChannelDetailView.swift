import SwiftUI
import AVKit

struct ChannelDetailView: View {
    let channel: Channel
    @ObservedObject var viewModel: PlayerViewModel
    @Binding var showSidebar: Bool

    @State private var videoGravity: AVLayerVideoGravity = .resizeAspect
    @State private var isFloating = false
    @State private var showConsole = false
    @State private var isMuted = false
    @State private var controlsVisible = true
    @State private var controlsOpacity: Double = 1
    @State private var isReloading = false
    @State private var showShareSheet = false
    @State private var hoverControl: String?

    var body: some View {
        VStack(spacing: 0) {
            topToolbar

            Divider()
                .background(
                    LinearGradient(
                        colors: [Color.white.opacity(0.08), Color.clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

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

                    if viewModel.player != nil && !viewModel.isLoading {
                        overlayControls
                            .opacity(controlsOpacity)
                            .allowsHitTesting(controlsOpacity > 0.1)
                    }
                }
                .frame(height: geo.size.height)
            }

            if showConsole {
                Divider()
                    .background(Color.white.opacity(0.06))
                DevConsoleView(viewModel: viewModel)
            }
        }
        .background(Color(white: 0.04))
        .onAppear {
            viewModel.loadChannel(channel)
            startAutoHide()
        }
        .onChange(of: channel) { newChannel in
            viewModel.loadChannel(newChannel)
        }
        .onDisappear {
            if isFloating {
                isFloating = false
                toggleAlwaysOnTop()
            }
        }
    }

    // MARK: - Top Toolbar

    private var topToolbar: some View {
        HStack(spacing: 14) {
            if !showSidebar {
                Button(action: { withAnimation { showSidebar = true } }) {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
                .buttonStyle(.plain)
            }

            channelBadge

            Spacer()

            toolbarControls
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(
            Color(white: 0.06)
                .overlay(
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.03), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
        )
    }

    private var channelBadge: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.accentColor.opacity(0.25), Color.accentColor.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 30, height: 30)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                    )

                Image(systemName: channel.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.accentColor)
            }

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 8) {
                    Text(channel.name)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(channel.category)
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.accentColor.opacity(0.15))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .stroke(Color.accentColor.opacity(0.25), lineWidth: 0.5)
                                )
                        )
                        .foregroundColor(.accentColor)
                }

                HStack(spacing: 5) {
                    Circle()
                        .fill(viewModel.player != nil ? Color.green : Color.orange)
                        .frame(width: 5, height: 5)
                        .shadow(color: (viewModel.player != nil ? Color.green : Color.orange).opacity(0.6), radius: 3)

                    Text(viewModel.player != nil ? "Live" : viewModel.statusMessage)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(viewModel.player != nil ? .green : .orange)
                        .lineLimit(1)
                }
            }
        }
    }

    private var toolbarControls: some View {
        HStack(spacing: 6) {
            aspectRatioMenu
            muteButton
            reloadButton
            floatButton
            consoleButton
        }
    }

    private var aspectRatioMenu: some View {
        Menu {
            Button("Fit (Letterbox)") { withAnimation { videoGravity = .resizeAspect } }
            Button("Fill (Crop)") { withAnimation { videoGravity = .resizeAspectFill } }
            Button("Stretch") { withAnimation { videoGravity = .resize } }
        } label: {
            Image(systemName: "aspectratio")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(hoverControl == "aspect" ? .white : .white.opacity(0.6))
        }
        .menuStyle(.borderlessButton)
        .frame(width: 28)
        .onHover { hoverControl = $0 ? "aspect" : nil }
    }

    private var muteButton: some View {
        Button(action: {
            withAnimation(.spring(response: 0.2)) {
                isMuted.toggle()
                viewModel.player?.isMuted = isMuted
            }
        }) {
            Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(isMuted ? .red : (hoverControl == "mute" ? .white : .white.opacity(0.6)))
        }
        .buttonStyle(.plain)
        .help(isMuted ? "Unmute" : "Mute")
        .onHover { hoverControl = $0 ? "mute" : nil }
    }

    private var reloadButton: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3)) {
                isReloading = true
            }
            viewModel.retry()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                withAnimation { isReloading = false }
            }
        }) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(hoverControl == "reload" ? .white : .white.opacity(0.6))
                .rotationEffect(.degrees(isReloading ? 360 : 0))
        }
        .buttonStyle(.plain)
        .help("Reload Stream")
        .onHover { hoverControl = $0 ? "reload" : nil }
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
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(isFloating ? .yellow : (hoverControl == "float" ? .white : .white.opacity(0.6)))
        }
        .buttonStyle(.plain)
        .help(isFloating ? "Disable Float on Top" : "Enable Float on Top")
        .onHover { hoverControl = $0 ? "float" : nil }
    }

    private var consoleButton: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                showConsole.toggle()
            }
        }) {
            Image(systemName: "terminal")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(showConsole ? .accentColor : (hoverControl == "console" ? .white : .white.opacity(0.6)))
        }
        .buttonStyle(.plain)
        .help(showConsole ? "Hide Console" : "Show Console")
        .onHover { hoverControl = $0 ? "console" : nil }
    }

    // MARK: - Player Area

    private func playerArea(player: AVPlayer, geometry: GeometryProxy) -> some View {
        NativePlayerView(player: player, gravity: videoGravity)
            .onAppear { player.isMuted = isMuted }
            .onChange(of: videoGravity) { _ in }
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.3)) {
                    controlsOpacity = hovering ? 1 : 0
                }
                if hovering { startAutoHide() }
            }
    }

    // MARK: - Overlay Controls (on hover)

    private var overlayControls: some View {
        VStack {
            Spacer()
            bottomOverlayBar
        }
        .padding(16)
    }

    private var bottomOverlayBar: some View {
        HStack {
            channelInfoOverlay
            Spacer()
            miniControlsOverlay
        }
        .padding(14)
        .glass(cornerRadius: 14, opacity: 0.7)
        .shadow(color: .black.opacity(0.4), radius: 16, y: 4)
    }

    private var channelInfoOverlay: some View {
        HStack(spacing: 10) {
            AsyncImage(url: URL(string: channel.posterUrl)) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.white.opacity(0.1))
            }
            .frame(width: 48, height: 32)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(channel.name)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(channel.description)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(1)
            }
        }
    }

    private var miniControlsOverlay: some View {
        HStack(spacing: 4) {
            Button(action: {
                withAnimation(.spring(response: 0.2)) {
                    isMuted.toggle()
                    viewModel.player?.isMuted = isMuted
                }
            }) {
                Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isMuted ? .red : .white.opacity(0.7))
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)

            Button(action: {
                withAnimation(.spring(response: 0.2)) {
                    isFloating.toggle()
                    toggleAlwaysOnTop()
                }
            }) {
                Image(systemName: isFloating ? "pin.fill" : "pin")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isFloating ? .yellow : .white.opacity(0.7))
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Loading View

    private var loadingView: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 3)
                    .frame(width: 56, height: 56)

                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .frame(width: 56, height: 56)
                    .rotationEffect(.degrees(viewModel.isLoading ? 360 : 0))
                    .animation(
                        .linear(duration: 1).repeatForever(autoreverses: false),
                        value: viewModel.isLoading
                    )
            }

            VStack(spacing: 6) {
                Text(viewModel.statusMessage)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.8))

                Text("Establishing secure connection")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.35))
            }
        }
    }

    // MARK: - Error View

    private var errorView: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.1))
                    .frame(width: 80, height: 80)
                    .overlay(
                        Circle()
                            .stroke(Color.red.opacity(0.2), lineWidth: 1)
                    )

                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundColor(.red.opacity(0.8))
            }

            VStack(spacing: 8) {
                Text("Stream Unavailable")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(viewModel.statusMessage)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Button(action: {
                withAnimation(.spring(response: 0.3)) {
                    isReloading = true
                }
                viewModel.retry()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    withAnimation { isReloading = false }
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.clockwise")
                        .rotationEffect(.degrees(isReloading ? 360 : 0))
                    Text("Re-authenticate & Retry")
                }
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .glassCapsule()
            }
            .buttonStyle(.plain)
            .keyboardShortcut("r", modifiers: .command)
            .animation(
                isReloading
                ? .linear(duration: 0.8).repeatForever(autoreverses: false)
                : .default,
                value: isReloading
            )
        }
    }

    // MARK: - Helpers

    private func startAutoHide() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            if !isReloading {
                withAnimation(.easeInOut(duration: 0.5)) {
                    controlsOpacity = 0
                }
            }
        }
    }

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
        playerView.controlsStyle = .none
        playerView.showsFullScreenToggleButton = false
        playerView.showsSharingServiceButton = false
        playerView.showsFrameSteppingButtons = false
        return playerView
    }

    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        nsView.player = player
        nsView.videoGravity = gravity
    }
}
