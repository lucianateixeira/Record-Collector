import SwiftUI

struct AlbumSearchView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var searchQuery = ""
    @State private var results: [AlbumSummary] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    // Paging: Spotify returns 10 results per request, so we fetch the next page as you scroll.
    @State private var nextOffset = 0
    @State private var canLoadMore = false
    @State private var isLoadingMore = false

    private let provider: any AlbumProvider = AppServices.albumProvider

    private var trimmedQuery: String {
        searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.customDarkBlue.ignoresSafeArea()

                VStack(spacing: 16) {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.customMutedGrey)
                        TextField("Search artist or album...", text: $searchQuery)
                            .foregroundColor(.white)
                            .autocorrectionDisabled()
                    }
                    .padding(12)
                    .background(Color.customSlateBlue.opacity(0.4))
                    .cornerRadius(10)
                    .padding(.horizontal, 16)
                    .padding(.top, 16)

                    if isLoading {
                        ProgressView()
                            .tint(.customSoftPink)
                            .padding(.top, 40)
                        Spacer()
                    } else if let errorMessage {
                        message(errorMessage)
                    } else if results.isEmpty && trimmedQuery.count >= 2 {
                        message("No records found.")
                    } else {
                        List {
                            ForEach(results) { album in
                                NavigationLink(value: album) {
                                    HStack(spacing: 16) {
                                        CoverImage(urlString: album.coverURL)
                                            .frame(width: 50, height: 50)
                                            .clipShape(RoundedRectangle(cornerRadius: 6))

                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(album.title)
                                                .font(.custom(AppFont.body, size: 16)).bold()
                                                .foregroundColor(.white)
                                                .lineLimit(2)
                                            Text(subtitle(for: album))
                                                .font(.custom(AppFont.body, size: 14))
                                                .foregroundColor(.customMutedGrey)
                                        }
                                    }
                                }
                                .listRowBackground(Color.customDarkBlue)
                                .listRowSeparatorTint(Color.customSlateBlue.opacity(0.4))
                            }

                            // Reaching the bottom of the list loads the next page.
                            if canLoadMore {
                                HStack {
                                    Spacer()
                                    ProgressView().tint(.customSoftPink)
                                    Spacer()
                                }
                                .listRowBackground(Color.customDarkBlue)
                                .onAppear { Task { await loadMore() } }
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                    }
                }
            }
            .navigationTitle("Search Catalog")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.customSoftPink)
                }
            }
            .navigationDestination(for: AlbumSummary.self) { album in
                AlbumDetailView(summary: album, onFinished: { dismiss() })
            }
            // Re-runs whenever the text changes; the previous search is cancelled automatically.
            .task(id: searchQuery) { await runSearch() }
        }
    }

    private func message(_ text: String) -> some View {
        VStack {
            Spacer()
            Text(text)
                .font(.custom(AppFont.body, size: 14))
                .foregroundColor(.customMutedGrey)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Spacer()
        }
    }

    private func subtitle(for album: AlbumSummary) -> String {
        if let year = album.year { return "\(album.artist) · \(year)" }
        return album.artist
    }

    // MARK: Searching

    private func runSearch() async {
        let query = trimmedQuery
        guard query.count >= 2 else {
            results = []
            errorMessage = nil
            isLoading = false
            canLoadMore = false
            return
        }

        // Small pause so we don't search on every keystroke.
        try? await Task.sleep(for: .milliseconds(500))
        guard !Task.isCancelled else { return }

        isLoading = true
        errorMessage = nil
        canLoadMore = false
        do {
            let page = try await provider.search(query, scope: .any, offset: 0)
            guard !Task.isCancelled else { return }
            results = page.items
            nextOffset = page.items.count
            canLoadMore = page.hasMore
        } catch {
            guard !Task.isCancelled else { return }
            results = []
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func loadMore() async {
        guard canLoadMore, !isLoadingMore else { return }
        let query = trimmedQuery
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let page = try await provider.search(query, scope: .any, offset: nextOffset)
            // The text changed while we were loading: throw this page away.
            guard query == trimmedQuery else { return }

            nextOffset += page.items.count
            let known = Set(results.map(\.id))
            results.append(contentsOf: page.items.filter { !known.contains($0.id) })
            canLoadMore = page.hasMore && !page.items.isEmpty
        } catch {
            // Keep what we already have; just stop asking for more.
            canLoadMore = false
        }
    }
}
