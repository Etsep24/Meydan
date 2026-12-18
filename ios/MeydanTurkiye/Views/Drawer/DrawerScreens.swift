import SwiftUI

struct BookmarksView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onBack: () -> Void
    let onNavigate: (AppRoute) -> Void
    let onReply: (Post) -> Void
    let onRepost: (Post) -> Void
    let onShare: (Post) -> Void

    var body: some View {
        let saved = store.posts.filter(\.isBookmarked)
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Yer İşaretleri", onBack: onBack)
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    if saved.isEmpty {
                        LiquidGlassCard {
                            VStack(spacing: 8) {
                                Image(systemName: "bookmark")
                                    .font(.system(size: 30))
                                    .foregroundStyle(palette.accent)
                                Text("Henüz kaydedilmiş gönderi yok")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(palette.textPrimary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(16)
                    } else {
                        ForEach(saved) { post in
                            PostCard(
                                post: post,
                                currentUser: currentUser,
                                showContext: true,
                                onAuthorTap: { uid in onNavigate(.profile(userId: uid)) },
                                onPostTap: { p in onNavigate(.postDetail(postId: p.id)) },
                                onReplyTap: onReply,
                                onRepostTap: onRepost,
                                onLikeTap: { p in Task { await store.toggleLike(p) } },
                                onBookmarkTap: { p in Task { await store.toggleBookmark(p) } },
                                onShareTap: onShare,
                                onMediaTap: { p in store.expandedMediaPost = p },
                                onDeleteTap: { p in Task { await store.deletePost(p) } },
                                onTogglePinTap: { p in Task { await store.adminTogglePin(p) } }
                            )
                        }
                    }
                }
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct ListsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let onBack: () -> Void
    @State private var showCreateSheet = false
    @State private var name = ""
    @State private var desc = ""
    @State private var isPrivate = false

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Listeler", onBack: onBack) {
                Button { showCreateSheet = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                        .frame(width: 36, height: 36)
                        .background(palette.secondarySurface)
                        .clipShape(Circle())
                }
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    if store.userLists.isEmpty {
                        LiquidGlassCard {
                            VStack(spacing: 10) {
                                Image(systemName: "list.bullet.rectangle")
                                    .font(.system(size: 30))
                                    .foregroundStyle(palette.accent)
                                Text("Henüz listen yok")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(palette.textPrimary)
                                LiquidCapsuleButton(title: "Yeni Liste Oluştur") { showCreateSheet = true }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(14)
                    } else {
                        ForEach(store.userLists) { list in
                            LiquidGlassCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            Text(list.name)
                                                .font(.system(size: 15.5, weight: .bold))
                                            if list.isPrivate {
                                                Image(systemName: "lock.fill")
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(palette.textSecondary)
                                            }
                                        }
                                        if !list.description.isEmpty {
                                            Text(list.description)
                                                .font(.system(size: 13))
                                                .foregroundStyle(palette.textSecondary)
                                        }
                                    }
                                    Spacer()
                                }
                            }
                            .padding(.horizontal, 14)
                        }
                    }
                }
                .padding(.top, 10)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showCreateSheet) {
            NavigationStack {
                Form {
                    TextField("Liste adı", text: $name)
                    TextField("Açıklama", text: $desc)
                    Toggle("Gizli liste", isOn: $isPrivate)
                }
                .navigationTitle("Liste Oluştur")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("İptal") { showCreateSheet = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Oluştur") {
                            guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            Task {
                                await store.createUserList(name: name, description: desc, isPrivate: isPrivate)
                                name = ""; desc = ""; showCreateSheet = false
                            }
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}

struct FindFriendsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onBack: () -> Void
    let onOpenProfile: (String) -> Void

    @State private var query = ""

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Kişi Bul", onBack: onBack)
            LiquidSearchBar(query: $query, placeholder: "İsim veya @kullaniciadi")
                .padding(.horizontal, 14)
                .padding(.vertical, 6)

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    let list = store.profiles.filter { p in
                        p.id != currentUser.id && (
                            query.isEmpty ||
                            p.displayName.localizedCaseInsensitiveContains(query) ||
                            p.username.localizedCaseInsensitiveContains(query)
                        )
                    }
                    ForEach(list) { user in
                        LiquidGlassCard(padding: 13) {
                            HStack(spacing: 12) {
                                Button { onOpenProfile(user.id) } label: {
                                    UserAvatar(name: user.displayName, avatarUrl: user.avatarUrl, size: 46)
                                }
                                .buttonStyle(.plain)

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 4) {
                                        Text(user.displayName)
                                            .font(.system(size: 15, weight: .bold))
                                        if user.isVerified {
                                            VerifiedBadge(badgeColor: user.badgeColor, size: 14)
                                        }
                                    }
                                    Text("@\(user.username)")
                                        .font(.system(size: 13))
                                        .foregroundStyle(palette.textSecondary)
                                }
                                Spacer()
                                Button {
                                    Task { await store.toggleFollow(user.id) }
                                } label: {
                                    Text(user.isFollowedByMe ? "Takip" : "Takip et")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(user.isFollowedByMe ? palette.textPrimary : .white)
                                        .padding(.horizontal, 14)
                                        .frame(height: 34)
                                        .background(user.isFollowedByMe ? palette.secondarySurface : palette.accent)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct CreatorStudioView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onBack: () -> Void

    var body: some View {
        let myPosts = store.posts.filter { $0.authorId == currentUser.id }
        let totalLikes = myPosts.reduce(0) { $0 + $1.likeCount }
        let totalViews = myPosts.reduce(0) { $0 + max(1, $1.viewCount) }

        VStack(spacing: 0) {
            LiquidBackTopBar(title: "İçerik Üretici Stüdyosu", onBack: onBack)
            ScrollView {
                VStack(spacing: 12) {
                    LiquidGlassCard(elevated: true) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Canlı Performans Özeti")
                                .font(.system(size: 16, weight: .bold))
                            HStack {
                                statCol("Gönderi", "\(myPosts.count)")
                                Spacer()
                                statCol("Beğeni", "\(totalLikes)")
                                Spacer()
                                statCol("Görüntüleme", "\(totalViews)")
                                Spacer()
                                statCol("Takipçi", "\(currentUser.followersCount)")
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .padding(.top, 12)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }

    private func statCol(_ title: String, _ val: String) -> some View {
        VStack(spacing: 2) {
            Text(val).font(.system(size: 18, weight: .bold)).foregroundStyle(palette.accent)
            Text(title).font(.system(size: 12)).foregroundStyle(palette.textSecondary)
        }
    }
}

struct HelpCenterView: View {
    @Environment(\.meydanPalette) private var palette
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Yardım Merkezi", onBack: onBack)
            ScrollView {
                VStack(spacing: 12) {
                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Meydan Türkiye Hakkında")
                                .font(.system(size: 16, weight: .bold))
                            Text("Meydan Türkiye; iOS ve Android cihazlar arasında anlık gönderi, sesli/görüntülü arama, medya paylaşımı ve geliştirici API'si sunan yeni nesil sosyal platformdur.")
                                .font(.system(size: 14))
                                .foregroundStyle(palette.textSecondary)
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .padding(.top, 12)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}
