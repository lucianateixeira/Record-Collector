import Foundation
import SwiftData

enum RecordStatus: String {
    case owned
    case wishlist
}

/// A record saved on the phone (owned or wishlist).
@Model
final class Album {
    @Attribute(.unique) var sourceID: String   // Spotify album ID
    var title: String
    var artist: String
    var year: Int?
    var coverURL: String
    var statusRaw: String                      // stored as String so @Query can filter on it
    var dateAdded: Date

    @Relationship(deleteRule: .cascade, inverse: \Track.album)
    var tracks: [Track] = []

    var status: RecordStatus {
        get { RecordStatus(rawValue: statusRaw) ?? .wishlist }
        set { statusRaw = newValue.rawValue }
    }

    init(sourceID: String, title: String, artist: String, year: Int?, coverURL: String, status: RecordStatus) {
        self.sourceID = sourceID
        self.title = title
        self.artist = artist
        self.year = year
        self.coverURL = coverURL
        self.statusRaw = status.rawValue
        self.dateAdded = Date()
    }
}

/// One track, with vinyl-style position ("A1", "B2"...).
@Model
final class Track {
    var position: String
    var title: String
    var album: Album?

    init(position: String, title: String) {
        self.position = position
        self.title = title
    }
}

/// A search result from an API. Not saved until the user adds it.
struct AlbumSummary: Identifiable, Hashable {
    let id: String        // stable ID from the source
    let title: String
    let artist: String
    let year: Int?
    let coverURL: String
}
