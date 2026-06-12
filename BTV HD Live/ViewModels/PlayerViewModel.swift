import Foundation
import AVKit
import Combine

@MainActor
class PlayerViewModel: ObservableObject {
    @Published var player: AVPlayer?
    @Published var isLoading = false
    @Published var statusMessage = "Select a channel to start streaming"
    @Published var currentChannel: Channel?
    
    // Developer console stats
    @Published var logs: [ConsoleLog] = []
    @Published var resolvedUrl: String = ""
    @Published var rawTokenJson: String = ""
    @Published var connectionLatencyMs: Double = 0.0
    
    private let tokenApiUrl = "https://www.btvlive.gov.bd/api/cfToken"
    private let streamBaseUrl = "https://streams.btvlive.gov.bd/live"
    private var activeTask: URLSessionDataTask?
    private var resourceLoaderDelegate: BTVResourceLoaderDelegate?
    
    struct ConsoleLog: Identifiable, Equatable {
        let id = UUID()
        let timestamp = Date()
        let type: LogType
        let message: String
        
        enum LogType {
            case info, success, error, warning
        }
    }
    
    func clearLogs() {
        logs.removeAll()
        rawTokenJson = ""
        resolvedUrl = ""
        connectionLatencyMs = 0.0
    }
    
    func addLog(_ message: String, type: ConsoleLog.LogType = .info) {
        logs.append(ConsoleLog(type: type, message: message))
    }
    
    func loadChannel(_ channel: Channel) {
        activeTask?.cancel()
        player?.pause()
        player = nil
        resourceLoaderDelegate = nil
        
        currentChannel = channel
        isLoading = true
        statusMessage = "Connecting to BTV Security API..."
        
        clearLogs()
        addLog("Initializing stream workflow for \(channel.name)", type: .info)
        addLog("Channel UUID: \(channel.id)", type: .info)
        
        guard let url = URL(string: tokenApiUrl) else {
            statusMessage = "Invalid security token URL."
            addLog("Invalid security token URL.", type: .error)
            isLoading = false
            return
        }
        
        var request = URLRequest(url: url)
        request.setValue("https://www.btvlive.gov.bd/", forHTTPHeaderField: "Referer")
        request.setValue("Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36", forHTTPHeaderField: "User-Agent")
        
        addLog("Fetching CloudFront token from \(tokenApiUrl)", type: .info)
        
        let startTime = Date()
        
        activeTask = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            let latency = Date().timeIntervalSince(startTime) * 1000
            
            Task { @MainActor in
                self.connectionLatencyMs = latency
                self.addLog("API response received in \(Int(latency))ms", type: .success)
                
                if let error = error {
                    self.addLog("Network error: \(error.localizedDescription)", type: .error)
                    self.statusMessage = "Network error. Check your connection."
                    self.isLoading = false
                    return
                }
                
                guard let data = data else {
                    self.addLog("Empty response from BTV API", type: .error)
                    self.statusMessage = "No data received."
                    self.isLoading = false
                    return
                }
                
                if let jsonString = String(data: data, encoding: .utf8) {
                    self.rawTokenJson = jsonString
                    self.addLog("Token payload received successfully", type: .success)
                }
                
                do {
                    guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let status = json["status"] as? String, status == "success",
                          let userId = json["userId"] as? String,
                          let country = json["country"] as? String,
                          let output = json["output"] as? String else {
                        self.addLog("Token rejected or malformed", type: .error)
                        self.statusMessage = "API rejected the request."
                        self.isLoading = false
                        return
                    }
                    
                    self.addLog("UserId: \(userId), Country: \(country)", type: .success)
                    
                    // Build the real stream URL
                    let streamUrl = "\(self.streamBaseUrl)/\(userId)/\(country)/\(channel.id)/index.m3u8?\(output)"
                    self.resolvedUrl = streamUrl
                    self.addLog("Stream URL assembled", type: .success)
                    
                    // Convert to custom scheme so AVAssetResourceLoaderDelegate intercepts it
                    let customUrl = streamUrl.replacingOccurrences(of: "https://", with: "btvhttps://")
                    
                    guard let assetUrl = URL(string: customUrl) else {
                        self.addLog("Failed to create asset URL", type: .error)
                        self.statusMessage = "Invalid stream URL."
                        self.isLoading = false
                        return
                    }
                    
                    self.addLog("Creating AVURLAsset with custom scheme interceptor...", type: .info)
                    
                    let asset = AVURLAsset(url: assetUrl)
                    let delegate = BTVResourceLoaderDelegate(tokenQuery: output)
                    asset.resourceLoader.setDelegate(delegate, queue: DispatchQueue.global(qos: .userInitiated))
                    self.resourceLoaderDelegate = delegate
                    
                    self.addLog("Resource loader delegate attached", type: .success)
                    self.addLog("Playlist URLs → intercepted & rewritten with tokens", type: .info)
                    self.addLog("Segment URLs → fetched natively by AVPlayer over HTTPS", type: .info)
                    
                    let playerItem = AVPlayerItem(asset: asset)
                    self.player = AVPlayer(playerItem: playerItem)
                    self.player?.play()
                    
                    self.addLog("AVPlayer started with hardware-accelerated decoding", type: .success)
                    self.statusMessage = "Playing..."
                    self.isLoading = false
                    
                } catch {
                    self.addLog("JSON parse error: \(error.localizedDescription)", type: .error)
                    self.statusMessage = "Error decoding server response."
                    self.isLoading = false
                }
            }
        }
        
        activeTask?.resume()
    }
    
    func retry() {
        if let channel = currentChannel {
            loadChannel(channel)
        }
    }
    
    func stop() {
        activeTask?.cancel()
        player?.pause()
        player = nil
        resourceLoaderDelegate = nil
        currentChannel = nil
        clearLogs()
        statusMessage = "Select a channel to start streaming"
    }
}
