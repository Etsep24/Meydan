import SwiftUI
import AVKit

struct ExpandedMediaViewerView: View {
    @EnvironmentObject private var store: MeydanStore

    let initialPost: Post
    let currentUser: UserProfile
    let onClose: () -> Void
    let onOpenComments: (Post) -> Void
    let onOpenProfile: (String) -> Void

    @State private var currentPostId: String? = nil

    private var mediaPosts: [Post] {
        let all = store.posts.filter { !($0.mediaUrl ?? "").isEmpty }
        if all.contains(where: { $0.id == initialPost.id }) {
            return all
        }
        return [initialPost] + all
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(mediaPosts) { post in
                        MediaReelPage(
                            post: post,
                            currentUser: currentUser,
                            isActive: (currentPostId ?? initialPost.id) == post.id,
                            onClose: onClose,
                            onOpenComments: { onOpenComments(post) },
                            onOpenProfile: { onOpenProfile(post.authorId) },
                            onLike: { Task { await store.toggleLike(post) } },
                            onRepost: { Task { await store.toggleRepost(post) } },
                            onBookmark: { Task { await store.toggleBookmark(post) } },
                            onFollow: { Task { await store.toggleFollow(post.authorId) } },
                            onDelete: { Task { await store.deletePost(post) } }
                        )
                        .containerRelativeFrame([.horizontal, .vertical])
                        .id(post.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $currentPostId)
            .ignoresSafeArea()
        }
        .onAppear {
            currentPostId = initialPost.id
        }
    }
}

private struct MediaReelPage: View {
    let post: Post
    let currentUser: UserProfile
    let isActive: Bool
    let onClose: () -> Void
    let onOpenComments: () -> Void
    let onOpenProfile: () -> Void
    let onLike: () -> Void
    let onRepost: () -> Void
    let onBookmark: () -> Void
    let onFollow: () -> Void
    let onDelete: () -> Void

    @State private var player: AVPlayer? = nil
    @State private var isPlaying = true
    @State private var isMuted = false
    @State private var speed: Float = 1.0
    @State private var zoomScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            Color.black

            if let urlStr = post.mediaUrl, let url = URL(string: urlStr) {
                if post.isVideo {
                    VideoPlayer(player: player)
                        .ignoresSafeArea()
                        .onTapGesture {
                            if isPlaying { player?.pause() } else { player?.play(); player?.rate = speed }
                            isPlaying.toggle()
                        }
                        .onAppear {
                            if player == nil {
                                let p = AVPlayer(url: url)
                                p.isMuted = isMuted
                                player = p
                            }
                            if isActive {
                                player?.play()
                                player?.rate = speed
                                isPlaying = true
                            }
                        }
                        .onChange(of: isActive) { _, active in
                            if active {
                                player?.play()
                                player?.rate = speed
                                isPlaying = true
                            } else {
                                player?.pause()
                                isPlaying = false
                            }
                        }
                        .onDisappear {
                            player?.pause()
                        }
                } else {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable()
                                .scaledToFit()
                                .scaleEffect(zoomScale)
                                .onTapGesture(count: 2) {
                                    withAnimation(.spring()) {
                                        zoomScale = zoomScale > 1.0 ? 1.0 : 2.2
                                    }
                                }
                        default:
                            ProgressView().tint(.white)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }

            VStack {
                HStack {
                    Button(action: onClose) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Circle())
                    }
                    Spacer()

                    Menu {
                        Button(action: onOpenComments) {
                            Label("Yorumları aç", systemImage: "bubble.right")
                        }
                        if post.authorId == currentUser.id || currentUser.isMeydanAdmin {
                            Button(role: .destructive, action: onDelete) {
                                Label("Gönderiyi sil", systemImage: "trash")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 52)

                Spacer()

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Button(action: onOpenProfile) {
                            HStack(spacing: 8) {
                                UserAvatar(name: post.authorName, avatarUrl: post.authorAvatarUrl, size: 38)
                                VStack(alignment: .leading, spacing: 1) {
                                    HStack(spacing: 4) {
                                        Text(post.authorName)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(.white)
                                        if post.authorVerified {
                                            VerifiedBadge(badgeColor: post.authorBadgeColor, size: 14)
                                        }
                                    }
                                    Text("@\(post.authorUsername)")
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(.white.opacity(0.75))
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        if post.authorId != currentUser.id {
                            Button(action: onFollow) {
                                Text("Takip et")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 14)
                                    .frame(height: 32)
                                    .background(.white)
                                    .clipShape(Capsule())
                            }
                        }
                    }

                    if !post.content.isEmpty {
                        Text(post.content)
                            .font(.system(size: 14.5))
                            .foregroundStyle(.white)
                            .lineLimit(3)
                    }

                    PostMusicBadge(post: post, darkOverlay: true)

                    HStack(spacing: 10) {
                        reelChip(icon: "bubble.right", label: "\(post.replyCount)", action: onOpenComments)
                        reelChip(icon: "arrow.2.squarepath", label: "\(post.repostCount)", active: post.isReposted, action: onRepost)
                        reelChip(icon: post.isLiked ? "heart.fill" : "heart", label: "\(post.likeCount)", active: post.isLiked, action: onLike)
                        reelChip(icon: post.isBookmarked ? "bookmark.fill" : "bookmark", label: "", active: post.isBookmarked, action: onBookmark)

                        Spacer()

                        if post.isVideo {
                            Button {
                                speed = (speed == 1.0) ? 1.5 : (speed == 1.5 ? 2.0 : 1.0)
                                if isPlaying { player?.rate = speed }
                            } label: {
                                Text("\(String(format: "%g", speed))x")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .frame(height: 32)
                                    .background(Color.black.opacity(0.5))
                                    .clipShape(Capsule())
                            }

                            Button {
                                isMuted.toggle()
                                player?.isMuted = isMuted
                            } label: {
                                Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white)
                                    .frame(width: 34, height: 34)
                                    .background(Color.black.opacity(0.5))
                                    .clipShape(Circle())
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 34)
                .background(
                    LinearGradient(
                        colors: [.clear, Color.black.opacity(0.75)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
    }

    private func reelChip(icon: String, label: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                if !label.isEmpty && label != "0" {
                    Text(label)
                        .font(.system(size: 12.5, weight: .semibold))
                }
            }
            .foregroundStyle(active ? MeydanColors.crimson : .white)
            .padding(.horizontal, 11)
            .frame(height: 34)
            .background(Color.black.opacity(0.45))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
