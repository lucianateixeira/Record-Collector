import Foundation

/// Uses Spotify's "Client Credentials" flow: no user login, the app just
/// identifies itself with the Client ID + Secret and gets a temporary token.
actor SpotifyProvider: AlbumProvider {
    static let shared = SpotifyProvider()

    private let base = "https://api.spotify.com/v1"
    private var accessToken: String?
    private var tokenExpiry = Date.distantPast

    private init() {}

    // MARK: Search

    /// Same request as in Postman:  GET /v1/search?q=artist:"name"&type=album&limit=10
    func search(_ query: String, scope: SearchScope, offset: Int) async throws -> SearchPage {
        // Quotes inside the text would break the filter, so drop them.
        let cleaned = query.replacingOccurrences(of: "\"", with: "")
        let q = (scope == .artist) ? "artist:\"\(cleaned)\"" : cleaned

        var components = URLComponents(string: "\(base)/search")!
        components.queryItems = [
            URLQueryItem(name: "q", value: q),
            URLQueryItem(name: "type", value: "album"),
            URLQueryItem(name: "limit", value: "10"),   // Spotify's maximum in Development Mode
            URLQueryItem(name: "offset", value: String(offset))
        ]
        let response: SearchResponse = try await get(components.url!)

        let items = response.albums.items.map { album in
            AlbumSummary(
                id: album.id,
                title: album.name,
                artist: album.artists.map(\.name).joined(separator: ", "),
                year: album.release_date.flatMap { Int($0.prefix(4)) },
                coverURL: Self.bestCover(album.images)
            )
        }
        // "next" is null on the last page.
        return SearchPage(items: items, hasMore: response.albums.next != nil)
    }

    /// Spotify sends each cover in 640, 300 and 64 px. We use the smallest one that is
    /// at least 300 px: sharp in the grid, but light to download.
    private static func bestCover(_ images: [SpotifyImage]) -> String {
        let sorted = images.sorted { ($0.width ?? 0) < ($1.width ?? 0) }
        let chosen = sorted.first { ($0.width ?? 0) >= 300 } ?? sorted.last
        return chosen?.url ?? ""
    }

    // MARK: Track listing

    func tracks(for id: String) async throws -> [TrackInfo] {
        guard let url = URL(string: "\(base)/albums/\(id)") else { throw ProviderError.badResponse }
        let album: AlbumResponse = try await get(url)

        let items = album.tracks.items
        let multiDisc = (items.map { $0.disc_number ?? 1 }.max() ?? 1) > 1

        return items.map { track in
            let number = multiDisc ? "\(track.disc_number ?? 1).\(track.track_number)" : String(track.track_number)
            return TrackInfo(position: number, title: track.name)
        }
    }

    // MARK: Auth

    private func validToken() async throws -> String {
        if let token = accessToken, Date() < tokenExpiry { return token }

        let id = Secrets.spotifyClientID
        let secret = Secrets.spotifyClientSecret
        guard !id.isEmpty, !secret.isEmpty else { throw ProviderError.missingToken }

        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        let basic = Data("\(id):\(secret)".utf8).base64EncodedString()
        request.setValue("Basic \(basic)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("grant_type=client_credentials".utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ProviderError.badResponse }

        switch http.statusCode {
        case 200..<300: break
        case 400, 401:  throw ProviderError.unauthorized
        case 403:       throw ProviderError.forbidden
        case 429:       throw ProviderError.rateLimited
        default:        throw ProviderError.http(http.statusCode)
        }

        let token = try JSONDecoder().decode(TokenResponse.self, from: data)
        accessToken = token.access_token
        tokenExpiry = Date().addingTimeInterval(TimeInterval(token.expires_in - 60))
        return token.access_token
    }

    // MARK: Networking

    private func get<T: Decodable>(_ url: URL) async throws -> T {
        let token = try await validToken()

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ProviderError.badResponse }

        switch http.statusCode {
        case 200..<300:
            break
        case 401:
            accessToken = nil            // force a fresh token next time
            throw ProviderError.unauthorized
        case 403:
            throw ProviderError.forbidden
        case 429:
            throw ProviderError.rateLimited
        default:
            throw ProviderError.http(http.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    // MARK: JSON shapes (only the fields we use)

    private struct TokenResponse: Decodable {
        let access_token: String
        let expires_in: Int
    }

    private struct SearchResponse: Decodable {
        let albums: AlbumPage
    }

    private struct AlbumPage: Decodable {
        let items: [SpotifyAlbum]
        let next: String?
    }

    private struct SpotifyAlbum: Decodable {
        let id: String
        let name: String
        let release_date: String?
        let artists: [SpotifyArtist]
        let images: [SpotifyImage]
    }

    private struct SpotifyArtist: Decodable {
        let name: String
    }

    private struct SpotifyImage: Decodable {
        let url: String
        let width: Int?
    }

    private struct AlbumResponse: Decodable {
        let tracks: TrackPage
    }

    private struct TrackPage: Decodable {
        let items: [SpotifyTrack]
    }

    private struct SpotifyTrack: Decodable {
        let name: String
        let track_number: Int
        let disc_number: Int?
    }
}
