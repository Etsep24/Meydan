import Foundation

enum SupabaseConfig {
    static let projectURL = "https://frkzvaopoaoicqzqclkq.supabase.co"
    static let anonKey = "sb_publishable_olFEz-k9Sm14QseAdXXbjQ_IDnrS6IR"

    static var authBaseURL: String { "\(projectURL)/auth/v1" }
    static var restBaseURL: String { "\(projectURL)/rest/v1" }
    static var storageBaseURL: String { "\(projectURL)/storage/v1" }
    static let oauthRedirectURI = "meydan://login-callback"

    enum Buckets {
        static let avatars = "avatars"
        static let postMedia = "post-media"
        static let videos = "videos"
        static let chatMedia = "chat-media"
    }

    enum Tables {
        static let profiles = "profiles"
        static let follows = "follows"
        static let posts = "posts"
        static let postInteractions = "post_interactions"
        static let videos = "videos"
        static let conversations = "conversations"
        static let messages = "messages"
        static let notifications = "notifications"
        static let communities = "communities"
        static let communityMembers = "community_members"
        static let userLists = "user_lists"
        static let oauthClients = "oauth_clients"
    }

    enum Rpc {
        static let createOAuthCode = "create_oauth_code"
    }
}
