import SwiftUI

struct PlatformExploreView: View {
    @ObservedObject private var aggregate = AggregateMode.shared
    private var phoneLayout = PhonePageLayout()

    private var providers: [MusicProvider] {
        aggregate.browsingProviders
    }

    var body: some View {
        ScenePreservingScrollView {
            LazyVStack(alignment: .leading, spacing: HomeLayout.sectionSpacing) {
                AppTabRootTitleHeader(pageGapBelow: HomeLayout.sectionSpacing + 8)
                ForEach(providers) { provider in
                    providerSection(provider)
                }
                if providers.isEmpty {
                    EmptyStateView(
                        icon: "safari",
                        title: "没有可探索的平台",
                        subtitle: "启用平台后，这里会按平台展示推荐歌单和排行榜"
                    )
                    .frame(maxWidth: .infinity, minHeight: 280)
                }
                PlayerClearanceSpacer()
            }
            .padding(.horizontal, phoneLayout.contentInset)
            .pageHeaderTopPadding(phoneLayout.contentInset)
            .appTabRootTitleLift(pageTopPadding: phoneLayout.contentInset)
        }
        .appTabRootNavigationTitle(String(localized: "探索"))
    }

    private func providerSection(_ provider: MusicProvider) -> some View {
        let playlistSlots = provider.homeDiscoverySlots.filter {
            !provider.showsSongRows($0) && $0 != .radios
        }
        let firstSlot = playlistSlots.first
        let recommendationTitle: String = firstSlot.map { provider.homeTitle(for: $0) } ?? String(localized: "推荐歌单")
        let recommendationDestination: Destination
        if let firstSlot {
            recommendationDestination = Destination.aggregate(AggregatePage.discovery(provider, firstSlot))
        } else {
            recommendationDestination = Destination.platformPlaylists(provider)
        }

        return VStack(alignment: .leading, spacing: Theme.Spacing.control) {
            HStack {
                PlatformMark(provider: provider, size: 22)
                Text(provider.name)
                    .font(Theme.Typography.sectionTitle)
                    .lineLimit(1)
                Spacer()
            }
            HStack(spacing: Theme.Spacing.control) {
                browseCard(recommendationTitle, icon: "sparkles", destination: recommendationDestination)
                browseCard("其他歌单", icon: "music.note.list", destination: .platformPlaylists(provider))
                browseCard("排行榜", icon: "chart.bar", destination: .providerToplists(provider))
            }
        }
        .padding(Theme.Spacing.component)
        .foregroundStyle(.white)
        .background {
            GeometryReader { proxy in
                MusicAccountCardBackground(style: .flowing(provider), size: proxy.size)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                .strokeBorder(.white.opacity(0.24), lineWidth: 0.5)
        }
        .accessibilityIdentifier("explore-provider-\(provider.rawValue)")
    }

    private func browseCard(
        _ title: String,
        icon: String,
        destination: Destination
    ) -> some View {
        NavigationLink(value: destination) {
            VStack(alignment: .leading, spacing: Theme.Spacing.control) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(Theme.Typography.secondary.weight(.medium))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
            .padding(.horizontal, Theme.Spacing.component)
            .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 12))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
