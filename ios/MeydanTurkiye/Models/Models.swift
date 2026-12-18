import Foundation
import SwiftUI

enum ThemeMode: String, CaseIterable, Codable, Identifiable {
    case system = "SYSTEM"
    case light = "LIGHT"
    case dark = "DARK"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "Sistem"
        case .light: return "Açık"
        case .dark: return "Koyu"
        }
    }
}

enum AccentColorOption: String, CaseIterable, Codable, Identifiable {
    case blue = "BLUE"
    case emerald = "EMERALD"
    case purple = "PURPLE"
    case orange = "ORANGE"
    case crimson = "CRIMSON"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .blue: return "Mavi"
        case .emerald: return "Zümrüt"
        case .purple: return "Mor"
        case .orange: return "Turuncu"
        case .crimson: return "Kırmızı"
        }
    }

    var color: Color {
        switch self {
        case .blue: return Color(hex: 0x007AFF)
        case .emerald: return Color(hex: 0x00B87C)
        case .purple: return Color(hex: 0x7C4DFF)
        case .orange: return Color(hex: 0xFF6B00)
        case .crimson: return Color(hex: 0xFF3B30)
        }
    }
}

enum NavbarStyle: String, CaseIterable, Codable, Identifiable {
    case normal = "NORMAL"
    case edgeToEdge = "EDGE_TO_EDGE"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .normal: return "Normal (Yüzen)"
        case .edgeToEdge: return "Boşluksuz (Tam Genişlik)"
        }
    }
}

enum NavbarLabelMode: String, CaseIterable, Codable, Identifiable {
    case iconAndLabel = "ICON_AND_LABEL"
    case iconOnly = "ICON_ONLY"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .iconAndLabel: return "İkon + Yazı"
        case .iconOnly: return "Sadece İkon"
        }
    }
}

enum CornerStyle: String, CaseIterable, Codable, Identifiable {
    case soft = "SOFT"
    case sharp = "SHARP"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .soft: return "Yumuşak"
        case .sharp: return "Keskin"
        }
    }

    var cardRadius: CGFloat {
        switch self {
        case .soft: return 18
        case .sharp: return 6
        }
    }
}

struct MusicTrack: Codable, Hashable, Identifiable {
    var id: String { "\(provider)_\(title)_\(artist)_\(previewUrl ?? youtubeVideoId ?? "")" }
    var provider: String
    var title: String
    var artist: String
    var coverUrl: String?
    var previewUrl: String?
    var youtubeVideoId: String?
}

struct AuthSession: Codable, Hashable {
    var accessToken: String
    var refreshToken: String
    var userId: String
    var email: String = ""
    var phone: String = ""
}

struct UserProfile: Codable, Hashable, Identifiable {
    var id: String
    var displayName: String
    var username: String
    var bio: String = ""
    var location: String = ""
    var website: String = ""
    var jobTitle: String = ""
    var email: String = ""
    var phone: String = ""
    var birthDate: String = ""
    var avatarUrl: String? = nil
    var coverUrl: String? = nil
    var isVerified: BooleanValue = false
    var badgeColor: String = "none"
    var isAdmin: Bool = false
    var isSuspended: Bool = false
    var followingCount: Int = 0
    var followersCount: Int = 0
    var joinedAtLabel: String = ""
    var interests: [String] = []
    var isFollowedByMe: Bool = false

    typealias BooleanValue = Bool

    var isMeydanAdmin: Bool {
        isAdmin ||
        username.caseInsensitiveCompare("meydantr") == .orderedSame ||
        email.caseInsensitiveCompare("meydantr@meydanturkiye.com") == .orderedSame
    }
}

final class PostBox: Codable, Hashable {
    let value: Post
    init(_ value: Post) { self.value = value }
    static func == (lhs: PostBox, rhs: PostBox) -> Bool { lhs.value == rhs.value }
    func hash(into hasher: inout Hasher) { hasher.combine(value) }
}

