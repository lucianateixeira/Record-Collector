import Foundation

struct TrackInfo: Hashable {
    let position: String   // "1", "2"... or "1.3" (disc.track) on multi-disc albums
    let title: String
}

/// What the text should be matched against.
enum SearchScope: Hashable {
    case artist   // albums BY this artist: artist:"name"
    case any      // loose match on album or artist name
}

/// One page of search results.
struct SearchPage {
    let items: [AlbumSummary]
    let hasMore: Bool         // true when Spotify says there is a next page
}

/// The screens only talk to this protocol, never to Spotify directly.
protocol AlbumProvider: Sendable {
    func search(_ query: String, scope: SearchScope, offset: Int) async throws -> SearchPage
    func tracks(for id: String) async throws -> [TrackInfo]
}

enum ProviderError: LocalizedError {
    case missingToken
    case unauthorized
    case forbidden
    case rateLimited
    case badResponse
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .missingToken:
            return "Add your Spotify Client ID and Secret in Services/Secrets.swift."
        case .unauthorized:
            return "Spotify rejected your keys. Check them in Secrets.swift."
        case .forbidden:
            return "Spotify refused access. The app owner needs an active Premium subscription."
        case .rateLimited:
            return "Too many requests. Wait a minute and try again."
        case .badResponse:
            return "Unexpected response from Spotify."
        case .http(let code):
            return "Spotify error (\(code))."
        }
    }
}
