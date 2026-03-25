import Foundation
import Observation
import Supabase
import OneSignalFramework

@MainActor
@Observable
final class AuthManager {
    static let shared = AuthManager()

    var session: Session?
    var profile: Profile?
    var isLoading = false

    private init() {}

    var isAuthenticated: Bool {
        session != nil
    }

    var isAdmin: Bool {
        profile?.isAdmin == true
    }

    func restoreSession() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let currentSession = try await SupabaseManager.shared.auth.session
            session = currentSession
            try await fetchProfile()
            syncOneSignalUser()
        } catch {
            session = nil
            profile = nil
        }
    }

    func signIn(email: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }

        let response = try await SupabaseManager.shared.auth.signIn(
            email: email,
            password: password
        )

        session = response
        try await fetchProfile()
        syncOneSignalUser()
    }

    func signUp(email: String, password: String) async throws {
        isLoading = true
        defer { isLoading = false }

        _ = try await SupabaseManager.shared.auth.signUp(
            email: email,
            password: password
        )
    }

    func sendPhoneCode(phone: String) async throws {
        isLoading = true
        defer { isLoading = false }

        try await SupabaseManager.shared.auth.signInWithOTP(
            phone: phone
        )
    }

    func verifyPhoneCode(phone: String, code: String) async throws {
        isLoading = true
        defer { isLoading = false }

        let response = try await SupabaseManager.shared.auth.verifyOTP(
            phone: phone,
            token: code,
            type: .sms
        )

        guard let newSession = response.session else {
            throw NSError(
                domain: "AuthManager",
                code: 1001,
                userInfo: [NSLocalizedDescriptionKey: "Nie udało się utworzyć sesji po weryfikacji kodu"]
            )
        }

        session = newSession
        try await fetchProfile()
        syncOneSignalUser()
    }

    func signInWithApple(idToken: String, nonce: String) async throws {
        isLoading = true
        defer { isLoading = false }

        let newSession = try await SupabaseManager.shared.auth.signInWithIdToken(
            credentials: OpenIDConnectCredentials(
                provider: .apple,
                idToken: idToken,
                nonce: nonce
            )
        )

        session = newSession
        try await fetchProfile()
        syncOneSignalUser()
    }

    func signOut() async {
        do {
            try await SupabaseManager.shared.auth.signOut()
        } catch {
            print("Sign out error:", error.localizedDescription)
        }

        OneSignal.logout()

        session = nil
        profile = nil
    }

    func fetchProfile() async throws {
        guard let userID = session?.user.id else { return }

        let profile: Profile = try await SupabaseManager.shared
            .from("profiles")
            .select()
            .eq("id", value: userID)
            .single()
            .execute()
            .value

        self.profile = profile
    }

    private func syncOneSignalUser() {
        let externalId = profile?.id.uuidString ?? session?.user.id.uuidString

        guard let externalId, !externalId.isEmpty else { return }

        OneSignal.login(externalId)

        var tags: [String: String] = [:]

        if let phone = session?.user.phone, !phone.isEmpty {
            tags["has_phone"] = "true"
        }

        if let email = session?.user.email, !email.isEmpty {
            tags["has_email"] = "true"
        }

        tags["role"] = isAdmin ? "admin" : "customer"
        tags["language"] = Locale.current.language.languageCode?.identifier ?? "unknown"

        OneSignal.User.addTags(tags)
    }
}
