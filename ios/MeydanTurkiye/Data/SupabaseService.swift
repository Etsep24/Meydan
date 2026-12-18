import Foundation

enum SupabaseError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self {
        case .message(let msg): return msg
        }
    }
}

final class SupabaseService {
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 35
        self.session = URLSession(configuration: config)
    }

    // MARK: - Helpers

    private func makeRequest(
        url: String,
        method: String = "GET",
        accessToken: String? = nil,
        jsonBody: Any? = nil,
        extraHeaders: [String: String] = [:]
    ) throws -> URLRequest {
        guard let parsed = URL(string: url) else {
            throw SupabaseError.message("Geçersiz sunucu adresi.")
        }
        var req = URLRequest(url: parsed)
        req.httpMethod = method
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(accessToken?.isEmpty == false ? accessToken! : SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        for (k, v) in extraHeaders {
            req.setValue(v, forHTTPHeaderField: k)
        }
        if let jsonBody {
            req.httpBody = try JSONSerialization.data(withJSONObject: jsonBody, options: [])
        }
        return req
    }

    private func perform(_ request: URLRequest, fallbackMessage: String) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SupabaseError.message(fallbackMessage)
        }
        guard (200..<300).contains(http.statusCode) else {
            let raw = String(data: data, encoding: .utf8) ?? ""
            throw SupabaseError.message(extractError(raw: raw, code: http.statusCode, fallback: fallbackMessage))
        }
        return (data, http)
    }

    private func extractError(raw: String, code: Int, fallback: String) -> String {
        if let data = raw.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            for key in ["msg", "message", "error_description", "error", "hint"] {
                if let val = obj[key] as? String, !val.isEmpty {
                    let low = val.lowercased()
                    if low.contains("invalid login credentials") {
                        return "E-posta/kullanıcı adı veya şifre hatalı."
                    }
                    if low.contains("email not confirmed") {
                        return "E-posta adresi henüz doğrulanmamış."
                    }
                    if low.contains("user already registered") {
                        return "Bu e-posta veya telefon zaten kayıtlı."
                    }
                    return val
                }
            }
        }
        return raw.isEmpty ? "\(fallback) (HTTP \(code))" : raw
    }

    private func extractMissingColumnName(raw: String) -> String? {
        let patterns = [
            "Could not find the '([^']+)' column",
            "column [\"']?([a-zA-Z0-9_]+)[\"']? of relation",
            "column [\"']?([a-zA-Z0-9_]+)[\"']? does not exist"
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: raw, range: NSRange(raw.startIndex..., in: raw)),
               let range = Range(match.range(at: 1), in: raw) {
                return String(raw[range])
            }
        }
        return nil
    }

    private func encode(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
    }

    // MARK: - Auth

    func signInWithPassword(email: String, password: String) async throws -> AuthSession {
        let body: [String: Any] = ["email": email.trimmingCharacters(in: .whitespacesAndNewlines), "password": password]
        let req = try makeRequest(url: "\(SupabaseConfig.authBaseURL)/token?grant_type=password", method: "POST", jsonBody: body)
        let (data, _) = try await perform(req, fallbackMessage: "Giriş yapılamadı")
        return try parseAuthSession(data)
    }

    func signUpWithEmail(email: String, password: String, fullName: String, username: String) async throws -> AuthSession {
        let body: [String: Any] = [
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password,
            "data": [
                "full_name": fullName,
                "display_name": fullName,
                "username": username
            ]
        ]
        let req = try makeRequest(url: "\(SupabaseConfig.authBaseURL)/signup", method: "POST", jsonBody: body)
        let (data, _) = try await perform(req, fallbackMessage: "Kayıt tamamlanamadı")
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           obj["access_token"] != nil {
            return try parseAuthSession(data)
        }
        return try await signInWithPassword(email: email, password: password)
    }

    func refreshSession(refreshToken: String) async throws -> AuthSession {
        let req = try makeRequest(
            url: "\(SupabaseConfig.authBaseURL)/token?grant_type=refresh_token",
            method: "POST",
            jsonBody: ["refresh_token": refreshToken]
        )
        let (data, _) = try await perform(req, fallbackMessage: "Oturum yenilenemedi")
        return try parseAuthSession(data)
    }

    func updatePassword(newPassword: String, accessToken: String) async throws {
        let req = try makeRequest(
            url: "\(SupabaseConfig.authBaseURL)/user",
            method: "PUT",
            accessToken: accessToken,
            jsonBody: ["password": newPassword]
        )
        _ = try await perform(req, fallbackMessage: "Şifre güncellenemedi")
    }

    private func parseAuthSession(_ data: Data) throws -> AuthSession {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SupabaseError.message("Oturum verisi okunamadı.")
        }
        let user = obj["user"] as? [String: Any]
        let accessToken = obj["access_token"] as? String ?? ""
        let refreshToken = obj["refresh_token"] as? String ?? ""
        let userId = user?["id"] as? String ?? ""
        guard !accessToken.isEmpty, !userId.isEmpty else {
            throw SupabaseError.message("E-posta doğrulaması gerekiyor veya oturum açılamadı.")
        }
        return AuthSession(
            accessToken: accessToken,
            refreshToken: refreshToken,
            userId: userId,
            email: user?["email"] as? String ?? "",
            phone: user?["phone"] as? String ?? ""
        )
    }

    // MARK: - Profiles

    func fetchProfileByUsername(_ username: String, accessToken: String? = nil) async throws -> UserProfile? {
        let clean = username.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "@", with: "")
        guard !clean.isEmpty else { return nil }
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.profiles)?username=ilike.\(encode(clean))&select=*&limit=1",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Kullanıcı aranırken hata oluştu")
        if let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], let first = arr.first {
            return parseProfile(first).0
        }
        if clean.caseInsensitiveCompare("meydantr") == .orderedSame {
            let fallbackReq = try makeRequest(
                url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.profiles)?email=eq.meydantr@meydanturkiye.com&select=*&limit=1",
                accessToken: accessToken
            )
            let (fData, _) = try await perform(fallbackReq, fallbackMessage: "Profil alınamadı")
            if let arr = try? JSONSerialization.jsonObject(with: fData) as? [[String: Any]], let first = arr.first {
                return parseProfile(first).0
            }
        }
        return nil
    }

    func fetchProfileWithSettings(userId: String, accessToken: String?) async throws -> (UserProfile, [String: Any]?)? {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.profiles)?id=eq.\(encode(userId))&select=*&limit=1",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Profil yüklenemedi")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], let first = arr.first else {
            return nil
        }
        return parseProfile(first)
    }

    func fetchProfiles(currentUserId: String, accessToken: String?) async throws -> [UserProfile] {
        async let profilesData = perform(
            try makeRequest(url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.profiles)?select=*&order=created_at.desc&limit=100", accessToken: accessToken),
            fallbackMessage: "Kullanıcılar yüklenemedi"
        )
        let followedIds = (try? await fetchFollowingIds(userId: currentUserId, accessToken: accessToken)) ?? []
        let (data, _) = try await profilesData
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return arr.map { obj in
            var profile = parseProfile(obj).0
            profile.isFollowedByMe = followedIds.contains(profile.id)
            return profile
        }
    }

    func upsertProfile(_ profile: UserProfile, settings: UserSettings? = nil, accessToken: String?) async throws -> UserProfile {
        var body: [String: Any] = [
            "id": profile.id,
            "display_name": profile.displayName,
            "username": profile.username,
            "bio": profile.bio,
            "location": profile.location,
            "website": profile.website,
            "job_title": profile.jobTitle,
            "email": profile.email,
            "phone": profile.phone,
            "is_verified": profile.isVerified,
            "verified": profile.isVerified,
            "badge_color": profile.badgeColor,
            "is_admin": profile.isAdmin,
            "is_suspended": profile.isSuspended,
            "following_count": profile.followingCount,
            "followers_count": profile.followersCount,
            "interests": profile.interests
        ]
        if let normalized = Self.normalizeBirthDateForPostgres(profile.birthDate) {
            body["birth_date"] = normalized
        } else {
            body["birth_date"] = NSNull()
        }
        if let avatar = profile.avatarUrl { body["avatar_url"] = avatar }
        if let cover = profile.coverUrl { body["cover_url"] = cover }
        if let settings {
            var settingsDict = settings.toDictionary()
            settingsDict["profileExtras"] = [
                "location": profile.location,
                "website": profile.website,
                "job_title": profile.jobTitle,
                "birth_date": profile.birthDate,
                "cover_url": profile.coverUrl ?? ""
            ]
            settingsDict["is_verified"] = profile.isVerified
            settingsDict["badge_color"] = profile.badgeColor
            settingsDict["is_admin"] = profile.isAdmin
            settingsDict["is_suspended"] = profile.isSuspended
            body["settings"] = settingsDict
        }

        for _ in 0..<14 {
            let req = try makeRequest(
                url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.profiles)",
                method: "POST",
                accessToken: accessToken,
                jsonBody: body,
                extraHeaders: ["Prefer": "resolution=merge-duplicates,return=representation"]
            )
            let (data, response) = try await session.data(for: req)
            if let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) {
                if let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], let first = arr.first {
                    return parseProfile(first).0
                }
                return profile
            }
            let raw = String(data: data, encoding: .utf8) ?? ""
            if let missing = extractMissingColumnName(raw: raw), missing != "id", body[missing] != nil {
                body.removeValue(forKey: missing)
            } else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? 400
                throw SupabaseError.message(extractError(raw: raw, code: code, fallback: "Profil kaydedilemedi"))
            }
        }
        throw SupabaseError.message("Profil kaydedilemedi")
    }

    func adminUpdateUserProfileFlags(
        targetUser: UserProfile,
        isVerified: Bool,
        badgeColor: String,
        isAdmin: Bool,
        isSuspended: Bool,
        accessToken: String?
    ) async throws -> UserProfile {
        let currentPair = try? await fetchProfileWithSettings(userId: targetUser.id, accessToken: accessToken)
        var settingsDict = currentPair?.1 ?? [:]
        settingsDict["is_verified"] = isVerified
        settingsDict["badge_color"] = badgeColor
        settingsDict["is_admin"] = isAdmin
        settingsDict["is_suspended"] = isSuspended

        var body: [String: Any] = [
            "is_verified": isVerified,
            "verified": isVerified,
            "badge_color": badgeColor,
            "is_admin": isAdmin,
            "is_suspended": isSuspended,
            "settings": settingsDict
        ]

        for _ in 0..<8 {
            let req = try makeRequest(
                url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.profiles)?id=eq.\(encode(targetUser.id))",
                method: "PATCH",
                accessToken: accessToken,
                jsonBody: body,
                extraHeaders: ["Prefer": "return=representation"]
            )
            let (data, response) = try await session.data(for: req)
            if let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) {
                if let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], let first = arr.first {
                    return parseProfile(first).0
                }
                var copy = targetUser
                copy.isVerified = isVerified
                copy.badgeColor = badgeColor
                copy.isAdmin = isAdmin
                copy.isSuspended = isSuspended
                return copy
            }
            let raw = String(data: data, encoding: .utf8) ?? ""
            if let missing = extractMissingColumnName(raw: raw), body[missing] != nil {
                body.removeValue(forKey: missing)
            } else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? 400
                throw SupabaseError.message(extractError(raw: raw, code: code, fallback: "Kullanıcı yetkisi güncellenemedi"))
            }
        }
        throw SupabaseError.message("Kullanıcı yetkisi güncellenemedi")
    }

    func updateProfileSettings(userId: String, settings: UserSettings, cachedProfile: UserProfile?, accessToken: String?) async throws {
        var dict = settings.toDictionary()
        if let p = cachedProfile {
            dict["profileExtras"] = [
                "location": p.location,
                "website": p.website,
                "job_title": p.jobTitle,
                "birth_date": p.birthDate,
                "cover_url": p.coverUrl ?? ""
            ]
            dict["is_verified"] = p.isVerified
            dict["badge_color"] = p.badgeColor
            dict["is_admin"] = p.isAdmin
            dict["is_suspended"] = p.isSuspended
        }
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.profiles)?id=eq.\(encode(userId))",
            method: "PATCH",
            accessToken: accessToken,
            jsonBody: ["settings": dict]
        )
        _ = try await perform(req, fallbackMessage: "Ayarlar kaydedilemedi")
    }

    // MARK: - Follows

    func fetchFollowingIds(userId: String, accessToken: String?) async throws -> Set<String> {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.follows)?follower_id=eq.\(encode(userId))&select=following_id",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Takip edilenler alınamadı")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return Set(arr.compactMap { $0["following_id"] as? String })
    }

    func toggleFollow(followerId: String, targetUserId: String, follow: Bool, accessToken: String?) async throws {
        if follow {
            let req = try makeRequest(
                url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.follows)",
                method: "POST",
                accessToken: accessToken,
                jsonBody: ["follower_id": followerId, "following_id": targetUserId],
                extraHeaders: ["Prefer": "resolution=merge-duplicates"]
            )
            _ = try await perform(req, fallbackMessage: "Takip işlemi başarısız")
        } else {
            let req = try makeRequest(
                url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.follows)?follower_id=eq.\(encode(followerId))&following_id=eq.\(encode(targetUserId))",
                method: "DELETE",
                accessToken: accessToken
            )
            _ = try await perform(req, fallbackMessage: "Takipten çıkılamadı")
        }
    }

    // MARK: - Posts

    func fetchPosts(currentUserId: String, profilesById: [String: UserProfile], accessToken: String?) async throws -> [Post] {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.posts)?select=*&order=created_at.desc&limit=100",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Gönderiler yüklenemedi")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }

        let interactions = (try? await fetchUserInteractions(userId: currentUserId, accessToken: accessToken)) ?? [:]
        var posts = arr.map { obj -> Post in
            var post = parsePost(obj, profilesById: profilesById)
            if let flags = interactions[post.id] {
                post.isLiked = flags.contains("like")
                post.isReposted = flags.contains("repost")
                post.isBookmarked = flags.contains("bookmark")
            }
            return post
        }
        let byId = Dictionary(uniqueKeysWithValues: posts.map { ($0.id, $0) })
        for i in posts.indices {
            if let qid = posts[i].repostedPostId, let quoted = byId[qid] {
                posts[i].quotedPost = quoted
            }
        }
        return posts
    }

    private func fetchUserInteractions(userId: String, accessToken: String?) async throws -> [String: Set<String>] {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.postInteractions)?user_id=eq.\(encode(userId))&select=post_id,interaction_type",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Etkileşimler alınamadı")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [:] }
        var map: [String: Set<String>] = [:]
        for item in arr {
            if let pid = item["post_id"] as? String, let type = item["interaction_type"] as? String {
                map[pid, default: []].insert(type)
            }
        }
        return map
    }

    func createPost(_ post: Post, accessToken: String?) async throws -> Post {
        var body: [String: Any] = [
            "id": post.id,
            "author_id": post.authorId,
            "author_name": post.authorName,
            "author_username": post.authorUsername,
            "author_verified": post.authorVerified,
            "content": post.content,
            "is_video": post.isVideo,
            "is_reply": post.isReply,
            "is_pinned": post.isPinned,
            "category": post.category,
            "post_type": post.postType,
            "reply_audience": post.replyAudience
        ]
        if let v = post.authorAvatarUrl { body["author_avatar_url"] = v }
        if let v = post.mediaUrl { body["media_url"] = v }
        if let v = post.replyToPostId { body["reply_to_post_id"] = v }
        if let v = post.replyToUsername { body["reply_to_username"] = v }
        if let v = post.repostedPostId { body["reposted_post_id"] = v }
        if let v = post.communityName { body["community_name"] = v }
        if let v = post.musicProvider { body["music_provider"] = v }
        if let v = post.musicTitle { body["music_title"] = v }
        if let v = post.musicArtist { body["music_artist"] = v }
        if let v = post.musicCoverUrl { body["music_cover_url"] = v }
        if let v = post.musicUrl { body["music_url"] = v }
        if let v = post.youtubeVideoId { body["youtube_video_id"] = v }

        for _ in 0..<10 {
            let req = try makeRequest(
                url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.posts)",
                method: "POST",
                accessToken: accessToken,
                jsonBody: body,
                extraHeaders: ["Prefer": "return=representation"]
            )
            let (data, response) = try await session.data(for: req)
            if let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) {
                if let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], let first = arr.first {
                    return parsePost(first)
                }
                return post
            }
            let raw = String(data: data, encoding: .utf8) ?? ""
            if let missing = extractMissingColumnName(raw: raw), body[missing] != nil {
                body.removeValue(forKey: missing)
            } else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? 400
                throw SupabaseError.message(extractError(raw: raw, code: code, fallback: "Gönderi paylaşılamadı"))
            }
        }
        throw SupabaseError.message("Gönderi paylaşılamadı")
    }

    func deletePost(postId: String, accessToken: String?) async throws {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.posts)?id=eq.\(encode(postId))",
            method: "DELETE",
            accessToken: accessToken,
            extraHeaders: ["Prefer": "return=representation"]
        )
        _ = try await perform(req, fallbackMessage: "Gönderi silinemedi")
    }

    func updatePostPinned(postId: String, isPinned: Bool, accessToken: String?) async throws {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.posts)?id=eq.\(encode(postId))",
            method: "PATCH",
            accessToken: accessToken,
            jsonBody: ["is_pinned": isPinned]
        )
        _ = try await perform(req, fallbackMessage: "Sabitleme güncellenemedi")
    }

    func togglePostInteraction(postId: String, userId: String, type: String, add: Bool, accessToken: String?) async throws {
        if add {
            let req = try makeRequest(
                url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.postInteractions)",
                method: "POST",
                accessToken: accessToken,
                jsonBody: ["post_id": postId, "user_id": userId, "interaction_type": type],
                extraHeaders: ["Prefer": "resolution=merge-duplicates"]
            )
            _ = try await perform(req, fallbackMessage: "İşlem kaydedilemedi")
        } else {
            let req = try makeRequest(
                url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.postInteractions)?post_id=eq.\(encode(postId))&user_id=eq.\(encode(userId))&interaction_type=eq.\(encode(type))",
                method: "DELETE",
                accessToken: accessToken
            )
            _ = try await perform(req, fallbackMessage: "İşlem kaldırılamadı")
        }
    }

    func updatePostCounter(postId: String, field: String, value: Int, accessToken: String?) async throws {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.posts)?id=eq.\(encode(postId))",
            method: "PATCH",
            accessToken: accessToken,
            jsonBody: [field: max(0, value)]
        )
        _ = try await perform(req, fallbackMessage: "Sayaç güncellenemedi")
    }

    // MARK: - Storage Upload

    func uploadData(bucket: String, objectPath: String, data: Data, contentType: String, accessToken: String?) async throws -> String {
        guard let url = URL(string: "\(SupabaseConfig.storageBaseURL)/object/\(bucket)/\(objectPath)") else {
            throw SupabaseError.message("Geçersiz yükleme adresi.")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(accessToken?.isEmpty == false ? accessToken! : SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        req.setValue("true", forHTTPHeaderField: "x-upsert")
        req.httpBody = data
        _ = try await perform(req, fallbackMessage: "Dosya yüklenemedi")
        return "\(SupabaseConfig.storageBaseURL)/object/public/\(bucket)/\(objectPath)"
    }

    // MARK: - Chat

    static func deterministicConversationId(_ uidA: String, _ uidB: String) -> String {
        uidA <= uidB ? "conv_\(uidA)_\(uidB)" : "conv_\(uidB)_\(uidA)"
    }

    func fetchConversations(userId: String, profilesById: [String: UserProfile], accessToken: String?) async throws -> [Conversation] {
        let u = encode(userId)
        let filter = "or=(participant_a.eq.\(u),participant_b.eq.\(u),user_one_id.eq.\(u),user_two_id.eq.\(u))"
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.conversations)?\(filter)&select=*&order=updated_at.desc",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Sohbetler yüklenemedi")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return arr.compactMap { obj in
            let id = obj["id"] as? String ?? ""
            let pA = (obj["participant_a"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (obj["user_one_id"] as? String ?? "")
            let pB = (obj["participant_b"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (obj["user_two_id"] as? String ?? "")
            let peerId = pA == userId ? pB : pA
            guard !id.isEmpty, !peerId.isEmpty else { return nil }
            let peer = profilesById[peerId] ?? UserProfile(id: peerId, displayName: "Meydan Kullanıcısı", username: "kullanici")
            let last = (obj["last_message"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (obj["last_message_text"] as? String ?? "")
            let updatedAt = obj["updated_at"] as? String ?? ""
            return Conversation(
                id: id,
                peerProfile: peer,
                lastMessage: last,
                lastMessageTime: Self.formatRelativeTime(updatedAt),
                unreadCount: 0,
                isEncrypted: false,
                isArchived: obj["is_archived"] as? Bool ?? false,
                isRequest: false
            )
        }
    }

    func ensureConversation(userId: String, peerId: String, accessToken: String?) async throws -> String {
        let convId = Self.deterministicConversationId(userId, peerId)
        let (a, b) = userId <= peerId ? (userId, peerId) : (peerId, userId)
        let body: [String: Any] = [
            "id": convId,
            "participant_a": a,
            "participant_b": b,
            "last_message": "",
            "is_archived": false
        ]
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.conversations)",
            method: "POST",
            accessToken: accessToken,
            jsonBody: body,
            extraHeaders: ["Prefer": "resolution=merge-duplicates"]
        )
        _ = try? await session.data(for: req)
        return convId
    }

    func fetchMessages(conversationId: String, userId: String, peerId: String, accessToken: String?) async throws -> [ChatMessage] {
        let detId = Self.deterministicConversationId(userId, peerId)
        let ids = Array(Set([conversationId, detId])).map(encode).joined(separator: ",")
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.messages)?conversation_id=in.(\(ids))&select=*&order=created_at.asc",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Mesajlar yüklenemedi")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return arr.map { obj in
            ChatMessage(
                id: obj["id"] as? String ?? UUID().uuidString,
                conversationId: obj["conversation_id"] as? String ?? detId,
                senderId: obj["sender_id"] as? String ?? "",
                content: obj["content"] as? String ?? "",
                attachmentType: obj["attachment_type"] as? String,
                attachmentUrl: obj["attachment_url"] as? String,
                createdAtLabel: Self.formatClockTime(obj["created_at"] as? String),
                isRead: obj["is_read"] as? Bool ?? true
            )
        }
    }

    func sendMessage(
        conversationId: String,
        senderId: String,
        peerId: String,
        content: String,
        attachmentType: String?,
        attachmentUrl: String?,
        accessToken: String?
    ) async throws -> ChatMessage {
        let detId = Self.deterministicConversationId(senderId, peerId)
        _ = try? await ensureConversation(userId: senderId, peerId: peerId, accessToken: accessToken)
        let msgId = UUID().uuidString
        var body: [String: Any] = [
            "id": msgId,
            "conversation_id": detId,
            "sender_id": senderId,
            "content": content
        ]
        if let attachmentType { body["attachment_type"] = attachmentType }
        if let attachmentUrl { body["attachment_url"] = attachmentUrl }

        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.messages)",
            method: "POST",
            accessToken: accessToken,
            jsonBody: body,
            extraHeaders: ["Prefer": "return=representation"]
        )
        _ = try await perform(req, fallbackMessage: "Mesaj gönderilemedi")

        let preview = content.isEmpty ? (attachmentType == "video" ? "Video gönderildi" : "Ek gönderildi") : content
        if let patchReq = try? makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.conversations)?id=eq.\(encode(detId))",
            method: "PATCH",
            accessToken: accessToken,
            jsonBody: ["last_message": preview]
        ) {
            _ = try? await session.data(for: patchReq)
        }

        return ChatMessage(
            id: msgId,
            conversationId: detId,
            senderId: senderId,
            content: content,
            attachmentType: attachmentType,
            attachmentUrl: attachmentUrl,
            createdAtLabel: Self.formatClockTime(nil),
            isRead: true
        )
    }

    func toggleArchiveConversation(conversationId: String, archive: Bool, accessToken: String?) async throws {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.conversations)?id=eq.\(encode(conversationId))",
            method: "PATCH",
            accessToken: accessToken,
            jsonBody: ["is_archived": archive]
        )
        _ = try await perform(req, fallbackMessage: "Sohbet arşivi güncellenemedi")
    }

    // MARK: - Notifications & Call Signaling

    func fetchNotifications(userId: String, profilesById: [String: UserProfile], accessToken: String?) async throws -> [NotificationItem] {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.notifications)?user_id=eq.\(encode(userId))&select=*&order=created_at.desc&limit=50",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Bildirimler yüklenemedi")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return arr.map { obj in
            let actorId = obj["actor_id"] as? String ?? ""
            let peer = profilesById[actorId]
            return NotificationItem(
                id: obj["id"] as? String ?? UUID().uuidString,
                type: obj["type"] as? String ?? "mention",
                actorName: peer?.displayName ?? (obj["actor_name"] as? String ?? "Meydan"),
                actorUsername: peer?.username ?? (obj["actor_username"] as? String ?? "meydan"),
                actorAvatarUrl: peer?.avatarUrl ?? (obj["actor_avatar_url"] as? String),
                actorVerified: peer?.isVerified ?? (obj["actor_verified"] as? Bool ?? false),
                message: obj["message"] as? String ?? "",
                postSnippet: obj["post_snippet"] as? String,
                timeAgo: Self.formatRelativeTime(obj["created_at"] as? String),
                isRead: obj["is_read"] as? Bool ?? false,
                targetPostId: obj["target_post_id"] as? String,
                targetUserId: actorId.isEmpty ? nil : actorId
            )
        }
    }

    func createNotification(
        targetUserId: String,
        actor: UserProfile,
        type: String,
        message: String,
        targetPostId: String? = nil,
        accessToken: String?
    ) async {
        var body: [String: Any] = [
            "id": UUID().uuidString,
            "user_id": targetUserId,
            "actor_id": actor.id,
            "actor_name": actor.displayName,
            "actor_username": actor.username,
            "actor_verified": actor.isVerified,
            "type": type,
            "message": message,
            "is_read": false
        ]
        if let av = actor.avatarUrl { body["actor_avatar_url"] = av }
        if let pid = targetPostId { body["target_post_id"] = pid }
        guard let req = try? makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.notifications)",
            method: "POST",
            accessToken: accessToken,
            jsonBody: body
        ) else { return }
        _ = try? await session.data(for: req)
    }

    func markAllNotificationsRead(userId: String, accessToken: String?) async throws {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.notifications)?user_id=eq.\(encode(userId))&is_read=eq.false",
            method: "PATCH",
            accessToken: accessToken,
            jsonBody: ["is_read": true]
        )
        _ = try await perform(req, fallbackMessage: "Bildirimler güncellenemedi")
    }

    // MARK: - Communities & Lists

    func fetchCommunities(userId: String, accessToken: String?) async throws -> [CommunityItem] {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.communities)?select=*&order=member_count.desc&limit=50",
            accessToken: accessToken
        )
        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode == 404 { return [] }
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return arr.map { obj in
            CommunityItem(
                id: obj["id"] as? String ?? UUID().uuidString,
                name: obj["name"] as? String ?? "",
                category: obj["category"] as? String ?? "Genel",
                memberCount: obj["member_count"] as? Int ?? 1,
                description: obj["description"] as? String ?? "",
                isJoined: false
            )
        }
    }

    func createCommunity(_ item: CommunityItem, creatorId: String, accessToken: String?) async throws -> CommunityItem {
        let body: [String: Any] = [
            "id": item.id,
            "name": item.name,
            "category": item.category,
            "description": item.description,
            "member_count": 1,
            "creator_id": creatorId
        ]
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.communities)",
            method: "POST",
            accessToken: accessToken,
            jsonBody: body
        )
        _ = try await perform(req, fallbackMessage: "Topluluk oluşturulamadı")
        return CommunityItem(id: item.id, name: item.name, category: item.category, memberCount: 1, description: item.description, isJoined: true)
    }

    func deleteCommunity(communityId: String, accessToken: String?) async throws {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.communities)?id=eq.\(encode(communityId))",
            method: "DELETE",
            accessToken: accessToken
        )
        _ = try await perform(req, fallbackMessage: "Topluluk silinemedi")
    }

    func fetchUserLists(userId: String, accessToken: String?) async throws -> [UserListItem] {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.userLists)?owner_id=eq.\(encode(userId))&select=*&order=created_at.desc",
            accessToken: accessToken
        )
        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) { return [] }
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return arr.map { obj in
            UserListItem(
                id: obj["id"] as? String ?? UUID().uuidString,
                name: obj["name"] as? String ?? "",
                description: obj["description"] as? String ?? "",
                memberCount: obj["member_count"] as? Int ?? 0,
                isPrivate: obj["is_private"] as? Bool ?? false
            )
        }
    }

    func createUserList(_ item: UserListItem, ownerId: String, accessToken: String?) async throws -> UserListItem {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.userLists)",
            method: "POST",
            accessToken: accessToken,
            jsonBody: [
                "id": item.id,
                "owner_id": ownerId,
                "name": item.name,
                "description": item.description,
                "member_count": item.memberCount,
                "is_private": item.isPrivate
            ]
        )
        _ = try await perform(req, fallbackMessage: "Liste oluşturulamadı")
        return item
    }

    // MARK: - OAuth Clients & RPC

    func fetchOAuthClient(clientId: String, accessToken: String?) async throws -> OAuthClient? {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.oauthClients)?client_id=eq.\(encode(clientId))&select=*&limit=1",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Uygulama bilgisi doğrulanamadı")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], let first = arr.first else {
            return nil
        }
        return parseOAuthClient(first)
    }

    func fetchDeveloperOAuthClients(ownerId: String, accessToken: String?) async throws -> [OAuthClient] {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.oauthClients)?owner_id=eq.\(encode(ownerId))&select=*&order=created_at.desc",
            accessToken: accessToken
        )
        let (data, _) = try await perform(req, fallbackMessage: "Geliştirici uygulamaları yüklenemedi")
        guard let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return [] }
        return arr.map(parseOAuthClient)
    }

    func createDeveloperOAuthClient(ownerId: String, appName: String, siteUrl: String, redirectUri: String, accessToken: String?) async throws -> OAuthClient {
        let clientId = "meydan_app_\(UUID().uuidString.prefix(12).lowercased())"
        let clientSecret = "msc_\(UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased())"
        let body: [String: Any] = [
            "owner_id": ownerId,
            "app_name": appName,
            "site_url": siteUrl,
            "redirect_uris": [redirectUri],
            "client_id": clientId,
            "client_secret": clientSecret,
            "is_active": true
        ]
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.oauthClients)",
            method: "POST",
            accessToken: accessToken,
            jsonBody: body,
            extraHeaders: ["Prefer": "return=representation"]
        )
        let (data, _) = try await perform(req, fallbackMessage: "Uygulama kaydı oluşturulamadı")
        if let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]], let first = arr.first {
            return parseOAuthClient(first)
        }
        return OAuthClient(id: UUID().uuidString, ownerId: ownerId, appName: appName, siteUrl: siteUrl, redirectUris: [redirectUri], clientId: clientId, clientSecret: clientSecret)
    }

    func deleteDeveloperOAuthClient(id: String, accessToken: String?) async throws {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/\(SupabaseConfig.Tables.oauthClients)?id=eq.\(encode(id))",
            method: "DELETE",
            accessToken: accessToken
        )
        _ = try await perform(req, fallbackMessage: "Uygulama silinemedi")
    }

    func createOAuthCode(clientId: String, redirectUri: String, accessToken: String) async throws -> String {
        let req = try makeRequest(
            url: "\(SupabaseConfig.restBaseURL)/rpc/\(SupabaseConfig.Rpc.createOAuthCode)",
            method: "POST",
            accessToken: accessToken,
            jsonBody: ["p_client_id": clientId, "p_redirect_uri": redirectUri]
        )
        let (data, _) = try await perform(req, fallbackMessage: "Yetkilendirme kodu oluşturulamadı")
        let raw = (try? JSONSerialization.jsonObject(with: data) as? String) ?? String(data: data, encoding: .utf8)?.trimmingCharacters(in: CharacterSet(charactersIn: "\" \n")) ?? ""
        guard !raw.isEmpty else { throw SupabaseError.message("Yetkilendirme kodu boş döndü.") }
        return raw
    }

    // MARK: - iTunes Music Search

    func searchMusic(query: String) async throws -> [MusicTrack] {
        guard let url = URL(string: "https://itunes.apple.com/search?term=\(encode(query))&media=music&limit=15&country=TR") else {
            return []
        }
        let (data, _) = try await session.data(from: url)
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = obj["results"] as? [[String: Any]] else { return [] }
        return results.compactMap { item in
            guard let title = item["trackName"] as? String,
                  let artist = item["artistName"] as? String else { return nil }
            return MusicTrack(
                provider: "itunes",
                title: title,
                artist: artist,
                coverUrl: item["artworkUrl100"] as? String,
                previewUrl: item["previewUrl"] as? String,
                youtubeVideoId: nil
            )
        }
    }

    // MARK: - Parsers & Formatters

    private func parseProfile(_ o: [String: Any]) -> (UserProfile, [String: Any]?) {
        let settingsDict = o["settings"] as? [String: Any]
        let extras = settingsDict?["profileExtras"] as? [String: Any]
        let rawUsername = (o["username"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "kullanici"
        let rawEmail = o["email"] as? String ?? ""
        let isOfficial = rawUsername.caseInsensitiveCompare("meydantr") == .orderedSame ||
            rawEmail.caseInsensitiveCompare("meydantr@meydanturkiye.com") == .orderedSame

        let verified = (o["is_verified"] as? Bool ?? false) ||
            (o["verified"] as? Bool ?? false) ||
            (settingsDict?["is_verified"] as? Bool ?? false) ||
            isOfficial

        let rawColor = (o["badge_color"] as? String) ?? (settingsDict?["badge_color"] as? String) ?? "none"
        let resolvedColor: String = {
            if rawColor != "none" && !rawColor.isEmpty { return rawColor }
            return verified ? "blue" : "none"
        }()

        let isAdmin = (o["is_admin"] as? Bool ?? false) ||
            (settingsDict?["is_admin"] as? Bool ?? false) ||
            isOfficial

        let isSuspended = (o["is_suspended"] as? Bool ?? false) ||
            (settingsDict?["is_suspended"] as? Bool ?? false)

        let interests = o["interests"] as? [String] ?? []
        let profile = UserProfile(
            id: o["id"] as? String ?? "",
            displayName: (o["display_name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? rawUsername,
            username: rawUsername,
            bio: o["bio"] as? String ?? "",
            location: (o["location"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (extras?["location"] as? String ?? ""),
            website: (o["website"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (extras?["website"] as? String ?? ""),
            jobTitle: (o["job_title"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (extras?["job_title"] as? String ?? ""),
            email: rawEmail,
            phone: o["phone"] as? String ?? "",
            birthDate: (o["birth_date"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (extras?["birth_date"] as? String ?? ""),
            avatarUrl: (o["avatar_url"] as? String).flatMap { $0.isEmpty ? nil : $0 },
            coverUrl: ((o["cover_url"] as? String) ?? (extras?["cover_url"] as? String)).flatMap { $0.isEmpty ? nil : $0 },
            isVerified: verified,
            badgeColor: resolvedColor,
            isAdmin: isAdmin,
            isSuspended: isSuspended,
            followingCount: o["following_count"] as? Int ?? 0,
            followersCount: o["followers_count"] as? Int ?? 0,
            joinedAtLabel: Self.formatJoinedDate(o["created_at"] as? String),
            interests: interests,
            isFollowedByMe: false
        )
        return (profile, settingsDict)
    }

    private func parsePost(_ o: [String: Any], profilesById: [String: UserProfile] = [:]) -> Post {
        let authorId = o["author_id"] as? String ?? ""
        let author = profilesById[authorId]
        let authorVerified = author?.isVerified ?? (o["author_verified"] as? Bool ?? false)
        let authorBadge = author?.badgeColor ?? (authorVerified ? "blue" : "none")
        let createdAt = o["created_at"] as? String

        return Post(
            id: o["id"] as? String ?? UUID().uuidString,
            authorId: authorId,
            authorName: author?.displayName ?? (o["author_name"] as? String ?? "Kullanıcı"),
            authorUsername: author?.username ?? (o["author_username"] as? String ?? "kullanici"),
            authorAvatarUrl: author?.avatarUrl ?? (o["author_avatar_url"] as? String),
            authorVerified: authorVerified,
            authorBadgeColor: authorBadge,
            content: o["content"] as? String ?? "",
            originalContent: o["original_content"] as? String,
            sourceLanguage: o["source_language"] as? String,
            timeAgo: Self.formatRelativeTime(createdAt),
            mediaUrl: (o["media_url"] as? String).flatMap { $0.isEmpty ? nil : $0 },
            isVideo: o["is_video"] as? Bool ?? false,
            videoDuration: o["video_duration"] as? String,
            replyCount: o["reply_count"] as? Int ?? 0,
            repostCount: o["repost_count"] as? Int ?? 0,
            likeCount: o["like_count"] as? Int ?? 0,
            viewCount: o["view_count"] as? Int ?? 0,
            isLiked: false,
            isReposted: false,
            isBookmarked: false,
            isReply: o["is_reply"] as? Bool ?? false,
            isPinned: o["is_pinned"] as? Bool ?? false,
            replyToUsername: o["reply_to_username"] as? String,
            replyToPostId: o["reply_to_post_id"] as? String,
            quotedPostBox: nil,
            communityName: o["community_name"] as? String,
            category: o["category"] as? String ?? "Gündem",
            repostedByName: nil,
            postType: o["post_type"] as? String ?? "post",
            repostedPostId: o["reposted_post_id"] as? String,
            replyAudience: o["reply_audience"] as? String ?? "everyone",
            isAd: o["is_ad"] as? Bool ?? false,
            createdAtIso: createdAt,
            musicProvider: o["music_provider"] as? String,
            musicTitle: o["music_title"] as? String,
            musicArtist: o["music_artist"] as? String,
            musicCoverUrl: o["music_cover_url"] as? String,
            musicUrl: o["music_url"] as? String,
            youtubeVideoId: o["youtube_video_id"] as? String
        )
    }

    private func parseOAuthClient(_ o: [String: Any]) -> OAuthClient {
        let uris: [String] = {
            if let arr = o["redirect_uris"] as? [String] { return arr }
            if let single = o["redirect_uri"] as? String, !single.isEmpty { return [single] }
            return []
        }()
        return OAuthClient(
            id: o["id"] as? String ?? UUID().uuidString,
            ownerId: o["owner_id"] as? String ?? "",
            appName: o["app_name"] as? String ?? "",
            siteUrl: o["site_url"] as? String ?? "",
            redirectUris: uris,
            clientId: o["client_id"] as? String ?? "",
            clientSecret: o["client_secret"] as? String ?? "",
            isActive: o["is_active"] as? Bool ?? true,
            createdAtLabel: Self.formatJoinedDate(o["created_at"] as? String)
        )
    }

    static func normalizeBirthDateForPostgres(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let isoParts = trimmed.split(separator: "-")
        if isoParts.count == 3, isoParts[0].count == 4,
           let y = Int(isoParts[0]), let m = Int(isoParts[1]), let d = Int(isoParts[2]) {
            return String(format: "%04d-%02d-%02d", y, min(max(m, 1), 12), min(max(d, 1), 31))
        }
        let dmy = trimmed.replacingOccurrences(of: "/", with: ".").replacingOccurrences(of: "-", with: ".").split(separator: ".")
        if dmy.count == 3, dmy[2].count == 4,
           let d = Int(dmy[0]), let m = Int(dmy[1]), let y = Int(dmy[2]) {
            return String(format: "%04d-%02d-%02d", y, min(max(m, 1), 12), min(max(d, 1), 31))
        }
        let spaceParts = trimmed.split(separator: " ")
        if spaceParts.count == 3, let d = Int(spaceParts[0]), let y = Int(spaceParts[2]) {
            let monthMap: [String: Int] = [
                "ocak": 1, "şubat": 2, "subat": 2, "mart": 3, "nisan": 4,
                "mayıs": 5, "mayis": 5, "haziran": 6, "temmuz": 7,
                "ağustos": 8, "agustos": 8, "eylül": 9, "eylul": 9,
                "ekim": 10, "kasım": 11, "kasim": 11, "aralık": 12, "aralik": 12
            ]
            if let m = monthMap[String(spaceParts[1]).lowercased()] {
                return String(format: "%04d-%02d-%02d", y, m, min(max(d, 1), 31))
            }
        }
        return nil
    }

    static func parseIsoDate(_ iso: String?) -> Date? {
        guard let iso, !iso.isEmpty else { return nil }
        let f1 = ISO8601DateFormatter()
        f1.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f1.date(from: iso) { return d }
        let f2 = ISO8601DateFormatter()
        f2.formatOptions = [.withInternetDateTime]
        return f2.date(from: iso)
    }

    static func formatRelativeTime(_ iso: String?) -> String {
        guard let date = parseIsoDate(iso) else { return "Az önce" }
        let sec = Int(Date().timeIntervalSince(date))
        if sec < 60 { return "Az önce" }
        let min = sec / 60
        if min < 60 { return "\(min) dk" }
        let hr = min / 60
        if hr < 24 { return "\(hr) sa" }
        let days = hr / 24
        if days < 7 { return "\(days) g" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "tr_TR")
        df.dateFormat = "d MMM"
        return df.string(from: date)
    }

    static func formatClockTime(_ iso: String?) -> String {
        let date = parseIsoDate(iso) ?? Date()
        let df = DateFormatter()
        df.locale = Locale(identifier: "tr_TR")
        df.dateFormat = "HH:mm"
        return df.string(from: date)
    }

    static func formatJoinedDate(_ iso: String?) -> String {
        guard let date = parseIsoDate(iso) else { return "2026" }
        let df = DateFormatter()
        df.locale = Locale(identifier: "tr_TR")
        df.dateFormat = "MMMM yyyy"
        return df.string(from: date)
    }
}
