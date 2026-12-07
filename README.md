# Record-Collector
An iPhone app for keeping track of your vinyl record collection. Search for an album, see its cover and track listing, and file it under My Records (owned) or Wishlist. Everything is stored on your phone, so your collection works offline.  Built with SwiftUI and SwiftData. Album data and cover art come from the Spotify Web API.
# Record Collector

An iPhone app for keeping track of your vinyl record collection. Search for an album, see its cover and track listing, and file it under **My Records** (owned) or **Wishlist**. Everything is stored on your phone, so your collection works offline.

Built with SwiftUI and SwiftData. Album data and cover art come from the Spotify Web API.

## Features

- **Search** for albums by artist or album name, with cover art and release year. More results load as you scroll.
- **Album detail** with cover, year, status and a scrollable track listing.
- **My Records** and **Wishlist** as two tabs, each with a cover grid and a count ("78 records owned").
- **Mark as owned**, **Add to wishlist** or **Remove** from any album's detail screen. Marking a wishlist record as owned moves it across.
- **Saved on the device.** Records and tracks are stored locally with SwiftData, so saved albums open without a connection.
- Long-press a cover in the grid to remove a record.

## Requirements

| Need | Notes |
|---|---|
| Mac with Xcode | Use an Xcode version that supports the iOS version on your iPhone. If the phone is newer than Xcode, installs fail with a "developer disk image" error. |
| iOS 17 or later | Required by SwiftData. |
| Apple ID | A free Apple ID is enough to run on your own phone. |
| Spotify developer app | Free to create. In Development Mode the app owner needs an active **Spotify Premium** subscription. |

## Setup

1. **Clone the repo** and open `RecordCollector.xcodeproj` in Xcode.
2. **Create a Spotify app** at [developer.spotify.com/dashboard](https://developer.spotify.com/dashboard). Choose **Web API**. A redirect URI is required by the form (for example `http://127.0.0.1:8888/callback`), but this app does not use it. Copy the **Client ID** and **Client Secret** from the app's Settings.
3. **Add your keys.** Copy the template and fill it in:
   ```bash
   cp RecordCollector/Services/Secrets.swift.example RecordCollector/Services/Secrets.swift
   ```
   Then open `Secrets.swift` and paste your Client ID and Client Secret. This file is listed in `.gitignore`, so your keys are never committed. If Xcode reports `Secrets.swift` as missing, add the copied file to the RecordCollector target.
4. **Fonts.** The app uses Borel, Montserrat and Cedarville Cursive. Make sure the font files are in the project, ticked for the RecordCollector target, and listed under **Fonts provided by application** in the target's Info tab. The code needs each font's PostScript name. To print the installed names, uncomment `AppFont.printInstalled()` in `RecordCollectorApp.swift`, run once, copy the names from the Xcode console into `Theme/AppFont.swift`, then comment it out again.
5. **Signing.** In **Signing & Capabilities**, tick *Automatically manage signing*, choose your Team, and set a unique Bundle Identifier (for example `com.yourname.RecordCollector`).
6. **Run.** Pick the simulator or your iPhone and press **Cmd + R**.

### Running on your iPhone

1. Connect the phone with a cable, unlock it and tap **Trust**.
2. Turn on **Developer Mode** (Settings > Privacy & Security).
3. Select the phone as the run destination and press **Cmd + R**.
4. If the app will not open, go to Settings > General > VPN & Device Management and trust your developer profile.

With a free Apple ID the install expires after 7 days. Run it again from Xcode to renew it. Your records are kept as long as you do not delete the app or change its Bundle Identifier. The paid Apple Developer Program removes the 7-day limit.

## How it works

```
SwiftUI views ─▶ AlbumProvider (protocol) ─▶ SpotifyProvider ─▶ Spotify Web API
      │
      └────────▶ SwiftData (Album, Track) on the device
```

The screens only talk to the `AlbumProvider` protocol, so another data source (for example MusicBrainz) can be added without changing the UI. `AppServices.swift` chooses which provider the app uses.

Spotify access uses the **Client Credentials** flow: the app exchanges the Client ID and Secret for a short-lived token and caches it, with no user login. Search results come 10 at a time (the Development Mode maximum), and the next page loads as you scroll.

### Project structure

```
RecordCollector/
├── RecordCollectorApp.swift     App entry point, SwiftData container
├── ContentView.swift            Splash, welcome, then the main tabs
├── Models/
│   └── Album.swift              Album and Track (SwiftData), AlbumSummary
├── Services/
│   ├── AlbumProvider.swift      Provider protocol, search scope, errors
│   ├── SpotifyProvider.swift    Spotify auth, search, track listing
│   ├── AppServices.swift        Chooses the data source
│   ├── Secrets.swift            Your keys (git-ignored, you create it)
│   └── Secrets.swift.example    Template for the file above
├── Theme/
│   ├── Colors.swift             Colour palette
│   └── AppFont.swift            Font names
└── Views/
    ├── MyRecordsView.swift      Tabs, cover grid, cover image view
    ├── AlbumSearchView.swift    Search with paging
    └── AlbumDetailView.swift    Album detail and track listing
```

### Palette

| Name | Hex |
|---|---|
| Dark blue | `#0D1F2D` |
| Soft pink | `#FAE1DF` |
| Beige | `#E4C3AD` |
| Muted grey | `#9EA3B0` |
| Slate blue | `#546A7B` |

## Known limitations

- **Streaming catalogue, not a vinyl database.** Spotify does not know about vinyl pressings or sides, so tracks are numbered 1, 2, 3 (or 1.1, 2.1 on multi-disc albums), not A1 / B1. Vinyl-only releases and some independent labels may be missing.
- **Spotify Development Mode limits.** The app owner needs Premium, search returns 10 results per request, and each Spotify app is limited to a handful of authorized users. If the Premium subscription lapses, search stops working, but saved records still open.
- **No sync.** Each device has its own collection. Deleting the app deletes its records.
- **Keys live inside the app.** That is fine for a personal build. Do not distribute a build that contains your Spotify Client Secret; put the keys behind a small server first.

## Ideas for later

- Export and import the collection as a file, as a backup
- Manual add for records Spotify does not have
- A second data source such as MusicBrainz
- Sort and filter, recent searches, a slide-out menu as in the original design
- iCloud sync

## Credits and disclaimer

Album data and artwork are provided by Spotify. This project is not affiliated with or endorsed by Spotify. Please read the [Spotify Developer Terms](https://developer.spotify.com/terms) and [Developer Policy](https://developer.spotify.com/policy) before sharing or publishing an app built on their API. Fonts are subject to their own licences.

## Licence

Released under the MIT Licence. See [LICENSE](LICENSE).
