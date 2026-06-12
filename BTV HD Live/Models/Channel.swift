import Foundation

struct Channel: Identifiable, Hashable, Sendable {
    let id: String // BTV's channelId UUID
    let name: String
    let category: String
    let description: String
    let posterUrl: String
    let bannerUrl: String
    let symbol: String // SF Symbol for fallback/decorations
    
    var streamName: String {
        return name
    }
    
    static let allChannels: [Channel] = [
        Channel(
            id: "355ba051-9a60-48aa-adcf-5a6c64da8c5c",
            name: "BTV National (বিটিভি)",
            category: "General",
            description: "The premier state-owned television channel of Bangladesh, broadcasting news, dramas, educational, and cultural programs nationwide.",
            posterUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_poster/1735648543857_Poster.jpg",
            bannerUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_banner/1735648543850_Banner.jpg",
            symbol: "tv"
        ),
        Channel(
            id: "d96eb7f4-83c2-4472-9597-3568390a8ebf",
            name: "BTV News (বিটিভি নিউজ)",
            category: "News",
            description: "24/7 news channel of Bangladesh Television, broadcasting breaking news, political analysis, international bulletins, and talk shows.",
            posterUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_poster/1735648543857_Poster.jpg",
            bannerUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_banner/1735648543850_Banner.jpg",
            symbol: "newspaper"
        ),
        Channel(
            id: "a707f2dc-9704-413a-a67c-17c64a77c350",
            name: "BTV Chittagong (বিটিভি চট্টগ্রাম)",
            category: "Regional",
            description: "Regional channel of Bangladesh Television broadcasting from Chittagong, highlighting local culture, heritage, and regional programming.",
            posterUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_poster/1676193167149_3.png",
            bannerUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_banner/1676439535761_21.png",
            symbol: "mappin.and.ellipse"
        ),
        Channel(
            id: "9ee3b4f9-fd0a-47c5-a135-2575c5691613",
            name: "Sangsad Television (সংসদ টেলিভিশন)",
            category: "Parliamentary & Education",
            description: "Broadcasting live proceedings of the Parliament of Bangladesh, parliamentary debates, and government-designed educational lectures.",
            posterUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_poster/1676193184888_2.png",
            bannerUrl: "https://d38ll44lbmt52p.cloudfront.net/cms/channel_banner/1676439548785_19.png",
            symbol: "building.columns"
        )
    ]
}
