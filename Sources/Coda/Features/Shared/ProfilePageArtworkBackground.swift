import SwiftUI

struct ProfilePageArtworkBackground: View {
    @AppStorage("localProfile.pageArtworkData") private var artworkData = Data()
    @AppStorage("localProfile.pageArtworkEnabled") private var isEnabled = false

    var body: some View {
        if isEnabled, let artwork = PlatformImage(data: artworkData), !artworkData.isEmpty {
            NowPlayingFluidBackground(
                artwork: artwork,
                artworkKey: "local-profile-page:\(artworkData.hashValue)",
                colors: ArtworkPalette.extract(from: artwork, cacheKey: "local-profile-page"),
                playing: true
            )
            .opacity(0.34)
        } else {
            Color.clear
                .ignoresSafeArea()
                .accessibilityHidden(true)
        }
    }
}