struct Post: Codable, Hashable, Identifiable {
    var id: String
    var authorId: String
    var authorName: String
    var authorUsername: String
    var authorAvatarUrl: String? = nil
    var authorVerified: Bool = false
    var authorBadgeColor: String = "none"
    var content: String
    var originalContent: String? = nil
    var sourceLanguage: String? = nil
    var timeAgo: String
    var mediaUrl: String? = nil
    var isVideo: Bool = false
    var videoDuration: String? = nil
    var replyCount: Int = 0
    var repostCount: Int = 0
    var likeCount: Int = 0
    var viewCount: Int = 0
    var isLiked: Bool = false
    var isReposted: Bool = false
    var isBookmarked: Bool = false
    var isReply: Bool = false
    var isPinned: Bool = false
    var replyToUsername: String? = nil
    var replyToPostId: String? = nil
    var quotedPostBox: PostBox? = nil
    var communityName: String? = nil
    var category: String = "Gündem"
    var repostedByName: String? = nil
    var postType: String = "post"
    var repostedPostId: String? = nil
    var replyAudience: String = "everyone"
    var isAd: Bool = false
    var createdAtIso: String? = nil
    var musicProvider: String? = nil
    var musicTitle: String? = nil
    var musicArtist: String? = nil
    var musicCoverUrl: String? = nil
    var musicUrl: String? = nil
    var youtubeVideoId: String? = nil

    var quotedPost: Post? {
        get { quotedPostBox?.value }
        set { quotedPostBox = newValue.map(PostBox.init) }
    }
}

struct VideoItem: Codable, Hashable, Identifiable {
    var id: String
    var authorId: String
    var authorName: String
    var authorUsername: String
    var title: String
    var durationLabel: String
    var durationSeconds: Int
    var viewCount: Int = 0
    var timeAgo: String
    var thumbnailUrl: String? = nil
    var videoUrl: String? = nil
}

struct Conversation: Codable, Hashable, Identifiable {
    var id: String
    var peerProfile: UserProfile
    var lastMessage: String
    var lastMessageTime: String
    var unreadCount: Int = 0
    var isEncrypted: Bool = false
    var isArchived: Bool = false
    var isRequest: Bool = false
}

struct ChatMessage: Codable, Hashable, Identifiable {
    var id: String
    var conversationId: String
    var senderId: String
    var content: String
    var attachmentType: String? = nil
    var attachmentUrl: String? = nil
    var createdAtLabel: String
    var isRead: Bool = true
}

struct NotificationItem: Codable, Hashable, Identifiable {
    var id: String
    var type: String
    var actorName: String
    var actorUsername: String
    var actorAvatarUrl: String? = nil
    var actorVerified: Bool = false
    var message: String
    var postSnippet: String? = nil
    var timeAgo: String
    var isRead: Bool = false
    var targetPostId: String? = nil
    var targetUserId: String? = nil
}

struct TrendItem: Codable, Hashable, Identifiable {
    var id: String
    var category: String
    var title: String
    var postCount: Int
}

struct CommunityItem: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var category: String
    var memberCount: Int
    var description: String
    var isJoined: Bool = false
}

struct UserListItem: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var description: String
    var memberCount: Int
    var isPrivate: Bool = false
}

