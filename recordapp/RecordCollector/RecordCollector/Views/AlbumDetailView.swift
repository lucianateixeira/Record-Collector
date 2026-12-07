import SwiftUI
import SwiftData

extension Album {
    var summary: AlbumSummary {
        AlbumSummary(id: sourceID, title: title, artist: artist, year: year, coverURL: coverURL)
    }
}

struct AlbumDetailView: View {
    let summary: AlbumSummary
    var onFinished: (() -> Void)?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var saved: [Album]

    @State private var fetchedTracks: [TrackInfo] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let provider: any AlbumProvider = AppServices.albumProvider

    init(summary: AlbumSummary, onFinished: (() -> Void)? = nil) {
        self.summary = summary
        self.onFinished = onFinished
        let id = summary.id
        _saved = Query(filter: #Predicate<Album> { $0.sourceID == id })
    }

    private var savedAlbum: Album? { saved.first }

    /// Saved tracks if we have them, otherwise the ones just fetched.
    private var displayTracks: [TrackInfo] {
        if let album = savedAlbum, !album.tracks.isEmpty {
            return album.tracks
                .sorted { $0.position.localizedStandardCompare($1.position) == .orderedAscending }
                .map { TrackInfo(position: $0.position, title: $0.title) }
        }
        return fetchedTracks
    }

    var body: some View {
        ZStack {
            Color.customDarkBlue.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 4) {
                        Text(summary.title)
                            .font(.custom(AppFont.heading, size: 30))
                            .foregroundColor(.customSoftPink)
                            .multilineTextAlignment(.center)
                        Text(summary.artist)
                            .font(.custom(AppFont.body, size: 16))
                            .foregroundColor(.customMutedGrey)
                    }

                    HStack(alignment: .top, spacing: 20) {
                        CoverImage(urlString: summary.coverURL)
                            .frame(width: 140, height: 140)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .shadow(radius: 6)

                        VStack(alignment: .leading, spacing: 16) {
                            if let year = summary.year {
                                Label(String(year), systemImage: "calendar")
                            }
                            statusLabel
                        }
                        .font(.custom(AppFont.body, size: 15))
                        .foregroundColor(.customMutedGrey)

                        Spacer()
                    }

                    actionButtons
                    trackListing
                }
                .padding(20)
                .padding(.bottom, 40)   // breathing room under the last track
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(Color.customDarkBlue, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(.customSoftPink)   // back button colour
        .task { await loadTracksIfNeeded() }
    }

    // MARK: Pieces

    @ViewBuilder private var statusLabel: some View {
        switch savedAlbum?.status {
        case .some(.owned):    Label("Owned", systemImage: "checkmark.circle")
        case .some(.wishlist): Label("On wishlist", systemImage: "heart.fill")
        case .none:            EmptyView()
        }
    }

    @ViewBuilder private var actionButtons: some View {
        HStack(spacing: 12) {
            switch savedAlbum?.status {
            case .none:
                pillButton("Mark as owned", systemImage: "checkmark.circle") { save(as: .owned) }
                pillButton("Add to wishlist", systemImage: "heart") { save(as: .wishlist) }
            case .some(.wishlist):
                pillButton("Mark as owned", systemImage: "checkmark.circle") { save(as: .owned) }
                pillButton("Remove", systemImage: "trash") { remove() }
            case .some(.owned):
                pillButton("Remove", systemImage: "trash") { remove() }
            }
        }
    }

    private func pillButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.custom(AppFont.body, size: 14)).bold()
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity)
                .background(Color.customSoftPink)
                .foregroundColor(.customDarkBlue)
                .cornerRadius(20)
        }
        .buttonStyle(.plain)
    }

    private var trackListing: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Track Listings")
                .font(.custom(AppFont.body, size: 17)).bold()
                .frame(maxWidth: .infinity)
                .padding(.bottom, 4)

            if isLoading {
                ProgressView()
                    .tint(.customSoftPink)
                    .frame(maxWidth: .infinity)
            } else if let errorMessage {
                Text(errorMessage)
                    .font(.custom(AppFont.body, size: 14))
                    .foregroundColor(.customMutedGrey)
            } else if displayTracks.isEmpty {
                Text("No track listing available.")
                    .font(.custom(AppFont.body, size: 14))
                    .foregroundColor(.customMutedGrey)
            } else {
                ForEach(Array(displayTracks.enumerated()), id: \.offset) { _, track in
                    HStack(alignment: .top) {
                        Text(track.position)
                            .frame(width: 36, alignment: .leading)
                            .foregroundColor(.customMutedGrey)
                        Text(track.title)
                        Spacer(minLength: 0)
                    }
                    .font(.custom(AppFont.body, size: 15))
                }
            }
        }
        .foregroundColor(.white)
        .padding(20)
        .background(Color.customSlateBlue.opacity(0.35))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    // MARK: Actions

    private func loadTracksIfNeeded() async {
        guard displayTracks.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        do {
            let list = try await provider.tracks(for: summary.id)
            fetchedTracks = list
            // Album was saved before its tracks arrived: attach them now.
            if let album = savedAlbum, album.tracks.isEmpty {
                insertTracks(list, into: album)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func insertTracks(_ list: [TrackInfo], into album: Album) {
        for item in list {
            let track = Track(position: item.position, title: item.title)
            context.insert(track)
            track.album = album
        }
    }

    private func save(as status: RecordStatus) {
        if let existing = savedAlbum {
            existing.status = status
        } else {
            let album = Album(sourceID: summary.id,
                              title: summary.title,
                              artist: summary.artist,
                              year: summary.year,
                              coverURL: summary.coverURL,
                              status: status)
            context.insert(album)
            insertTracks(fetchedTracks, into: album)
        }
        finish()
    }

    private func remove() {
        if let album = savedAlbum { context.delete(album) }
        finish()
    }

    private func finish() {
        if let onFinished { onFinished() } else { dismiss() }
    }
}
