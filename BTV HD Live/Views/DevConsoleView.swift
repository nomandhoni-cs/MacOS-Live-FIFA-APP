import SwiftUI

struct DevConsoleView: View {
    @ObservedObject var viewModel: PlayerViewModel
    @State private var selectedTab = 0
    @State private var isCopied = false

    var body: some View {
        VStack(spacing: 0) {
            consoleHeader

            Divider()
                .background(Color.white.opacity(0.05))

            tabContent
        }
        .frame(height: 190)
        .background(
            Color(white: 0.04)
                .overlay(
                    LinearGradient(
                        colors: [Color.white.opacity(0.015), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
    }

    // MARK: - Header

    private var consoleHeader: some View {
        HStack(spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: "terminal")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(.accentColor.opacity(0.75))

                Text("SECURITY CONSOLE")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.45))
                    .tracking(1.5)
            }

            Spacer()

            latencyBadge

            tabPicker

            Button(action: {
                withAnimation { viewModel.clearLogs() }
            }) {
                Image(systemName: "trash")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.3))
            }
            .buttonStyle(.plain)
            .help("Clear Console")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Color.black.opacity(0.25))
    }

    private var latencyBadge: some View {
        Group {
            if viewModel.connectionLatencyMs > 0 {
                HStack(spacing: 4) {
                    Circle()
                        .fill(latencyColor)
                        .frame(width: 5, height: 5)
                        .shadow(color: latencyColor.opacity(0.45), radius: 2.5)

                    Text("\(Int(viewModel.connectionLatencyMs))ms")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.55))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .glass(cornerRadius: 10)
            }
        }
    }

    private var tabPicker: some View {
        HStack(spacing: 0) {
            tabButton(title: "Logs", tag: 0)
            tabButton(title: "JSON", tag: 1)
            tabButton(title: "Flow", tag: 2)
        }
        .padding(2)
        .glass(cornerRadius: 10)
    }

    private func tabButton(title: String, tag: Int) -> some View {
        Button(action: { withAnimation(.spring(response: 0.22)) { selectedTab = tag } }) {
            Text(title)
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundColor(selectedTab == tag ? .white : .white.opacity(0.35))
                .padding(.horizontal, 11)
                .padding(.vertical, 4.5)
                .background(
                    Capsule(style: .continuous)
                        .fill(selectedTab == tag ? Color.accentColor.opacity(0.18) : Color.clear)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tab Content

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case 0: logTab
        case 1: jsonTab
        case 2: securityFlowTab
        default: EmptyView()
        }
    }

    // MARK: - Logs Tab

    private var logTab: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    if viewModel.logs.isEmpty {
                        emptyState(
                            icon: "terminal",
                            message: "Console idle. Select a channel to begin."
                        )
                    } else {
                        ForEach(viewModel.logs) { log in
                            logRow(log)
                                .id(log.id)
                        }
                    }
                }
                .padding(10)
            }
            .onChange(of: viewModel.logs.count) { _ in
                if let last = viewModel.logs.last {
                    withAnimation(.spring(response: 0.28)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private func logRow(_ log: PlayerViewModel.ConsoleLog) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Text(formatTime(log.timestamp))
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.22))
                .frame(width: 68, alignment: .leading)

            Text(logPrefix(for: log.type))
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundColor(logColor(for: log.type))
                .frame(width: 34, alignment: .leading)

            Text(log.message)
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.72))
                .textSelection(.enabled)
        }
        .padding(.vertical, 1.5)
        .padding(.horizontal, 5)
        .background(
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(log.type == .error ? Color.red.opacity(0.05) : Color.clear)
        )
    }

    // MARK: - JSON Tab

    private var jsonTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 9) {
                if viewModel.rawTokenJson.isEmpty {
                    emptyState(
                        icon: "doc.text",
                        message: "No active token payload."
                    )
                } else {
                    HStack {
                        Text("GET /api/cfToken \u{2192} Response")
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundColor(.white.opacity(0.32))

                        Spacer()

                        Button(action: {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(viewModel.rawTokenJson, forType: .string)
                            withAnimation { isCopied = true }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                withAnimation { isCopied = false }
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 9.5, weight: .semibold))
                                Text(isCopied ? "Copied" : "Copy")
                                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                            }
                            .foregroundColor(isCopied ? .green : .accentColor)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .glass(cornerRadius: 8)
                        }
                        .buttonStyle(.plain)
                    }

                    Text(viewModel.rawTokenJson)
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundColor(.green.opacity(0.82))
                        .textSelection(.enabled)
                        .lineSpacing(2.5)
                        .padding(10)
                        .glass(cornerRadius: 7)
                }
            }
            .padding(10)
        }
    }

    // MARK: - Security Flow Tab

    private var securityFlowTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("AWS CLOUDFRONT SECURITY FLOW")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.55)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .tracking(1)

                flowSection(
                    title: "1. API Handshake",
                    body: "Spoofed Referer header bypasses CORS. Native URLSession is not subject to browser security sandbox."
                )

                flowSection(
                    title: "2. CloudFront Key Verification",
                    body: "BTV validates headers and replies with signed URL parameters: Policy, Signature, Key-Pair-Id."
                )

                flowSection(
                    title: "3. Unified URL Resolution",
                    body: "{BaseUrl}/{userId}/{country}/{channelId}/index.m3u8?{output}"
                )

                if !viewModel.resolvedUrl.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("ACTIVE STREAM URL")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.32))
                            .tracking(1)

                        Text(viewModel.resolvedUrl)
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundColor(.yellow.opacity(0.82))
                            .textSelection(.enabled)
                            .padding(8)
                            .glass(cornerRadius: 6)
                    }
                }
            }
            .padding(10)
        }
    }

    // MARK: - Helpers

    private func flowSection(title: String, body text: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.88))

            Text(text)
                .font(.system(size: 10.5, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.4))
                .lineSpacing(1)
        }
    }

    private func emptyState(icon: String, message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .light))
                .foregroundColor(.white.opacity(0.12))

            Text(message)
                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.28))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }

    private var latencyColor: Color {
        if viewModel.connectionLatencyMs < 300 { return .green }
        else if viewModel.connectionLatencyMs < 800 { return .orange }
        else { return .red }
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }

    private func logPrefix(for type: PlayerViewModel.ConsoleLog.LogType) -> String {
        switch type {
        case .info:    return "[INF]"
        case .success: return "[ OK]"
        case .error:   return "[ERR]"
        case .warning: return "[WRN]"
        }
    }

    private func logColor(for type: PlayerViewModel.ConsoleLog.LogType) -> Color {
        switch type {
        case .info:    return .blue
        case .success: return .green
        case .error:   return .red
        case .warning: return .yellow
        }
    }
}
