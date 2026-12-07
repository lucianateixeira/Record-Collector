import SwiftUI
import SwiftData

/// Two tabs side by side at the bottom: My Records (owned) and Wishlist.
struct MyRecordsView: View {
    var body: some View {
        TabView {
            RecordsTab(status: .owned)
                .tabItem { Label("My Records", systemImage: "music.note.list") }

            RecordsTab(status: .wishlist)
                .tabItem { Label("Wishlist", systemImage: "heart") }
        }
        .tint(.customSoftPink)
        .toolbarBackground(Color.customDarkBlue, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
    }
}

/// One tab: its own navigation bar, grid of records, and + button.
struct RecordsTab: View {
    let status: RecordStatus
    @State private var isShowingSearch = false

    private var title: String { status == .owned ? "my records" : "wishlist" }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.customDarkBlue.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Title in the same font as the "get started" button
                    Text(title)
                        .font(.custom(AppFont.body, size: 28, relativeTo: .title))
                        .foregroundColor(.customSoftPink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.top, 4)

                    RecordGrid(status: status)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Color.customDarkBlue, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { isShowingSearch = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.customSoftPink)
                    }
                }
            }
            .navigationDestination(for: AlbumSummary.self) { summary in
                AlbumDetailView(summary: summary)
            }
            .sheet(isPresented: $isShowingSearch) {
                AlbumSearchView()
            }
        }
    }
}

// MARK: - Grid of records for one status (owned or wishlist)
struct RecordGrid: View {
    @Environment(\.modelContext) private var context
    @Query private var records: [Album]
    private let status: RecordStatus

    private let gridColumns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    init(status: RecordStatus) {
        self.status = status
        let raw = status.rawValue
        _records = Query(filter: #Predicate<Album> { $0.statusRaw == raw },
                         sort: \Album.dateAdded, order: .reverse)
    }

    private var countText: String {
        let n = records.count
        let noun = n == 1 ? "record" : "records"
        return status == .owned ? "\(n) \(noun) owned" : "\(n) \(noun) on the wishlist"
    }

    var body: some View {
        if records.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: status == .owned ? "music.note.list" : "heart")
                    .font(.system(size: 50))
                    .foregroundColor(.customMutedGrey)
                Text(status == .owned ? "No records in your crate yet." : "Your wishlist is empty.")
                    .font(.custom(AppFont.body, size: 16))
                    .foregroundColor(.customSoftPink)
            }
        } else {
            ScrollView {
                Text(countText)
                    .font(.custom(AppFont.body, size: 14))
                    .foregroundColor(.customMutedGrey)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                LazyVGrid(columns: gridColumns, spacing: 24) {
                    ForEach(records) { record in
                        NavigationLink(value: record.summary) {
                            cell(for: record)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Remove", role: .destructive) {
                                context.delete(record)
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
    }

    private func cell(for record: Album) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            CoverImage(urlString: record.coverURL)
                .aspectRatio(1.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 2) {
                Text(record.title)
                    .font(.custom(AppFont.body, size: 16)).bold()
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(record.artist)
                    .font(.custom(AppFont.body, size: 14))
                    .foregroundColor(.customMutedGrey)
                    .lineLimit(1)
            }
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - Reusable cover art
struct CoverImage: View {
    let urlString: String

    var body: some View {
        AsyncImage(url: URL(string: urlString)) { phase in
            switch phase {
            case .empty:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                ZStack {
                    Color.customSlateBlue.opacity(0.3)
                    Image(systemName: "music.note")
                        .font(.title)
                        .foregroundColor(.customSoftPink.opacity(0.4))
                }
            @unknown default:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity)
        .background(Color.customSlateBlue.opacity(0.1))
    }
}
