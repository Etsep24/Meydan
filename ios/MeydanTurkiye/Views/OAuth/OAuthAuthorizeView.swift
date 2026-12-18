import SwiftUI

struct OAuthAuthorizeView: View {
    @Environment(\.meydanPalette) private var palette
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let request: PendingOAuthRequest

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()

            LiquidGlassCard(elevated: true, padding: 20) {
                VStack(spacing: 16) {
                    HStack(spacing: 10) {
                        MeydanLogo(size: 32, showBadgeBackground: true)
                        Text("Meydan ile Giriş Yap")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(palette.textPrimary)
                    }

                    if request.isLoading {
                        ProgressView("Uygulama doğrulanıyor...")
                            .padding(.vertical, 16)
                    } else if let err = request.errorMessage, !err.isEmpty {
                        Text(err)
                            .font(.system(size: 14))
                            .foregroundStyle(MeydanColors.crimson)
                            .multilineTextAlignment(.center)
                        LiquidOutlinedCapsuleButton(title: "Kapat") {
                            store.pendingOAuthRequest = nil
                        }
                    } else if let client = request.client {
                        VStack(spacing: 8) {
                            Text(client.appName)
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(palette.textPrimary)
                            Text(client.siteUrl)
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.textSecondary)
                        }

                        LiquidGlassCard(padding: 12) {
                            HStack(spacing: 10) {
                                UserAvatar(name: currentUser.displayName, avatarUrl: currentUser.avatarUrl, size: 38)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(currentUser.displayName)
                                        .font(.system(size: 14, weight: .bold))
                                    Text("@\(currentUser.username)")
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(palette.textSecondary)
                                }
                                Spacer()
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Label("Profil adı ve kullanıcı adını okuma", systemImage: "checkmark.circle.fill")
                            Label("Onay rozeti ve avatar bilgisini görme", systemImage: "checkmark.circle.fill")
                        }
                        .font(.system(size: 13))
                        .foregroundStyle(palette.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(spacing: 10) {
                            LiquidCapsuleButton(
                                title: "Yetki Ver ve Devam Et",
                                isEnabled: request.isRedirectValidated,
                                isLoading: request.isSubmitting
                            ) {
                                store.approveOAuth { target in openURL(target) }
                            }

                            LiquidOutlinedCapsuleButton(title: "İptal Et", textColor: MeydanColors.crimson) {
                                store.denyOAuth { target in openURL(target) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
        }
    }
}