struct UserSettings: Codable, Hashable {
    var themeMode: ThemeMode = .light
    var accentColor: AccentColorOption = .blue
    var navbarStyle: NavbarStyle = .normal
    var navbarLabelMode: NavbarLabelMode = .iconAndLabel
    var cornerStyle: CornerStyle = .soft
    var fontScale: Double = 1.0
    var reduceMotion: Bool = false
    var videoAutoplay: String = "Mobil veri ve Wi-Fi"
    var spacesSoundEffects: Bool = true
    var dataSaver: Bool = false
    var highQualityImages: String = "Yalnızca Wi-Fi"
    var highQualityVideo: String = "Yalnızca Wi-Fi"
    var openLinksMode: String = "Uygulama içi tarayıcı"
    var showContextInTimeline: Bool = true
    var chatOnlyNotifications: Bool = false
    var chatDebugLogs: Bool = false
    var downloadAllChats: Bool = false
    var showSmartStoriesInExplore: Bool = false
    var showLocalContentInExplore: Bool = true
    var exploreLocation: String = "Türkiye"
    var showSpacesToFollowers: Bool = true
    var twoFactorSms: Bool = false
    var twoFactorApp: Bool = false
    var twoFactorKey: Bool = false
    var passwordResetProtection: Bool = false
    var appLanguage: String = "Türkçe"
    var contentLanguages: [String] = ["Türkçe"]
    var mediaStorageMb: Double = 0
    var networkCacheMb: Double = 0
    var webStorageMb: Double = 0

    func toDictionary() -> [String: Any] {
        [
            "themeMode": themeMode.rawValue,
            "accentColor": accentColor.rawValue,
            "navbarStyle": navbarStyle.rawValue,
            "navbarLabelMode": navbarLabelMode.rawValue,
            "cornerStyle": cornerStyle.rawValue,
            "fontScale": fontScale,
            "reduceMotion": reduceMotion,
            "videoAutoplay": videoAutoplay,
            "spacesSoundEffects": spacesSoundEffects,
            "dataSaver": dataSaver,
            "highQualityImages": highQualityImages,
            "highQualityVideo": highQualityVideo,
            "openLinksMode": openLinksMode,
            "showContextInTimeline": showContextInTimeline,
            "chatOnlyNotifications": chatOnlyNotifications,
            "chatDebugLogs": chatDebugLogs,
            "downloadAllChats": downloadAllChats,
            "showSmartStoriesInExplore": showSmartStoriesInExplore,
            "showLocalContentInExplore": showLocalContentInExplore,
            "exploreLocation": exploreLocation,
            "showSpacesToFollowers": showSpacesToFollowers,
            "twoFactorSms": twoFactorSms,
            "twoFactorApp": twoFactorApp,
            "twoFactorKey": twoFactorKey,
            "passwordResetProtection": passwordResetProtection,
            "appLanguage": appLanguage,
            "contentLanguages": contentLanguages
        ]
    }

    static func fromDictionary(_ dict: [String: Any]?, current: UserSettings = UserSettings()) -> UserSettings {
        guard let dict, !dict.isEmpty else { return current }
        var next = current
        if let raw = dict["themeMode"] as? String, let v = ThemeMode(rawValue: raw) { next.themeMode = v }
        if let raw = dict["accentColor"] as? String, let v = AccentColorOption(rawValue: raw) { next.accentColor = v }
        if let raw = dict["navbarStyle"] as? String, let v = NavbarStyle(rawValue: raw) { next.navbarStyle = v }
        if let raw = dict["navbarLabelMode"] as? String, let v = NavbarLabelMode(rawValue: raw) { next.navbarLabelMode = v }
        if let raw = dict["cornerStyle"] as? String, let v = CornerStyle(rawValue: raw) { next.cornerStyle = v }
        if let v = dict["fontScale"] as? Double { next.fontScale = min(max(v, 0.8), 1.3) }
        if let v = dict["reduceMotion"] as? Bool { next.reduceMotion = v }
        if let v = dict["videoAutoplay"] as? String { next.videoAutoplay = v }
        if let v = dict["spacesSoundEffects"] as? Bool { next.spacesSoundEffects = v }
        if let v = dict["dataSaver"] as? Bool { next.dataSaver = v }
        if let v = dict["highQualityImages"] as? String { next.highQualityImages = v }
        if let v = dict["highQualityVideo"] as? String { next.highQualityVideo = v }
        if let v = dict["openLinksMode"] as? String { next.openLinksMode = v }
        if let v = dict["showContextInTimeline"] as? Bool { next.showContextInTimeline = v }
        if let v = dict["chatOnlyNotifications"] as? Bool { next.chatOnlyNotifications = v }
        if let v = dict["chatDebugLogs"] as? Bool { next.chatDebugLogs = v }
        if let v = dict["downloadAllChats"] as? Bool { next.downloadAllChats = v }
        if let v = dict["showSmartStoriesInExplore"] as? Bool { next.showSmartStoriesInExplore = v }
        if let v = dict["showLocalContentInExplore"] as? Bool { next.showLocalContentInExplore = v }
        if let v = dict["exploreLocation"] as? String { next.exploreLocation = v }
        if let v = dict["showSpacesToFollowers"] as? Bool { next.showSpacesToFollowers = v }
        if let v = dict["twoFactorSms"] as? Bool { next.twoFactorSms = v }
        if let v = dict["twoFactorApp"] as? Bool { next.twoFactorApp = v }
        if let v = dict["twoFactorKey"] as? Bool { next.twoFactorKey = v }
        if let v = dict["passwordResetProtection"] as? Bool { next.passwordResetProtection = v }
        if let v = dict["appLanguage"] as? String { next.appLanguage = v }
        if let arr = dict["contentLanguages"] as? [String], !arr.isEmpty { next.contentLanguages = arr }
        return next
    }
}

