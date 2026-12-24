import SwiftUI
#if os(iOS)
import PhotosUI
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct MyView: View {
    @AppStorage("localProfile.name") private var localName = "本地账号"
    @AppStorage("localProfile.signature") private var localSignature = ""
    @AppStorage("localProfile.avatarPhoto") private var localAvatarPhoto = Data()
    @AppStorage("localProfile.pageArtworkData") private var pageArtworkData = Data()
    @AppStorage("localProfile.pageArtworkEnabled") private var pageArtworkEnabled = false
    @AppStorage(Theme.pageBackgroundEnabledKey) private var pageBackgroundEnabled = false
    @AppStorage(Theme.pageBackgroundColorHexKey) private var pageBackgroundColorHex = "EC4949"
    @ObservedObject private var accounts = MusicAccountManager.shared
    @ObservedObject private var aggregate = AggregateMode.shared
    @Environment(\.openDestination) private var openDestination
    @Environment(\.openLogin) private var openLogin
    @State private var showsProfileEditor = false
    private var phoneLayout = PhonePageLayout()

    var body: some View {
        ScenePreservingScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.section) {
                AppTabRootTitleHeader(pageGapBelow: Theme.Spacing.section + Theme.Spacing.component)
                if pageArtworkEnabled, let artwork = pageArtwork {
                    artworkHeader(artwork)
                        .padding(.horizontal, -phoneLayout.contentInset)
                }
                profileCard
                accountCard
                actions
                PlayerClearanceSpacer()
            }
            .padding(.horizontal, phoneLayout.contentInset)
            .pageHeaderTopPadding(0)
            .appTabRootTitleLift()
        }
        .appTabRootNavigationTitle(String(localized: "我的"))
        .sheet(isPresented: $showsProfileEditor) {
            LocalProfileEditor(
                name: $localName,
                signature: $localSignature,
                avatarPhoto: $localAvatarPhoto,
                pageArtworkData: $pageArtworkData,
                pageArtworkEnabled: $pageArtworkEnabled,
                pageBackgroundEnabled: $pageBackgroundEnabled,
                pageBackgroundColorHex: $pageBackgroundColorHex
            )
        }
        .task { await accounts.refreshMemberships() }
    }

    private var profileCard: some View {
        Button { showsProfileEditor = true } label: {
            HStack(spacing: Theme.Spacing.component) {
                LocalProfileAvatar(data: localAvatarPhoto, size: 64)
                VStack(alignment: .leading, spacing: Theme.Spacing.tight) {
                    Text(localName.isEmpty ? "本地账号" : localName)
                        .font(Theme.Typography.detailTitle)
                        .foregroundStyle(.primary)
                    Text(localSignature.isEmpty ? "添加个性签名" : localSignature)
                        .font(Theme.Typography.secondary)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Spacing.component)
            .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous))
        }
        .buttonStyle(.plain)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous))
        .accessibilityIdentifier("localProfileCard")
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.control) {
            HStack {
                Text("已登录的平台")
                    .font(Theme.Typography.sectionTitle)
                Spacer()
                Button("管理") { openDestination(.sidebar(.settings)) }
                    .font(Theme.Typography.secondary.weight(.medium))
            }

            if accounts.accounts.isEmpty {
                Text("尚未登录音乐平台账号")
                    .font(Theme.Typography.secondary)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Theme.Spacing.small)
            } else {
                ForEach(accounts.accounts, id: \.id) { item in
                    Button { toggle(item) } label: {
                        SwitcherCard(
                            identity: AccountCardIdentity(item),
                            isOn: aggregate.isUsing(item)
                        )
                    }
                    .buttonStyle(SwitcherCardButtonStyle())
                    .disabled(accounts.isSwitching)
                }
            }
        }
        .padding(Theme.Spacing.component)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous))
    }

    private var actions: some View {
        VStack(spacing: 0) {
            actionRow("我的收藏", icon: "star", destination: .collections)
            Divider().padding(.leading, 48)
            actionRow("最近播放", icon: "clock", destination: .recents)
            Divider().padding(.leading, 48)
            actionRow("下载", icon: "arrow.down.circle", destination: .downloaded)
            Divider().padding(.leading, 48)
            actionRow("下载任务", icon: "arrow.down.circle.dashed", destination: .downloadTasks)
            Divider().padding(.leading, 48)
            actionRow("云盘", icon: "icloud", destination: .cloud, requiresLogin: true)
            Divider().padding(.leading, 48)
            actionRow("设置", icon: "gearshape", destination: .sidebar(.settings))
        }
        .padding(.horizontal, Theme.Spacing.component)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous))
    }

    private func actionRow(
        _ title: LocalizedStringKey,
        icon: String,
        destination: Destination,
        requiresLogin: Bool = false
    ) -> some View {
        Button {
            if requiresLogin && !AccountStore.shared.hasAuthCookie {
                openLogin()
            } else {
                openDestination(destination)
            }
        } label: {
            Label(title, systemImage: icon)
                .font(Theme.Typography.body)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggle(_ item: MusicAccount) {
        Task {
            do {
                try await aggregate.toggle(item)
            } catch {
                ToastCenter.shared.show(error.localizedDescription)
            }
        }
    }

    private var pageArtwork: (image: Image, aspectRatio: CGFloat)? {
        guard let image = PlatformImage(data: pageArtworkData),
              image.size.width > 0, image.size.height > 0 else { return nil }
        #if os(iOS)
        return (Image(uiImage: image), image.size.width / image.size.height)
        #elseif os(macOS)
        return (Image(nsImage: image), image.size.width / image.size.height)
        #else
        return nil
        #endif
    }

    private func artworkHeader(_ artwork: (image: Image, aspectRatio: CGFloat)) -> some View {
        GeometryReader { proxy in
            artwork.image
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.width / artwork.aspectRatio)
                .clipped()
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: 0.72),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
        }
        .aspectRatio(artwork.aspectRatio, contentMode: .fit)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct LocalProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var name: String
    @Binding var signature: String
    @Binding var avatarPhoto: Data
    @Binding var pageArtworkData: Data
    @Binding var pageArtworkEnabled: Bool
    @Binding var pageBackgroundEnabled: Bool
    @Binding var pageBackgroundColorHex: String
    #if os(iOS)
    @State private var selectedAvatar: PhotosPickerItem?
    @State private var selectedArtwork: PhotosPickerItem?
    #endif

    var body: some View {
        NavigationStack {
            Form {
                Section("本地账号") {
                    TextField("名称", text: $name)
                    TextField("个性签名", text: $signature, axis: .vertical)
                        .lineLimit(2...4)
                }
                #if os(iOS)
                Section("头像") {
                    LocalProfileAvatar(data: avatarPhoto, size: 72)
                        .frame(maxWidth: .infinity)
                    PhotosPicker(selection: $selectedAvatar, matching: .images) {
                        Label("从相册选择头像", systemImage: "photo")
                    }
                    .onChange(of: selectedAvatar) { item in
                        guard let item else { return }
                        Task { await importAvatar(item) }
                    }
                    if !avatarPhoto.isEmpty {
                        Button("移除头像", role: .destructive) { avatarPhoto = Data() }
                    }
                }
                Section("页面照片与流体背景") {
                    Toggle("显示页面照片背景", isOn: $pageArtworkEnabled)
                        .disabled(pageArtworkData.isEmpty)
                        .onChange(of: pageArtworkEnabled) { enabled in
                            pageBackgroundEnabled = enabled
                        }
                    PhotosPicker(selection: $selectedArtwork, matching: .images) {
                        Label(pageArtworkData.isEmpty ? "选择页面照片" : "更换页面照片", systemImage: "photo")
                    }
                    .onChange(of: selectedArtwork) { item in
                        guard let item else { return }
                        Task { await importArtwork(item) }
                    }
                    if !pageArtworkData.isEmpty {
                        Button("移除页面照片", systemImage: "trash", role: .destructive) {
                            pageArtworkEnabled = false
                            pageArtworkData = Data()
                            pageBackgroundEnabled = false
                            pageBackgroundColorHex = "EC4949"
                        }
                    }
                }
                #endif
            }
            .navigationTitle("编辑本地账号")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    #if os(iOS)
    @MainActor
    private func importAvatar(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                ToastCenter.shared.show("无法读取所选头像")
                return
            }
            avatarPhoto = image.jpegData(compressionQuality: 0.82) ?? data
            selectedAvatar = nil
        } catch {
            ToastCenter.shared.show("导入头像失败：\(error.localizedDescription)")
        }
    }

    @MainActor
    private func importArtwork(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let optimized = optimizedArtwork(image) else {
                ToastCenter.shared.show("无法读取所选页面照片")
                return
            }
            pageArtworkData = optimized
            pageBackgroundColorHex = Self.hex(from: ArtworkPalette.extract(
                from: image,
                cacheKey: "local-profile-page-\(UUID().uuidString)"
            ).primary)
            pageArtworkEnabled = true
            pageBackgroundEnabled = true
            selectedArtwork = nil
        } catch {
            ToastCenter.shared.show("导入页面照片失败：\(error.localizedDescription)")
        }
    }

    private func optimizedArtwork(_ image: UIImage) -> Data? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = min(1, 1800 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
            .jpegData(compressionQuality: 0.88)
    }

    private static func hex(from color: Color) -> String {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        guard UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: nil) else { return "EC4949" }
        return String(
            format: "%02X%02X%02X",
            Int((red * 255).rounded()),
            Int((green * 255).rounded()),
            Int((blue * 255).rounded())
        )
    }
    #endif
}

private struct LocalProfileAvatar: View {
    let data: Data
    let size: CGFloat

    var body: some View {
        Group {
            #if os(iOS)
            if let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                fallback
            }
            #elseif os(macOS)
            if let image = NSImage(data: data) {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                fallback
            }
            #else
            fallback
            #endif
        }
        .frame(width: size, height: size)
        .background(Theme.accent.opacity(0.12), in: Circle())
        .clipShape(Circle())
    }

    private var fallback: some View {
        Image(systemName: "person.crop.circle.fill")
            .font(.system(size: size * 0.7))
            .foregroundStyle(Theme.accent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
