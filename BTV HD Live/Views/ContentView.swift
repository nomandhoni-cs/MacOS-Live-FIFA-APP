import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = PlayerViewModel()
    @State private var selectedChannel: Channel? = Channel.allChannels.first
    @State private var hoverChannelId: String? = nil
    
    var body: some View {
        NavigationSplitView {
            // Sidebar Layout
            VStack(alignment: .leading, spacing: 0) {
                // App Branding Header
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.accentColor.opacity(0.15))
                            .frame(width: 40, height: 40)
                        
                        Image(systemName: "tv.fill")
                            .font(.title2)
                            .foregroundColor(.accentColor)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("BTV HD Live")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        Text("macOS Client")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 20)
                .padding(.bottom, 15)
                
                Divider()
                    .padding(.horizontal, 16)
                
                // Sidebar Channel Navigation List
                List(Channel.allChannels, selection: $selectedChannel) { channel in
                    NavigationLink(value: channel) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(selectedChannel == channel ? Color.white.opacity(0.15) : Color.black.opacity(0.2))
                                    .frame(width: 30, height: 30)
                                
                                Image(systemName: channel.symbol)
                                    .foregroundColor(selectedChannel == channel ? .white : .accentColor)
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(channel.name)
                                    .font(.body)
                                    .fontWeight(selectedChannel == channel ? .semibold : .regular)
                                    .foregroundColor(selectedChannel == channel ? .white : .primary)
                                
                                Text(channel.category)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.sidebar)
                
                Spacer()
                
                // Sidebar Footer Info
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)
                        Text("CORS Bypassed")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Text("Powered by AVFoundation")
                        .font(.caption2)
                        .foregroundColor(.secondary.opacity(0.7))
                }
                .padding(16)
            }
            .background(
                VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
            )
            .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 300)
        } detail: {
            // Detail Area
            if let channel = selectedChannel {
                ChannelDetailView(channel: channel, viewModel: viewModel)
            } else {
                welcomeDashboard
            }
        }
        .frame(minWidth: 950, minHeight: 600)
    }
    
    // MARK: - Welcome / Empty State Dashboard
    private var welcomeDashboard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // Hero Header
                ZStack(alignment: .bottomLeading) {
                    // Modern abstract backdrop gradient
                    LinearGradient(
                        colors: [Color.accentColor.opacity(0.4), Color.purple.opacity(0.3), Color.black],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: 200)
                    .cornerRadius(12)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("BANGLADESH TELEVISION")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.accentColor)
                            .tracking(2)
                        
                        Text("Live HD Streaming Portal")
                            .font(.largeTitle)
                            .fontWeight(.black)
                            .foregroundColor(.white)
                        
                        Text("High-definition, hardware-accelerated streams running natively on macOS.")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.75))
                    }
                    .padding(24)
                }
                
                // System Status Cards
                VStack(alignment: .leading, spacing: 12) {
                    Text("Connection Status")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    HStack(spacing: 16) {
                        statusCard(title: "Handshake API", status: "Operational", color: .green, icon: "checkmark.circle.fill")
                        statusCard(title: "CORS Restrictions", status: "Disabled (Native)", color: .blue, icon: "lock.open.fill")
                        statusCard(title: "Video Decoder", status: "AVPlayer Hardware", color: .purple, icon: "cpu.fill")
                    }
                }
                
                // Channels Quick Launch
                VStack(alignment: .leading, spacing: 12) {
                    Text("Select a Channel")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 280))], spacing: 16) {
                        ForEach(Channel.allChannels) { channel in
                            Button(action: {
                                selectedChannel = channel
                            }) {
                                HStack(spacing: 16) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.white.opacity(0.05))
                                            .frame(width: 60, height: 60)
                                        
                                        Image(systemName: channel.symbol)
                                            .font(.title2)
                                            .foregroundColor(.accentColor)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(channel.name)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        
                                        Text(channel.category)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "play.circle.fill")
                                        .font(.title3)
                                        .foregroundColor(.accentColor)
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(hoverChannelId == channel.id ? Color.white.opacity(0.08) : Color.white.opacity(0.03))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(hoverChannelId == channel.id ? Color.accentColor.opacity(0.3) : Color.clear, lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                            .onHover { isHovered in
                                hoverChannelId = isHovered ? channel.id : nil
                            }
                        }
                    }
                }
                
                // Integration Logic Explanation
                VStack(alignment: .leading, spacing: 12) {
                    Text("How it works")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    VStack(alignment: .leading, spacing: 10) {
                        infoRow(step: "1", text: "Secure handshake fetches the live token dynamically from BTV API.")
                        infoRow(step: "2", text: "The AWS CloudFront cookie variables are decrypted and mapped to URL queries.")
                        infoRow(step: "3", text: "The master index.m3u8 playlist URL is fed directly into Apple's AVPlayer.")
                        infoRow(step: "4", text: "AVPlayer processes HLS streams natively, bypassing web browser CORS sandbox limitations.")
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.02))
                    .cornerRadius(8)
                }
            }
            .padding(30)
        }
        .background(Color(white: 0.04))
    }
    
    // MARK: - Welcome Helpers
    
    private func statusCard(title: String, status: String, color: Color, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Spacer()
                Text("ACTIVE")
                    .font(.system(size: 8, weight: .bold))
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(color.opacity(0.2))
                    .foregroundColor(color)
                    .cornerRadius(2)
            }
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(status)
                .font(.body)
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.03))
        .cornerRadius(8)
    }
    
    private func infoRow(step: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(step)
                .font(.system(.body, design: .monospaced))
                .fontWeight(.bold)
                .foregroundColor(.accentColor)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
            
            Text(text)
                .foregroundColor(.secondary)
                .padding(.top, 2)
        }
    }
}
