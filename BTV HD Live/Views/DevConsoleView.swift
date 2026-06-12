import SwiftUI

struct DevConsoleView: View {
    @ObservedObject var viewModel: PlayerViewModel
    @State private var selectedTab = 0
    @State private var isCopied = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header Bar
            HStack {
                Label("BTV SECURITY & API CONSOLE", systemImage: "terminal")
                    .font(.system(.caption, design: .monospaced))
                    .fontWeight(.bold)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                // Latency Badge
                if viewModel.connectionLatencyMs > 0 {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(latencyColor)
                            .frame(width: 8, height: 8)
                        Text("\(Int(viewModel.connectionLatencyMs))ms")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.black.opacity(0.2))
                    .cornerRadius(4)
                }
                
                // Tab Picker
                Picker("", selection: $selectedTab) {
                    Text("API Logs").tag(0)
                    Text("Raw JSON").tag(1)
                    Text("Security Flow").tag(2)
                }
                .pickerStyle(.segmented)
                .frame(width: 280)
                .controlSize(.small)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.4))
            
            Divider()
            
            // Tab Contents
            Group {
                switch selectedTab {
                case 0:
                    logConsoleTab
                case 1:
                    jsonTab
                case 2:
                    securityFlowTab
                default:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(white: 0.05))
        }
        .frame(height: 200)
    }
    
    // MARK: - Tab 1: Logs
    private var logConsoleTab: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if viewModel.logs.isEmpty {
                        Text("Console idle. Select a channel to inspect API transactions.")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.gray)
                            .padding()
                    } else {
                        ForEach(viewModel.logs) { log in
                            HStack(alignment: .top, spacing: 8) {
                                Text(formatTime(log.timestamp))
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundColor(.gray)
                                
                                Text(logTextPrefix(for: log.type))
                                    .font(.system(.caption, design: .monospaced))
                                    .fontWeight(.bold)
                                    .foregroundColor(logColor(for: log.type))
                                
                                Text(log.message)
                                    .font(.system(.body, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.9))
                                    .textSelection(.enabled)
                            }
                            .id(log.id)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: viewModel.logs) { _ in
                if let lastLog = viewModel.logs.last {
                    withAnimation {
                        proxy.scrollTo(lastLog.id, anchor: .bottom)
                    }
                }
            }
        }
    }
    
    // MARK: - Tab 2: Raw JSON
    private var jsonTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if viewModel.rawTokenJson.isEmpty {
                    Text("No active token payload. Choose a channel to populate.")
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.gray)
                        .padding()
                } else {
                    HStack {
                        Text("GET /api/cfToken HTTP/1.1 -> Response Body")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.gray)
                        Spacer()
                        Button(action: {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(viewModel.rawTokenJson, forType: .string)
                            isCopied = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                isCopied = false
                            }
                        }) {
                            Label(isCopied ? "Copied" : "Copy JSON", systemImage: isCopied ? "checkmark" : "doc.on.doc")
                        }
                        .buttonStyle(.plain)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.accentColor)
                    }
                    .padding(.bottom, 4)
                    
                    Text(viewModel.rawTokenJson)
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.green)
                        .textSelection(.enabled)
                        .lineSpacing(4)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    // MARK: - Tab 3: Security Flow Document
    private var securityFlowTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("BTV AWS CLOUDFRONT SECURITY BYPASS FLOW")
                    .font(.system(.headline, design: .monospaced))
                    .foregroundColor(.accentColor)
                
                Text("1. API Handshake")
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                Text("The app calls `/api/cfToken` and sets a spoofed Referer header. Standard web browsers block this due to CORS security policies, but the macOS URLSession framework bypasses it completely.")
                    .font(.system(.body))
                    .foregroundColor(.secondary)
                
                Text("2. CloudFront Key Verification")
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                Text("BTV's API validates the headers and replies with AWS CloudFront parameters: status, userId, country, and output (a signed URL suffix containing Policy, Signature, and Key-Pair-Id).")
                    .font(.system(.body))
                    .foregroundColor(.secondary)
                
                Text("3. Unified URL Resolution")
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                Text("We combine the stream base address, userid, country, target channel UUID, and the raw signature: {BaseUrl}/{userId}/{country}/{channelId}/index.m3u8?{output}")
                    .font(.system(.body))
                    .foregroundColor(.secondary)
                
                if !viewModel.resolvedUrl.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Active Stream URL:")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.gray)
                        Text(viewModel.resolvedUrl)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(.yellow)
                            .textSelection(.enabled)
                            .padding(6)
                            .background(Color.black.opacity(0.3))
                            .cornerRadius(4)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(12)
        }
    }
    
    // MARK: - Helper Methods
    
    private var latencyColor: Color {
        if viewModel.connectionLatencyMs < 300 {
            return .green
        } else if viewModel.connectionLatencyMs < 800 {
            return .orange
        } else {
            return .red
        }
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }
    
    private func logTextPrefix(for type: PlayerViewModel.ConsoleLog.LogType) -> String {
        switch type {
        case .info: return "[INFO]"
        case .success: return "[ OK ]"
        case .error: return "[FAIL]"
        case .warning: return "[WARN]"
        }
    }
    
    private func logColor(for type: PlayerViewModel.ConsoleLog.LogType) -> Color {
        switch type {
        case .info: return .blue
        case .success: return .green
        case .error: return .red
        case .warning: return .yellow
        }
    }
}
