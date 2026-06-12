import SwiftUI

struct DevConsoleView: View {
    @ObservedObject var viewModel: PlayerViewModel
    @State private var selectedTab = 0
    @State private var isCopied = false

    var body: some View {
        VStack(spacing: 0) {
            consoleHeader

            Divider()
                .background(Color.white.opacity(0.06))

            tabContent
        }
        .frame(height: 200)
        .background(
            Color(white: 0.05)
                .overlay(
                    VStack {
                        LinearGradient(
                            colors: [Color.white.opacity(0.02), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        Spacer()
                    }
                )
        )
    }

    // MARK: - Header

    private var consoleHeader: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "terminal")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.accentColor.opacity(0.8))

                Text("SECURITY CONSOLE")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.5))
                    .tracking(1.5)
            }

            Spacer()

            latencyBadge

            tabPicker

            Button(action: {
                withAnimation { viewModel.clearLogs() }
            }) {
                Image(systemName: "trash")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.35))
            }
            .buttonStyle(.plain)
            .help("Clear Console")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.3))
    }

    private var latencyBadge: some View {
        Group {
            if viewModel.connectionLatencyMs > 0 {
                HStack(spacing: 5) {
                    Circle()
                        .fill(latencyColor)
                        .frame(width: 6, height: 6)
                        .shadow(color: latencyColor.opacity(0.5), radius: 3)

                    Text("\(Int(viewModel.connectionLatencyMs))ms")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.05))
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                        )
                )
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
        .background(
            Capsule(style: .continuous)
                .fill(Color.white.opacity(0.04))
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                )
        )
    }

    private func tabButton(title: String, tag: Int) -> some View {
        Button(action: { withAnimation(.spring(response: 0.25)) { selectedTab = tag } }) {
            Text(title)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundColor(selectedTab == tag ? .white : .white.opacity(0.4))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(
                    selectedTab == tag
                    ? AnyShapeStyle(
                        Capsule(style: .continuous)
                            .fill(Color.accentColor.opacity(0.2))
                      )
                    : AnyShapeStyle(Capsule(style: .continuous).fill(Color.clear))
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
                LazyVStack(alignment: .leading, spacing: 4) {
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
                .padding(12)
            }
            .onChange(of: viewModel.logs.count) { _ in
                if let last = viewModel.logs.last {
                    withAnimation(.spring(response: 0.3)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private func logRow(_ log: PlayerViewModel.ConsoleLog) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(formatTime(log.timestamp))
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.25))
                .frame(width: 72, alignment: .leading)

            Text(logPrefix(for: log.type))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(logColor(for: log.type))
                .frame(width: 36, alignment: .leading)

            Text(log.message)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.75))
                .textSelection(.enabled)
        }
        .padding(.vertical, 2)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(log.type == .error ? Color.red.opacity(0.06) : Color.clear)
        )
    }

    // MARK: - JSON Tab

    private var jsonTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if viewModel.rawTokenJson.isEmpty {
                    emptyState(
                        icon: "doc.text",
                        message: "No active token payload."
                    )
                } else {
                    HStack {
                        Text("GET /api/cfToken → Response")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundColor(.white.opacity(0.35))

                        Spacer()

                        Button(action: {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(viewModel.rawTokenJson, forType: .string)
                            withAnimation { isCopied = true }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                withAnimation { isCopied = false }
                            }
                        }) {
                            HStack(spacing: 5) {
                                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                                    .font(.system(size: 10, weight: .semibold))
                                Text(isCopied ? "Copied" : "Copy")
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                            }
                            .foregroundColor(isCopied ? .green : .accentColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(isCopied ? Color.green.opacity(0.1) : Color.accentColor.opacity(0.1))
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .stroke(
                                                (isCopied ? Color.green : Color.accentColor).opacity(0.2),
                                                lineWidth: 0.5
                                            )
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Text(viewModel.rawTokenJson)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(.green.opacity(0.85))
                        .textSelection(.enabled)
                        .lineSpacing(3)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.black.opacity(0.3))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(Color.white.opacity(0.05), lineWidth: 0.5)
                                )
                        )
                }
            }
            .padding(12)
        }
    }

    // MARK: - Security Flow Tab

    private var securityFlowTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("AWS CLOUDFRONT SECURITY FLOW")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.6)],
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
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ACTIVE STREAM URL")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.35))
                            .tracking(1)

                        Text(viewModel.resolvedUrl)
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundColor(.yellow.opacity(0.85))
                            .textSelection(.enabled)
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(Color.black.opacity(0.4))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .stroke(Color.yellow.opacity(0.1), lineWidth: 0.5)
                                    )
                            )
                    }
                }
            }
            .padding(12)
        }
    }

    // MARK: - Helpers

    private func flowSection(title: String, body text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.9))

            Text(text)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.45))
                .lineSpacing(1)
        }
    }

    private func emptyState(icon: String, message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .light))
                .foregroundColor(.white.opacity(0.15))

            Text(message)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.3))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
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
