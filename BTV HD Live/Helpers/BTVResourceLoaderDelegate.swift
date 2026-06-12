import Foundation
import AVFoundation

/// Intercepts HLS playlist requests via a custom URL scheme (`btvhttps`).
/// Fetches the real playlist over HTTPS, rewrites all segment URLs to embed
/// the CloudFront token directly, then returns the modified playlist.
/// AVPlayer then fetches segments natively over standard HTTPS — no interception needed.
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
        guard let url = loadingRequest.request.url,
              let scheme = url.scheme,
              scheme == "btvhttps" else {
            return false
        }
        
        // Convert btvhttps:// back to https://
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return false
        }
        components.scheme = "https"
        
        guard let realUrl = components.url else { return false }
        
        // Fetch the real playlist
        var request = URLRequest(url: realUrl)
        request.setValue("https://www.btvlive.gov.bd/", forHTTPHeaderField: "Referer")
        request.setValue("Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36", forHTTPHeaderField: "User-Agent")
        
        let tokenQuery = self.tokenQuery
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                loadingRequest.finishLoading(with: error)
                return
            }
            
            guard let data = data,
                  var playlistContent = String(data: data, encoding: .utf8) else {
                loadingRequest.finishLoading(with: NSError(
                    domain: "BTVError", code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Empty playlist response"]
                ))
                return
            }
            
            // Determine base URL for resolving relative paths
            let realUrlString = realUrl.absoluteString
            let basePath: String
            if let lastSlashRange = realUrlString.range(of: "/", options: .backwards) {
                basePath = String(realUrlString[realUrlString.startIndex...lastSlashRange.lowerBound])
            } else {
                basePath = realUrlString
            }
            
            // Rewrite the playlist line-by-line
            let lines = playlistContent.components(separatedBy: "\n")
            var rewrittenLines: [String] = []
            
            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                
                // Skip empty lines and comments
                if trimmed.isEmpty || trimmed.hasPrefix("#") {
                    rewrittenLines.append(line)
                    continue
                }
                
                // This is a URL line
                var absoluteUrl = trimmed
                if !absoluteUrl.hasPrefix("http") {
                    absoluteUrl = basePath + absoluteUrl
                }
                
                if trimmed.hasSuffix(".m3u8") || trimmed.contains(".m3u8?") {
                    // Sub-playlist: rewrite to btvhttps so it routes through us again
                    let separator = absoluteUrl.contains("?") ? "&" : "?"
                    let withToken = absoluteUrl + separator + tokenQuery
                    rewrittenLines.append(withToken.replacingOccurrences(of: "https://", with: "btvhttps://"))
                } else {
                    // Segment (.ts): append token and keep as standard https
                    // AVPlayer will fetch these directly — no delegate needed
                    let separator = absoluteUrl.contains("?") ? "&" : "?"
                    rewrittenLines.append(absoluteUrl + separator + tokenQuery)
                }
            }
            
            playlistContent = rewrittenLines.joined(separator: "\n")
            
            guard let responseData = playlistContent.data(using: .utf8) else {
                loadingRequest.finishLoading(with: NSError(
                    domain: "BTVError", code: -2,
                    userInfo: [NSLocalizedDescriptionKey: "Failed to encode rewritten playlist"]
                ))
                return
            }
            
            // Fill the loading request
            loadingRequest.dataRequest?.respond(with: responseData)
            loadingRequest.finishLoading()
            
        }.resume()
        
        return true
    }
}
