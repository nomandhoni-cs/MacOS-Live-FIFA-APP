import SwiftUI
import AVKit

struct ChannelDetailView: View {
    let channel: Channel
    @ObservedObject var viewModel: PlayerViewModel
    
    @State private var videoGravity: AVLayerVideoGravity = .resizeAspect
    @State private var isFloating = false
    @State private var showConsole = true
    @State private var isMuted = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Channel Header Toolbar
            HStack(spacing: 16) {
                // Info
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(channel.name)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text(channel.category)
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.2))
                            .foregroundColor(.accentColor)
                            .cornerRadius(4)
                    }
                    
                    Text("Live Stream")
                        .font(.caption)
                        .foregroundColor(.green)
                }
                
                Spacer()
                
                // Controls Group
                HStack(spacing: 12) {
                    // Aspect Ratio Toggle
                    Menu {
                        Button("Fit (Letterbox)") { videoGravity = .resizeAspect }
                        Button("Fill (Crop)") { videoGravity = .resizeAspectFill }
                        Button("Stretch") { videoGravity = .resize }
                    } label: {
                        Label(gravityLabel(videoGravity), systemImage: "aspectratio")
                    }
                    .menuStyle(.borderlessButton)
                    .frame(width: 120)
                    
                    // Mute Toggle
                    Button(action: {
                        isMuted.toggle()
                        viewModel.player?.isMuted = isMuted
                    }) {
                        Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .foregroundColor(isMuted ? .red : .primary)
                    }
                    .buttonStyle(.plain)
                    .help(isMuted ? "Unmute" : "Mute")
                    
                    // Refresh Stream
                    Button(action: {
                        viewModel.retry()
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.plain)
                    .help("Refresh Handshake & Reload Stream")
                    
                    // Always On Top
                    Button(action: {
                        isFloating.toggle()
                        toggleAlwaysOnTop()
                    }) {
                        Image(systemName: isFloating ? "pin.fill" : "pin")
                            .foregroundColor(isFloating ? .yellow : .primary)
                    }
                    .buttonStyle(.plain)
                    .help(isFloating ? "Disable Float on Top" : "Enable Float on Top (Picture-in-Picture)")
                    
                    // Console Toggle
                    Button(action: {
                        withAnimation {
                            showConsole.toggle()
                        }
                    }) {
                        Image(systemName: "terminal")
                            .foregroundColor(showConsole ? .accentColor : .primary)
                    }
                    .buttonStyle(.plain)
                    .help(showConsole ? "Hide Security Console" : "Show Security Console")
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color(white: 0.1).opacity(0.8))
            
            Divider()
            
            // Video Player and Info
            GeometryReader { geo in
                VStack(spacing: 0) {
                    // Video Area
                    ZStack {
                        Color.black
                        
                        if viewModel.isLoading {
                            VStack(spacing: 16) {
                                ProgressView()
                                    .scaleEffect(1.2)
                                Text(viewModel.statusMessage)
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                            }
                        } else if let player = viewModel.player {
                            NativePlayerView(player: player, gravity: videoGravity)
                                .onAppear {
                                    player.isMuted = isMuted
                                }
                        } else {
                            VStack(spacing: 20) {
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.system(size: 48))
                                    .foregroundColor(.red)
                                Text(viewModel.statusMessage)
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                                
                                Button("Re-authenticate & Retry") {
                                    viewModel.retry()
                                }
                                .keyboardShortcut("r", modifiers: .command)
                            }
                        }
                    }
                    .frame(height: geo.size.height * 0.72)
                    
                    // Channel Info & Details
                    HStack(alignment: .top, spacing: 16) {
                        // Poster Banner
                        AsyncImage(url: URL(string: channel.posterUrl)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Color.secondary.opacity(0.2)
                        }
                        .frame(width: 120, height: 75)
                        .cornerRadius(6)
                        .clipped()
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Broadcasting Status")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                            
                            Text(channel.description)
                                .font(.body)
                                .foregroundColor(.white.opacity(0.85))
                                .lineLimit(2)
                        }
                        
                        Spacer()
                    }
                    .padding(16)
                    .background(Color(white: 0.08))
                    .frame(height: geo.size.height * 0.28)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // Dev Console
            if showConsole {
                Divider()
                DevConsoleView(viewModel: viewModel)
            }
        }
        .background(Color.black)
        .onAppear {
            viewModel.loadChannel(channel)
        }
        .onChange(of: channel) { newChannel in
            viewModel.loadChannel(newChannel)
        }
        .onDisappear {
            // Return window state to normal
            if isFloating {
                isFloating = false
                toggleAlwaysOnTop()
            }
        }
    }
    
    private func gravityLabel(_ gravity: AVLayerVideoGravity) -> String {
        switch gravity {
        case .resizeAspect: return "Fit"
        case .resizeAspectFill: return "Fill"
        case .resize: return "Stretch"
        default: return "Aspect Ratio"
        }
    }
    
    private func toggleAlwaysOnTop() {
        if let window = NSApplication.shared.windows.first(where: { $0.isKeyWindow }) ?? NSApplication.shared.windows.first {
            window.level = isFloating ? .floating : .normal
        }
    }
}

// Custom macOS AVPlayerView implementation
struct NativePlayerView: NSViewRepresentable {
    let player: AVPlayer
    var gravity: AVLayerVideoGravity
    
    func makeNSView(context: Context) -> AVPlayerView {
        let playerView = AVPlayerView()
        playerView.player = player
        playerView.videoGravity = gravity
        playerView.controlsStyle = .floating
        playerView.showsFrameSteppingButtons = false
        playerView.showsSharingServiceButton = false
        playerView.showsFullScreenToggleButton = true
        return playerView
    }
    
    func updateNSView(_ nsView: AVPlayerView, context: Context) {
        nsView.player = player
        nsView.videoGravity = gravity
    }
}
