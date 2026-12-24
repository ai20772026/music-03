import SwiftUI
#if os(iOS)
import PhotosUI
import UIKit
#endif

struct MyView: View {
    @Environment(\.openDestination) private var openDestination
    @Environment(\.openLogin) private var openLogin
    @EnvironmentObject private var account: AccountStore
    @AppStorage("localProfile.name") private var localName = ""
    @AppStorage("localProfile.signature") private var localSignature = ""
    @AppStorage("localProfile.avatarPhoto") private var avatarData = Data()
    @AppStorage("localProfile.pageArtworkData") private var pageArtworkData = Data()
    @AppStorage("localProfile.pageArtworkEnabled") private var pageArtworkEnabled = false
    @State private var showsProfileEditor = false
    private var phoneLayout = PhonePageLayout()

    var body: some View {
        ScenePreservingScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.section) {
                if pageArtworkEnabled, let artwork = pageArtwork {
                    artwork.resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 190)
                        .clipped()
                        .mask(LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom))
                        .accessibilityHidden(true)
                }
                profileCard
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                          spacing: Theme.Spacing.control) {
                    accountShortcut
                    shortcut("设置", icon: "gearshape", destination: .settings(.general))
                    shortcut("我的收藏", icon: "star", destination: .collections)
                    shortcut("听歌报告", icon: "chart.pie", destination: .listeningReport)
                    shortcut("最近播放", icon: "clock", destination: .recents)
                    shortcut("已下载", icon: "arrow.down", destination: .downloaded)
                }
                PlayerClearanceSpacer()
            }
            .padding(.horizontal, phoneLayout.contentInset)
            .padding(.top, Theme.Layout.contentInset)
        }
        .appTabRootNavigationTitle(String(localized: "我的"))
        .sheet(isPresented: $showsProfileEditor) {
            LocalProfileEditor(name: $localName, signature: $localSignature,
                               avatarData: $avatarData, pageArtworkData: $pageArtworkData,
                               pageArtworkEnabled: $pageArtworkEnabled)
        }
    }

    private var profileCard: some View {
        Button {
            showsProfileEditor = true
        } label: {
            HStack(spacing: Theme.Spacing.component) {
                avatar
                VStack(alignment: .leading, spacing: Theme.Spacing.tight) {
                    Text(localName.isEmpty ? account.provider.name : localName)
                        .font(Theme.Typography.detailTitle)
                        .lineLimit(1)
                    Text(localSignature.isEmpty
                         ? (account.hasAuthCookie ? "账号与播放统计" : "点击编辑个人资料")
                         : localSignature)
                        .font(Theme.Typography.secondary)
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
            }
            .foregroundStyle(.white)
            .padding(Theme.Spacing.component)
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
            .background {
                GeometryReader { proxy in
                    MusicAccountCardBackground(style: .flowing(account.provider), size: proxy.size)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("myProfileCard")
    }

    @ViewBuilder
    private var avatar: some View {
        if let image = PlatformImage(data: avatarData), !avatarData.isEmpty {
            Image(platformImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 56, height: 56)
                .clipShape(Circle())
        } else {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(.white.opacity(0.94))
        }
    }

    private var pageArtwork: Image? {
        guard let image = PlatformImage(data: pageArtworkData), !pageArtworkData.isEmpty else { return nil }
        return Image(platformImage: image)
    }

    private func shortcut(_ title: LocalizedStringKey, icon: String, destination: Destination) -> some View {
        Button {
            openDestination(destination)
        } label: {
            Label(title, systemImage: icon)
                .font(Theme.Typography.secondary)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                .padding(.horizontal, Theme.Spacing.component)
                .background(.primary.opacity(0.045),
                            in: RoundedRectangle(cornerRadius: Theme.Radius.standard, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var accountShortcut: some View {
        Button {
            if account.hasAuthCookie {
                openDestination(.sidebar(.account))
            } else {
                openLogin()
            }
        } label: {
            Label("账号与平台", systemImage: "person.crop.circle")
                .font(Theme.Typography.secondary)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                .padding(.horizontal, Theme.Spacing.component)
                .background(.primary.opacity(0.045),
                            in: RoundedRectangle(cornerRadius: Theme.Radius.standard, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct LocalProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var name: String
    @Binding var signature: String
    @Binding var avatarData: Data
    @Binding var pageArtworkData: Data
    @Binding var pageArtworkEnabled: Bool
    #if os(iOS)
    @State private var selectedAvatar: PhotosPickerItem?
    @State private var selectedPageArtwork: PhotosPickerItem?
    #endif

    var body: some View {
        NavigationStack {
            Form {
                Section("个人资料") {
                    TextField("昵称", text: $name)
                    TextField("个性签名", text: $signature, axis: .vertical)
                    #if os(iOS)
                    PhotosPicker(selection: $selectedAvatar, matching: .images) {
                        Label("选择头像", systemImage: "person.crop.circle")
                    }
                    #endif
                }
                Section("页面照片") {
                    Toggle("显示流体动态背景", isOn: $pageArtworkEnabled)
                        .disabled(pageArtworkData.isEmpty)
                    #if os(iOS)
                    PhotosPicker(selection: $selectedPageArtwork, matching: .images) {
                        Label("选择背景照片", systemImage: "photo")
                    }
                    #endif
                    if !pageArtworkData.isEmpty {
                        Button("移除背景照片", role: .destructive) {
                            pageArtworkData = Data()
                            pageArtworkEnabled = false
                        }
                    }
                }
            }
            .navigationTitle("编辑个人资料")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            #if os(iOS)
            .task(id: selectedAvatar) { await importImage(selectedAvatar, maximumDimension: 512, isArtwork: false) }
            .task(id: selectedPageArtwork) { await importImage(selectedPageArtwork, maximumDimension: 1800, isArtwork: true) }
            #endif
        }
    }

    #if os(iOS)
    private func importImage(_ item: PhotosPickerItem?, maximumDimension: CGFloat, isArtwork: Bool) async {
        guard let item else { return }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let optimized = Self.optimizedImageData(image, maximumDimension: maximumDimension) else {
                throw ProfileImageError.invalidImage
            }
            if isArtwork {
                pageArtworkData = optimized
                pageArtworkEnabled = true
            } else {
                avatarData = optimized
            }
        } catch is CancellationError {
            return
        } catch {
            ToastCenter.shared.show("导入照片失败：\(error.localizedDescription)")
        }
    }

    private static func optimizedImageData(_ image: UIImage, maximumDimension: CGFloat) -> Data? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = min(1, maximumDimension / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.jpegData(withCompressionQuality: 0.84) { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    private enum ProfileImageError: LocalizedError {
        case invalidImage
        var errorDescription: String? { "无法读取所选照片" }
    }
    #endif
}
