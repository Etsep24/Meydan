import SwiftUI

@main
struct MeydanTurkiyeApp: App {
    @StateObject private var store = MeydanStore()

    var body: some Scene {
        WindowGroup {
            MeydanRootView()
                .environmentObject(store)
                .onOpenURL { url in
                    store.handleIncomingURL(url)
                }
        }
    }
}

struct MeydanRootView: View {
    @Environment(\.colorScheme) private var systemColorScheme
    @EnvironmentObject private var store: MeydanStore

    @State private var navPath: [AppRoute] = []
    @State private var showDrawer = false
    @State private var showComposer = false
    @State private var composerReplyTo: Post? = nil
    @State private var composerQuotePost: Post? = nil
    @State private var sharePostItem: Post? = nil

    private var activeIsDark: Bool {
        switch store.settings.themeMode {
        case .light: return false
        case .dark: return true
        case .system: return systemColorScheme == .dark
        }
    }

    private var palette: MeydanPalette {
        MeydanPalette(
            isDark: activeIsDark,
            accent: store.settings.accentColor.color,
            cornerRadius: store.settings.cornerStyle.cardRadius,
            fontScale: CGFloat(store.settings.fontScale)
        )
    }

    var body: some View {
        ZStack {
            Group {
                if store.isCheckingSession {
                    ZStack {
                        palette.background.ignoresSafeArea()
                        VStack(spacing: 14) {
                            MeydanLogo(size: 64, showBadgeBackground: true)
                            ProgressView()
                                .tint(palette.accent)
                        }
                    }
                } else if let currentUser = store.currentUser {
                    mainAuthenticatedShell(currentUser: currentUser)
                } else {
                    OnboardingFlowView()
                }
            }
            .environment(\.meydanPalette, palette)
            .preferredColorScheme(
                store.settings.themeMode == .system ? nil : (store.settings.themeMode == .dark ? .dark : .light)
            )

            if let expanded = store.expandedMediaPost, let currentUser = store.currentUser {
                ExpandedMediaViewerView(
                    initialPost: expanded,
                    currentUser: currentUser,
                    onClose: { store.expandedMediaPost = nil },
                    onOpenComments: { post in
                        store.expandedMediaPost = nil
                        navPath.append(.postDetail(postId: post.id))
                    },
                    onOpenProfile: { uid in
                        store.expandedMediaPost = nil
                        navPath.append(.profile(userId: uid))
                    }
                )
                .environment(\.meydanPalette, palette)
                .transition(.opacity)
                .zIndex(30)
            }

            if store.callState.status != .idle {
                CallOverlayView()
                    .environment(\.meydanPalette, palette)
                    .transition(.opacity)
                    .zIndex(40)
            }

            if let oauthReq = store.pendingOAuthRequest, let currentUser = store.currentUser {
                OAuthAuthorizeView(currentUser: currentUser, request: oauthReq)
                    .environment(\.meydanPalette, palette)
                    .zIndex(50)
            }

            if let toast = store.toastMessage, !toast.isEmpty {
                VStack {
                    Text(toast)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.86))
                        .clipShape(Capsule())
                        .shadow(radius: 8)
                        .padding(.top, 56)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(60)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: showDrawer)
        .animation(.easeInOut(duration: 0.2), value: store.toastMessage)
    }

