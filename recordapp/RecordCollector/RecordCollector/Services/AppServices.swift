import Foundation

/// The one place that decides which data source the whole app uses.
enum AppServices {
    static let albumProvider: any AlbumProvider = SpotifyProvider.shared
}