struct OnboardingDraft {
    var usePhone: Bool = false
    var phone: String = ""
    var email: String = ""
    var password: String = ""
    var otpCode: String = ""
    var birthDay: Int = 1
    var birthMonth: Int = 1
    var birthYear: Int = 2000
    var fullName: String = ""
    var username: String = ""
    var selectedInterests: Set<String> = []
}

enum OnboardingStep: Hashable {
    case landing
    case signIn
    case phoneEntry
    case emailEntry
    case otpVerify
    case birthDate
    case nameEntry
    case usernameEntry
    case findFriends
    case interests
}

struct OAuthClient: Codable, Hashable, Identifiable {
    var id: String
    var ownerId: String
    var appName: String
    var siteUrl: String
    var redirectUris: [String]
    var clientId: String
    var clientSecret: String = ""
    var isActive: Bool = true
    var createdAtLabel: String = ""
}

struct PendingOAuthRequest: Hashable {
    var clientId: String
    var redirectUri: String
    var state: String
    var client: OAuthClient? = nil
    var isLoading: Bool = true
    var isSubmitting: Bool = false
    var isRedirectValidated: Bool = false
    var errorMessage: String? = nil
}

enum CallStatus: String, Hashable {
    case idle, outgoingRinging, incomingRinging, connected
}

struct CallUiState: Hashable {
    var callId: String = ""
    var peer: UserProfile? = nil
    var isVideoCall: Bool = false
    var isIncoming: Bool = false
    var status: CallStatus = .idle
    var isMuted: Bool = false
    var isSpeakerOn: Bool = true
    var isCameraOn: Bool = true
    var useFrontCamera: Bool = true
    var elapsedSeconds: Int = 0
}

enum MainNavTab: String, CaseIterable, Identifiable {
    case home, explore, communities, notifications, chat
    var id: String { rawValue }
}

enum DrawerDestination: Hashable {
    case profile, adminPanel, communities, bookmarks, lists, creatorStudio, settings, helpCenter
}

enum AppRoute: Hashable {
    case profile(userId: String)
    case editProfile
    case chatDetail(conversationId: String, peerId: String)
    case postDetail(postId: String)
    case findFriends
    case bookmarks
    case lists
    case adminPanel
    case creatorStudio
    case helpCenter
    case settingsMain
    case settingsAccount
    case settingsDeactivate
    case settingsSecurity
    case settingsAppearance
    case settingsAccessibility
    case settingsNotifications
    case settingsChat
    case settingsExplore
    case settingsLanguages
    case settingsDeveloperApi
    case settingsStorage
}