    private func mainAuthenticatedShell(currentUser: UserProfile) -> some View {
        NavigationStack(path: $navPath) {
            ZStack(alignment: .bottom) {
                Group {
                    switch store.selectedTab {
                    case .home:
                        HomeView(
                            currentUser: currentUser,
                            onOpenDrawer: { showDrawer = true },
                            onNavigate: { navPath.append($0) },
                            onReply: openReply,
                            onRepost: { store.activePostForSheet = $0 },
                            onShare: { sharePostItem = $0 }
                        )
                    case .explore:
                        ExploreView(
                            currentUser: currentUser,
                            onOpenDrawer: { showDrawer = true },
                            onNavigate: { navPath.append($0) },
                            onReply: openReply,
                            onRepost: { store.activePostForSheet = $0 },
                            onShare: { sharePostItem = $0 }
                        )
                    case .communities:
                        CommunitiesView(
                            currentUser: currentUser,
                            onOpenDrawer: { showDrawer = true },
                            onNavigate: { navPath.append($0) }
                        )
                    case .notifications:
                        NotificationsView(
                            currentUser: currentUser,
                            onOpenDrawer: { showDrawer = true },
                            onNavigate: { navPath.append($0) }
                        )
                    case .chat:
                        ChatInboxView(
                            currentUser: currentUser,
                            onOpenDrawer: { showDrawer = true },
                            onOpenChat: { cid, pid in navPath.append(.chatDetail(conversationId: cid, peerId: pid)) },
                            onOpenSettings: { navPath.append(.settingsChat) }
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if store.selectedTab != .chat {
                    HStack {
                        Spacer()
                        Button {
                            composerReplyTo = nil
                            composerQuotePost = nil
                            showComposer = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 56, height: 56)
                                .background(palette.accent)
                                .clipShape(Circle())
                                .shadow(color: palette.accent.opacity(0.35), radius: 10, y: 4)
                        }
                        .padding(.trailing, 18)
                        .padding(.bottom, 76)
                    }
                }

                FloatingBottomBar(
                    selectedTab: $store.selectedTab,
                    unreadNotificationsCount: store.unreadNotificationsCount,
                    settings: store.settings
                )

                if showDrawer {
                    ZStack(alignment: .leading) {
                        Color.black.opacity(0.38)
                            .ignoresSafeArea()
                            .onTapGesture { showDrawer = false }

                        SideDrawerView(
                            currentUser: currentUser,
                            onClose: { showDrawer = false },
                            onSelectDestination: { dest in
                                switch dest {
                                case .profile: navPath.append(.profile(userId: currentUser.id))
                                case .adminPanel: navPath.append(.adminPanel)
                                case .communities: store.selectedTab = .communities
                                case .bookmarks: navPath.append(.bookmarks)
                                case .lists: navPath.append(.lists)
                                case .creatorStudio: navPath.append(.creatorStudio)
                                case .settings: navPath.append(.settingsMain)
                                case .helpCenter: navPath.append(.helpCenter)
                                }
                            }
                        )
                    }
                    .transition(.opacity)
                    .zIndex(20)
                }
            }
            .navigationDestination(for: AppRoute.self) { route in
                destinationView(for: route, currentUser: currentUser)
            }
        }
        .sheet(isPresented: $showComposer) {
            ComposerView(currentUser: currentUser, replyTo: composerReplyTo, quotedPost: composerQuotePost)
                .environment(\.meydanPalette, palette)
        }
        .confirmationDialog(
            "Yeniden Paylaş",
            isPresented: Binding(
                get: { store.activePostForSheet != nil },
                set: { if !$0 { store.activePostForSheet = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let post = store.activePostForSheet {
                Button(post.isReposted ? "Yeniden paylaşımı geri al" : "Yeniden paylaş") {
                    Task { await store.toggleRepost(post) }
                    store.activePostForSheet = nil
                }
                Button("Alıntıla") {
                    composerReplyTo = nil
                    composerQuotePost = post
                    store.activePostForSheet = nil
                    showComposer = true
                }
                Button("İptal", role: .cancel) { store.activePostForSheet = nil }
            }
        }
        .sheet(item: $sharePostItem) { post in
            ShareSheet(items: ["\(post.authorName) (@\(post.authorUsername)): \(post.content)"])
        }
    }

    private func openReply(_ post: Post) {
        composerQuotePost = nil
        composerReplyTo = post
        showComposer = true
    }

    @ViewBuilder
    private func destinationView(for route: AppRoute, currentUser: UserProfile) -> some View {
        switch route {
        case .profile(let userId):
            ProfileView(
                userId: userId,
                currentUser: currentUser,
                onBack: { navPath.removeLast() },
                onNavigate: { navPath.append($0) },
                onReply: openReply,
                onRepost: { store.activePostForSheet = $0 },
                onShare: { sharePostItem = $0 }
            )
        case .editProfile:
            EditProfileView(currentUser: currentUser, onBack: { navPath.removeLast() })
        case .chatDetail(let cid, let pid):
            ChatDetailView(
                conversationId: cid,
                peerId: pid,
                onBack: { navPath.removeLast() },
                onOpenProfile: { uid in navPath.append(.profile(userId: uid)) }
            )
        case .postDetail(let postId):
            PostCommentsView(
                postId: postId,
                currentUser: currentUser,
                onBack: { navPath.removeLast() },
                onOpenProfile: { uid in navPath.append(.profile(userId: uid)) },
                onOpenPost: { pid in navPath.append(.postDetail(postId: pid)) }
            )
        case .findFriends:
            FindFriendsView(currentUser: currentUser, onBack: { navPath.removeLast() }, onOpenProfile: { uid in navPath.append(.profile(userId: uid)) })
        case .bookmarks:
            BookmarksView(
                currentUser: currentUser,
                onBack: { navPath.removeLast() },
                onNavigate: { navPath.append($0) },
                onReply: openReply,
                onRepost: { store.activePostForSheet = $0 },
                onShare: { sharePostItem = $0 }
            )
        case .lists:
            ListsView(onBack: { navPath.removeLast() })
        case .adminPanel:
            AdminPanelView(currentUser: currentUser, onBack: { navPath.removeLast() }, onOpenProfile: { uid in navPath.append(.profile(userId: uid)) })
        case .creatorStudio:
            CreatorStudioView(currentUser: currentUser, onBack: { navPath.removeLast() })
        case .helpCenter:
            HelpCenterView(onBack: { navPath.removeLast() })
        case .settingsMain:
            SettingsMainView(currentUser: currentUser, onBack: { navPath.removeLast() }, onNavigate: { navPath.append($0) })
        case .settingsAccount:
            AccountSettingsView(currentUser: currentUser, onBack: { navPath.removeLast() }, onDeactivate: { navPath.append(.settingsDeactivate) })
        case .settingsDeactivate:
            DeactivateSettingsView(currentUser: currentUser, onBack: { navPath.removeLast() })
        case .settingsSecurity:
            SecuritySettingsView(onBack: { navPath.removeLast() })
        case .settingsAppearance:
            AppearanceSettingsView(onBack: { navPath.removeLast() })
        case .settingsAccessibility:
            AccessibilitySettingsView(onBack: { navPath.removeLast() })
        case .settingsNotifications:
            NotificationsSettingsView(onBack: { navPath.removeLast() })
        case .settingsChat:
            ChatSettingsView(onBack: { navPath.removeLast() })
        case .settingsExplore:
            ExploreSettingsView(onBack: { navPath.removeLast() })
        case .settingsLanguages:
            LanguagesSettingsView(onBack: { navPath.removeLast() })
        case .settingsDeveloperApi:
            DeveloperPortalView(onBack: { navPath.removeLast() })
        case .settingsStorage:
            StorageSettingsView(onBack: { navPath.removeLast() })
        }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
