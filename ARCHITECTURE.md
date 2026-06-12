# BTV HD Live — Full Architecture & Recreation Guide

A native macOS SwiftUI app that streams Bangladesh Television (BTV) live channels by bypassing CloudFront token security and CORS restrictions using `AVFoundation`'s native HLS player.

---

## Table of Contents

1. [Project Structure](#1-project-structure)
2. [Build System (XcodeGen)](#2-build-system-xcodegen)
3. [App Entry Point](#3-app-entry-point)
4. [Data Model](#4-data-model)
5. [Core Streaming Engine (PlayerViewModel)](#5-core-streaming-engine)
6. [HLS Token Interceptor (BTVResourceLoaderDelegate)](#6-hls-token-interceptor)
7. [Views Breakdown](#7-views-breakdown)
8. [The Full Streaming Flow — Step by Step](#8-the-full-streaming-flow)
9. [Why This Works (CORS Bypass)](#9-why-this-works)
10. [Entitlements](#10-entitlements)
11. [How to Recreate From Scratch](#11-how-to-recreate)

---

## 1. Project Structure

```
FIFALiveTv/
├── project.yml                          # XcodeGen manifest (build config)
├── .gitignore
├── ARCHITECTURE.md                      # This file
└── BTV HD Live/                         # Source code root
    ├── BTV_HD_LiveApp.swift             # @main App entry
    ├── BTV_HD_Live.entitlements         # macOS sandbox + network entitlements
    ├── Models/
    │   └── Channel.swift                # Channel data model + hardcoded channel list
    ├── ViewModels/
    │   └── PlayerViewModel.swift        # Core streaming logic (token fetch → AVPlayer)
    ├── Helpers/
    │   └── BTVResourceLoaderDelegate.swift  # HLS playlist URL interceptor
    └── Views/
        ├── ContentView.swift            # Sidebar + navigation split view
        ├── ChannelDetailView.swift      # Video player + controls + info panel
        ├── DevConsoleView.swift         # Debug console (logs, JSON, security flow docs)
        └── VisualEffectView.swift       # NSVisualEffectView wrapper for sidebar blur
```

---

## 2. Build System (XcodeGen)

This project uses **XcodeGen** instead of manually maintaining `.xcodeproj`. You define the project in `project.yml` and regenerate the Xcode project from it.

### `project.yml`

```yaml
name: BTV HD Live
options:
  bundleIdPrefix: com.nomandhoni
targets:
  BTV HD Live:
    type: application
    platform: macOS
    deploymentTarget: "13.0"
    sources:
      - path: BTV HD Live
    settings:
      CODE_SIGN_ENTITLEMENTS: BTV HD Live/BTV_HD_Live.entitlements
      CODE_SIGN_IDENTITY: "-"
      CODE_SIGN_STYLE: Automatic
      DEVELOPMENT_TEAM: ""
      GENERATE_INFOPLIST_FILE: true
```

**Key points:**
- `platform: macOS` — this is a native macOS app (not iOS)
- `deploymentTarget: "13.0"` — requires macOS Ventura+
- `sources: - path: BTV HD Live` — the entire `BTV HD Live/` folder is the source
- `CODE_SIGN_IDENTITY: "-"` — ad-hoc signing (no Apple Developer account needed)
- `GENERATE_INFOPLIST_FILE: true` — Xcode auto-generates Info.plist

**To regenerate the Xcode project after editing `project.yml`:**
```bash
brew install xcodegen
xcodegen generate
```

---

## 3. App Entry Point

### `BTV_HD_LiveApp.swift`

```swift
import SwiftUI

@main
struct BTV_HD_LiveApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
                .background(Color.black)
        }
        .windowStyle(HiddenTitleBarWindowStyle())
        .windowToolbarStyle(.unifiedCompact)
    }
}
```

**What this does:**
- `@main` — marks this as the app entry point
- `ContentView()` — the root view (sidebar + detail split)
- `.preferredColorScheme(.dark)` — forces dark mode
- `.windowStyle(HiddenTitleBarWindowStyle())` — hides the title bar for a cleaner media-player look
- `.windowToolbarStyle(.unifiedCompact)` — compact toolbar in the title bar

---

## 4. Data Model

### `Channel.swift`

```swift
import Foundation

struct Channel: Identifiable, Hashable, Sendable {
    let id: String          // BTV's channelId UUID (used in stream URL)
    let name: String        // Display name (e.g., "BTV National (বিটিভি)")
    let category: String    // Category tag (e.g., "General", "News")
    let description: String // Channel description
    let posterUrl: String   // CDN URL for poster image
    let bannerUrl: String   // CDN URL for banner image
    let symbol: String      // SF Symbol name for UI fallback/decoration

    var streamName: String {
        return name
    }

    // Hardcoded channel list — 4 BTV channels
    static let allChannels: [Channel] = [
        Channel(
            id: "355ba051-9a60-48aa-adcf-5a6c64da8c5c",
            name: "BTV National (বিটিভি)",
            category: "General",
            description: "The premier state-owned television channel of Bangladesh...",
            posterUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_poster/1735648543857_Poster.jpg",
            bannerUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_banner/1735648543850_Banner.jpg",
            symbol: "tv"
        ),
        // ... 3 more channels (BTV News, BTV Chittagong, Sangsad TV)
    ]
}
```

**Key design decisions:**
- `id` is the BTV server's UUID — it's used directly in the stream URL: `{baseUrl}/{userId}/{country}/{channelId}/index.m3u8`
- `Hashable` — needed for `NavigationSplitView` selection binding
- `Sendable` — needed for `@MainActor` concurrency safety
- Channel list is static/hardcoded (no network fetch for channel list)

---

## 5. Core Streaming Engine

### `PlayerViewModel.swift` — The Heart of the App

This is where all the streaming magic happens. Here's the complete flow:

```swift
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
```

**Properties explained:**
- `player` — the `AVPlayer` instance that plays the HLS stream
- `tokenApiUrl` — BTV's CloudFront token API endpoint
- `streamBaseUrl` — base URL for all stream HLS playlists
- `resourceLoaderDelegate` — the custom interceptor that rewrites HLS playlist URLs
- `logs` — console log entries for the debug panel
- `rawTokenJson` — the raw JSON response from the token API
- `resolvedUrl` — the fully assembled stream URL (for debugging)

### The `loadChannel()` Method — Complete Flow

```swift
func loadChannel(_ channel: Channel) {
    // Step 0: Cleanup previous state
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

    // Step 1: Build the token API request
    guard let url = URL(string: tokenApiUrl) else { return }

    var request = URLRequest(url: url)
    // Spoofed headers — bypasses CORS in native URLSession
    request.setValue("https://www.btvlive.gov.bd/", forHTTPHeaderField: "Referer")
    request.setValue("Mozilla/5.0 (Linux; Android 13; Pixel 7)...", forHTTPHeaderField: "User-Agent")

    let startTime = Date()

    // Step 2: Fetch CloudFront token
    activeTask = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
        let latency = Date().timeIntervalSince(startTime) * 1000

        Task { @MainActor in
            self.connectionLatencyMs = latency

            // Step 3: Parse the token response
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let status = json["status"] as? String, status == "success",
                  let userId = json["userId"] as? String,
                  let country = json["country"] as? String,
                  let output = json["output"] as? String else {
                self.statusMessage = "API rejected the request."
                return
            }

            // Step 4: Assemble the full stream URL
            // Format: {baseUrl}/{userId}/{country}/{channelId}/index.m3u8?{output}
            let streamUrl = "\(self.streamBaseUrl)/\(userId)/\(country)/\(channel.id)/index.m3u8?\(output)"

            // Step 5: Convert to custom scheme for AVAssetResourceLoaderDelegate
            // "https://" → "btvhttps://" — forces AVPlayer to ask our delegate
            let customUrl = streamUrl.replacingOccurrences(of: "https://", with: "btvhttps://")
            guard let assetUrl = URL(string: customUrl) else { return }

            // Step 6: Create AVURLAsset with custom scheme interceptor
            let asset = AVURLAsset(url: assetUrl)
            let delegate = BTVResourceLoaderDelegate(tokenQuery: output)
            asset.resourceLoader.setDelegate(delegate, queue: DispatchQueue.global(qos: .userInitiated))
            self.resourceLoaderDelegate = delegate  // Retain the delegate

            // Step 7: Create player and start playback
            let playerItem = AVPlayerItem(asset: asset)
            self.player = AVPlayer(playerItem: playerItem)
            self.player?.play()
        }
    }
    activeTask?.resume()
}
```

### Token API Response Format

The BTV API returns JSON like:
```json
{
    "status": "success",
    "userId": "some-uuid",
    "country": "BD",
    "output": "Policy=...&Signature=...&Key-Pair-Id=..."
}
```

The `output` field contains the CloudFront signed cookie/query parameters.

### URL Assembly Example

```
Base:     https://streams.btvlive.gov.bd/live
UserId:   abc123
Country:  BD
Channel:  355ba051-9a60-48aa-adcf-5a6c64da8c5c
Output:   Policy=ey...&Signature=ABC...&Key-Pair-Id=K123

Result:   https://streams.btvlive.gov.bd/live/abc123/BD/355ba051-9a60-48aa-adcf-5a6c64da8c5c/index.m3u8?Policy=ey...&Signature=ABC...&Key-Pair-Id=K123
```

---

## 6. HLS Token Interceptor

### `BTVResourceLoaderDelegate.swift` — The CORS Bypass Engine

This is the most clever part of the app. Here's how it works:

```swift
import Foundation
import AVFoundation

class BTVResourceLoaderDelegate: NSObject, AVAssetResourceLoaderDelegate, @unchecked Sendable {
    private let tokenQuery: String

    init(tokenQuery: String) {
        self.tokenQuery = tokenQuery
        super.init()
    }

    func resourceLoader(
        _ resourceLoader: AVAssetResourceLoader,
        shouldWaitForLoadingOfRequestedResource loadingRequest: AVAssetResourceLoadingRequest
    ) -> Bool {
        // Only intercept "btvhttps://" scheme URLs
        guard let url = loadingRequest.request.url,
              let scheme = url.scheme,
              scheme == "btvhttps" else {
            return false
        }

        // Step 1: Convert "btvhttps://" back to "https://"
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return false }
        components.scheme = "https"
        guard let realUrl = components.url else { return false }

        // Step 2: Fetch the REAL playlist over HTTPS
        var request = URLRequest(url: realUrl)
        request.setValue("https://www.btvlive.gov.bd/", forHTTPHeaderField: "Referer")
        request.setValue("Mozilla/5.0 ...", forHTTPHeaderField: "User-Agent")

        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data,
                  var playlistContent = String(data: data, encoding: .utf8) else {
                loadingRequest.finishLoading(with: error)
                return
            }

            // Step 3: Rewrite the playlist line by line
            let lines = playlistContent.components(separatedBy: "\n")
            var rewrittenLines: [String] = []

            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)

                // Pass through empty lines and #EXT comments
                if trimmed.isEmpty || trimmed.hasPrefix("#") {
                    rewrittenLines.append(line)
                    continue
                }

                // This is a URL line — resolve relative paths
                var absoluteUrl = trimmed
                if !absoluteUrl.hasPrefix("http") {
                    absoluteUrl = basePath + absoluteUrl
                }

                if trimmed.hasSuffix(".m3u8") || trimmed.contains(".m3u8?") {
                    // Sub-playlist: rewrite to "btvhttps://" so it routes through us again
                    let separator = absoluteUrl.contains("?") ? "&" : "?"
                    let withToken = absoluteUrl + separator + tokenQuery
                    rewrittenLines.append(withToken.replacingOccurrences(of: "https://", with: "btvhttps://"))
                } else {
                    // Video segment (.ts): append token, keep as standard "https://"
                    // AVPlayer fetches these directly — no delegate needed
                    let separator = absoluteUrl.contains("?") ? "&" : "?"
                    rewrittenLines.append(absoluteUrl + separator + tokenQuery)
                }
            }

            playlistContent = rewrittenLines.joined(separator: "\n")

            // Step 4: Return the rewritten playlist to AVPlayer
            loadingRequest.dataRequest?.respond(with: playlistContent.data(using: .utf8)!)
            loadingRequest.finishLoading()
        }.resume()

        return true
    }
}
```

### The Custom Scheme Trick Explained

```
Normal URL:    https://streams.btvlive.gov.bd/live/.../index.m3u8?Policy=...
Custom URL:    btvhttps://streams.btvlive.gov.bd/live/.../index.m3u8?Policy=...
```

**Why?** AVPlayer only calls `AVAssetResourceLoaderDelegate` for URLs with **unknown schemes**. By changing `https` → `btvhttps`, AVPlayer can't fetch it directly, so it asks our delegate. The delegate then:

1. Converts back to `https://`
2. Fetches the real playlist from BTV's server
3. Rewrites all URLs in the playlist:
   - `.m3u8` sub-playlists → `btvhttps://` (route through delegate again for token injection)
   - `.ts` video segments → `https://` (AVPlayer fetches directly, tokens already embedded)
4. Returns the modified playlist to AVPlayer

### Why Only Playlists Need Interception

The HLS master playlist points to variant playlists (`.m3u8`), which point to video segments (`.ts`). The security tokens only need to be on playlist requests. Segment URLs already contain the token once appended by us, so AVPlayer can fetch them natively over HTTPS.

```
Master Playlist (btvhttps:// → intercepted by delegate)
  ├── Variant Playlist 720p (btvhttps:// → intercepted)
  │     ├── segment001.ts (https:// → direct, token appended)
  │     ├── segment002.ts (https:// → direct, token appended)
  │     └── ...
  └── Variant Playlist 480p (btvhttps:// → intercepted)
        └── ...
```

---

## 7. Views Breakdown

### ContentView.swift — Sidebar + Navigation

```swift
struct ContentView: View {
    @StateObject private var viewModel = PlayerViewModel()
    @State private var selectedChannel: Channel? = Channel.allChannels.first
    @State private var hoverChannelId: String? = nil

    var body: some View {
        NavigationSplitView {
            // LEFT: Sidebar with channel list
            VStack { ... }
        } detail: {
            // RIGHT: Channel detail view or welcome dashboard
            if let channel = selectedChannel {
                ChannelDetailView(channel: channel, viewModel: viewModel)
            } else {
                welcomeDashboard
            }
        }
        .frame(minWidth: 950, minHeight: 600)
    }
}
```

**Key architecture:**
- `@StateObject private var viewModel = PlayerViewModel()` — owned by ContentView, passed down
- `NavigationSplitView` — macOS native sidebar/detail split
- `selectedChannel` drives which detail is shown
- Welcome dashboard shows when no channel is selected (status cards, channel grid)

**Sidebar features:**
- App branding header with SF Symbol icon
- Channel list with `NavigationLink(value:)` for type-safe selection
- Sidebar uses `VisualEffectView(material: .sidebar)` for native blur
- Footer with "CORS Bypassed" status indicator

### ChannelDetailView.swift — Video Player + Controls

```swift
struct ChannelDetailView: View {
    let channel: Channel
    @ObservedObject var viewModel: PlayerViewModel
    @State private var videoGravity: AVLayerVideoGravity = .resizeAspect
    @State private var isFloating = false
    @State private var showConsole = true
    @State private var isMuted = false

    var body: some View {
        VStack(spacing: 0) {
            // Top toolbar: channel name, aspect ratio, mute, refresh, float, console toggle
            HStack { ... }

            // Video player area (72% of height)
            GeometryReader { geo in
                VStack {
                    if viewModel.isLoading {
                        ProgressView() + status text
                    } else if let player = viewModel.player {
                        NativePlayerView(player: player, gravity: videoGravity)
                    } else {
                        Error state + retry button
                    }
                }
                .frame(height: geo.size.height * 0.72)

                // Channel info panel (28% of height)
                HStack { poster image + description }
                .frame(height: geo.size.height * 0.28)
            }

            // Dev console (toggleable, 200pt height)
            if showConsole {
                DevConsoleView(viewModel: viewModel)
            }
        }
        .onAppear { viewModel.loadChannel(channel) }
        .onChange(of: channel) { viewModel.loadChannel($0) }
    }
}
```

**Controls:**
- **Aspect Ratio**: Fit (letterbox), Fill (crop), Stretch — maps to `AVLayerVideoGravity`
- **Mute**: toggles `player.isMuted`
- **Refresh**: calls `viewModel.retry()` — re-fetches token and reloads
- **Float on Top**: sets `window.level = .floating` via `NSApplication.shared.windows`
- **Console Toggle**: shows/hides `DevConsoleView`

**NativePlayerView** — wraps `AVPlayerView` (AppKit) for SwiftUI:

```swift
struct NativePlayerView: NSViewRepresentable {
    let player: AVPlayer
    var gravity: AVLayerVideoGravity

    func makeNSView(context: Context) -> AVPlayerView {
        let playerView = AVPlayerView()
        playerView.player = player
        playerView.videoGravity = gravity
        playerView.controlsStyle = .floating
        playerView.showsFullScreenToggleButton = true
        return playerView
    }
}
```

### DevConsoleView.swift — Debug Panel

Three tabs:
1. **API Logs** — timestamped log entries with color-coded types (`[INFO]`, `[ OK ]`, `[FAIL]`, `[WARN]`)
2. **Raw JSON** — shows the raw token API response with copy button
3. **Security Flow** — documents the 3-step bypass flow with the live resolved URL

### VisualEffectView.swift — Sidebar Blur

```swift
struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .underWindowBackground
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var state: NSVisualEffectView.State = .active

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        return view
    }
}
```

Used in the sidebar: `.background(VisualEffectView(material: .sidebar, blendingMode: .behindWindow))`

---

## 8. The Full Streaming Flow

Here's the complete sequence from channel selection to video playing:

```
User clicks channel in sidebar
        │
        ▼
ContentView.selectedChannel = channel
        │
        ▼
ChannelDetailView.onAppear / .onChange
        │
        ▼
viewModel.loadChannel(channel)
        │
        ▼
┌─ STEP 1: API Handshake ─────────────────────────────┐
│  GET https://www.btvlive.gov.bd/api/cfToken          │
│  Headers:                                             │
│    Referer: https://www.btvlive.gov.bd/               │
│    User-Agent: Mozilla/5.0 (Android 13; Pixel 7)...  │
│                                                       │
│  Response:                                            │
│  {                                                    │
│    "status": "success",                               │
│    "userId": "abc-123-uuid",                          │
│    "country": "BD",                                   │
│    "output": "Policy=ey...&Signature=ABC...&..."      │
│  }                                                    │
└───────────────────────────────────────────────────────┘
        │
        ▼
┌─ STEP 2: Assemble Stream URL ────────────────────────┐
│  {baseUrl}/{userId}/{country}/{channelId}/index.m3u8 │
│  ?{output}                                            │
│                                                       │
│  Example:                                             │
│  https://streams.btvlive.gov.bd/live/abc123/BD/       │
│  355ba051-.../index.m3u8                              │
│  ?Policy=ey...&Signature=ABC...&Key-Pair-Id=K123     │
└───────────────────────────────────────────────────────┘
        │
        ▼
┌─ STEP 3: Custom Scheme Conversion ───────────────────┐
│  "https://" → "btvhttps://"                           │
│                                                       │
│  Result:                                              │
│  btvhttps://streams.btvlive.gov.bd/live/abc123/BD/    │
│  355ba051-.../index.m3u8?Policy=...&Signature=...     │
└───────────────────────────────────────────────────────┘
        │
        ▼
┌─ STEP 4: AVPlayer Setup ─────────────────────────────┐
│  AVURLAsset(url: customUrl)                           │
│  asset.resourceLoader.setDelegate(delegate)           │
│  AVPlayer(playerItem: AVPlayerItem(asset: asset))     │
│  player.play()                                        │
└───────────────────────────────────────────────────────┘
        │
        ▼
┌─ STEP 5: Resource Loader Intercepts ─────────────────┐
│  AVPlayer tries to fetch btvhttps://... → FAILS       │
│  AVPlayer asks delegate: "handle this URL"            │
│                                                       │
│  Delegate converts btvhttps:// → https://             │
│  Fetches real playlist from BTV server                │
│  Parses playlist line-by-line:                        │
│    • # comments → pass through                        │
│    • .m3u8 URLs → rewrite to btvhttps:// + token      │
│    • .ts URLs   → keep https:// + append token        │
│  Returns rewritten playlist to AVPlayer               │
└───────────────────────────────────────────────────────┘
        │
        ▼
┌─ STEP 6: Video Playback ─────────────────────────────┐
│  AVPlayer fetches .m3u8 sub-playlists via delegate    │
│  (same rewrite process)                               │
│                                                       │
│  AVPlayer fetches .ts segments directly over HTTPS    │
│  (tokens already embedded in URLs)                    │
│                                                       │
│  Hardware-accelerated HLS decoding by AVFoundation    │
│  Video renders in AVPlayerView                        │
└───────────────────────────────────────────────────────┘
```

---

## 9. Why This Works

### The CORS Problem

Web browsers enforce CORS (Cross-Origin Resource Sharing). When a browser JavaScript app tries to fetch `https://www.btvlive.gov.bd/api/cfToken` from a different origin, the browser blocks it. BTV's API also enforces `Referer` checking.

### The Native App Advantage

macOS native apps using `URLSession` are **not subject to CORS restrictions**. The browser security sandbox doesn't apply. So:

- We can set `Referer` headers freely
- We can fetch cross-origin resources
- We can intercept and modify HLS playlists via `AVAssetResourceLoaderDelegate`
- AVPlayer handles HLS natively with hardware acceleration

### The Custom Scheme Trick

`AVAssetResourceLoaderDelegate` only intercepts URLs with schemes that AVPlayer doesn't recognize. By converting `https` → `btvhttps`, we force AVPlayer to ask our delegate for help. The delegate then does the real fetching and URL rewriting.

---

## 10. Entitlements

### `BTV_HD_Live.entitlements`

```xml
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <true/>
    <key>com.apple.security.network.client</key>
    <true/>
    <key>com.apple.security.network.server</key>
    <true/>
</dict>
</plist>
```

- **app-sandbox** — required for Mac App Store, enables sandboxed network access
- **network.client** — allows outgoing HTTP connections (required for API calls + streaming)
- **network.server** — allows incoming connections (needed for some AVPlayer internal networking)

---

## 11. How to Recreate From Scratch

### Prerequisites
- macOS 13.0+
- Xcode 14.0+
- XcodeGen (`brew install xcodegen`)

### Step-by-step

1. **Create the project directory:**
```bash
mkdir BTV\ HD\ Live
cd BTV\ HD\ Live
git init
```

2. **Create `project.yml`** (see Section 2)

3. **Generate the Xcode project:**
```bash
xcodegen generate
```

4. **Create the folder structure:**
```bash
mkdir -p "BTV HD Live/Models"
mkdir -p "BTV HD Live/ViewModels"
mkdir -p "BTV HD Live/Helpers"
mkdir -p "BTV HD Live/Views"
```

5. **Create `BTV_HD_Live.entitlements`** (see Section 10)

6. **Create files in order** (dependencies matter):
   - `BTV HD Live/Models/Channel.swift` — data model first
   - `BTV HD Live/Helpers/BTVResourceLoaderDelegate.swift` — HLS interceptor
   - `BTV HD Live/ViewModels/PlayerViewModel.swift` — depends on Channel + BTVResourceLoaderDelegate
   - `BTV HD Live/Views/VisualEffectView.swift` — standalone helper view
   - `BTV HD Live/Views/DevConsoleView.swift` — depends on PlayerViewModel
   - `BTV HD Live/Views/ChannelDetailView.swift` — depends on PlayerViewModel + NativePlayerView (inline)
   - `BTV HD Live/Views/ContentView.swift` — depends on Channel + PlayerViewModel + ChannelDetailView
   - `BTV HD Live/BTV_HD_LiveApp.swift` — entry point, depends on ContentView

7. **Open in Xcode:**
```bash
open "BTV HD Live.xcodeproj"
```

8. **Build and run** (Cmd+R)

### `.gitignore` for this project

```gitignore
# macOS
.DS_Store
.AppleDouble
.LSOverride
Icon
._*
.DocumentRevisions-V100
.fseventsd
.Spotlight-V100
.TemporaryItems
.Trashes
.VolumeIcon.icns
.com.apple.timemachine.donotpresent

# Xcode - Generated by XcodeGen, don't track
*.xcodeproj
*.xcworkspace/

# Xcode User Data
xcuserdata/
*.xccheckout
*.xcscmblueprint

# Xcode Build
build/
DerivedData/
*.moved-aside
*.pbxuser
!default.pbxuser
*.mode1v3
!default.mode1v3
*.mode2v3
!default.mode2v3
*.perspectivev3
!default.perspectivev3

# Swift Package Manager
.build/
Packages/
Package.resolved
*.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/

# CocoaPods (if ever used)
Pods/

# Misc
*.ipa
*.dSYM.zip
*.dSYM
*.hmap
*.xcuserstate
*.gcno

# IDE
.idea/
.vscode/
*.swp
*.swo
*~
```

**Note:** Since `project.yml` defines the Xcode project, `*.xcodeproj` is excluded from git. Regenerate with `xcodegen generate` after cloning.

---

## Summary

This is a 7-file macOS SwiftUI app that:
1. Fetches CloudFront streaming tokens from BTV's API (bypassing CORS natively)
2. Assembles a signed HLS stream URL
3. Uses a custom URL scheme (`btvhttps://`) to intercept HLS playlist requests
4. Rewrites playlist URLs to embed security tokens
5. Plays the stream via AVPlayer with hardware-accelerated HLS decoding

The entire streaming logic lives in `PlayerViewModel.swift` (token fetch + URL assembly) and `BTVResourceLoaderDelegate.swift` (playlist rewriting). Everything else is UI.
