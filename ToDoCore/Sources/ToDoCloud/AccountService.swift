import Foundation
import Observation
import Supabase
import ToDoCore

/// Sign-in by email: Supabase sends a sign-in link that opens ToDo (uz.jasmina.todo://login).
/// A 6-digit code also works when the project's email template includes it.
/// The session is kept in the Keychain by supabase-swift.
@MainActor @Observable
public final class AccountService {
    public enum State: Equatable {
        case unavailable                  // no Supabase.plist: the app works offline only
        case signedOut
        case codeSent(email: String)
        case signedIn(email: String)
    }

    public private(set) var state: State
    public private(set) var busy = false
    /// A `Lang` key for the last error, or nil.
    public private(set) var errorKey: String?
    public private(set) var userID: UUID?
    let client: SupabaseClient?

    public init(config: CloudConfig?, storageKey: String = "todo.auth") {
        guard let config else { client = nil; state = .unavailable; return }
        let c = SupabaseClient(
            supabaseURL: config.url, supabaseKey: config.publishableKey,
            options: .init(auth: .init(storage: KeychainLocalStorage(service: "uz.jasmina.ToDo"),
                                       storageKey: storageKey, emitLocalSessionAsInitialSession: true)))
        client = c
        if let user = c.auth.currentUser {
            state = .signedIn(email: user.email ?? "")
            userID = user.id
        } else {
            state = .signedOut
        }
        // The server can end the session (token revoked, user removed): follow it.
        Task { [weak self] in
            for await (event, _) in c.auth.authStateChanges {
                self?.handle(event)
            }
        }
    }

    func handle(_ event: AuthChangeEvent) {
        if event == .signedOut, case .signedIn = state {
            userID = nil
            state = .signedOut
        }
    }

    /// The sign-in screen shown when ToDo opens: until the person signs in or chooses to go on without an account.
    public nonisolated static func needsWelcome(_ state: State, skipped: Bool) -> Bool {
        guard !skipped else { return false }
        switch state {
        case .signedOut, .codeSent: return true
        case .signedIn, .unavailable: return false
        }
    }

    /// Where the emailed link sends the browser back: ToDo's own URL scheme.
    public static let redirectURL = URL(string: "uz.jasmina.todo://login")!

    public static func isSignInLink(_ url: URL) -> Bool {
        url.scheme == redirectURL.scheme && url.host() == redirectURL.host()
    }

    /// Finishes sign-in from the emailed link opened on this Mac.
    public func signIn(from url: URL) async {
        guard Self.isSignInLink(url), let client else { return }
        await run {
            let session = try await client.auth.session(from: url)
            self.userID = session.user.id
            self.state = .signedIn(email: session.user.email ?? "")
        }
    }

    /// True for "no connection"-type failures, so the UI can say "check your internet" only then.
    public static func isNetwork(_ error: Error) -> Bool { error is URLError }

    /// The sync backend, available only while signed in.
    public var backend: SyncBackend? {
        guard case .signedIn = state, let client else { return nil }
        return SupabaseBackend(client: client)
    }

    public static func normalized(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func looksValid(_ email: String) -> Bool {
        email.wholeMatch(of: /[^@\s]+@[^@\s]+\.[^@\s]+/) != nil
    }

    public func sendCode(to raw: String) async {
        let email = Self.normalized(raw)
        guard let client else { return }
        guard Self.looksValid(email) else { errorKey = "Email noto'g'ri"; return }
        await run {
            try await client.auth.signInWithOTP(email: email, redirectTo: Self.redirectURL, shouldCreateUser: true)
            self.state = .codeSent(email: email)
        }
    }

    public func verify(code raw: String) async {
        guard case .codeSent(let email) = state, let client else { return }
        let code = raw.filter(\.isNumber)
        guard code.count == 6 else { errorKey = "Kod noto'g'ri yoki eskirgan"; return }
        await run {
            let res = try await client.auth.verifyOTP(email: email, token: code, type: .email)
            self.userID = res.user.id
            self.state = .signedIn(email: res.user.email ?? email)
        }
    }

    #if DEBUG
    /// Debug snapshots only: show a given state without a network.
    public func debugShow(_ state: State, error: String? = nil) { self.state = state; errorKey = error }
    #endif

    /// Back to the email field, e.g. to fix a typo.
    public func startOver() { state = client == nil ? .unavailable : .signedOut; errorKey = nil }

    public func signOut() async {
        guard let client else { return }
        try? await client.auth.signOut(scope: .local)
        userID = nil
        state = .signedOut
        errorKey = nil
    }

    private func run(_ work: () async throws -> Void) async {
        busy = true; errorKey = nil
        defer { busy = false }
        do { try await work() } catch { errorKey = Self.key(for: error) }
    }

    static func key(for error: Error) -> String {
        if isNetwork(error) { return "Internet yo'q" }
        if let e = error as? AuthError {
            switch e.errorCode {
            case .otpExpired, .invalidCredentials: return "Kod noto'g'ri yoki eskirgan"
            case .validationFailed, .emailAddressNotAuthorized: return "Email noto'g'ri"
            case .overEmailSendRateLimit, .overRequestRateLimit: return "Juda ko'p urinish. Birozdan keyin qayta urining"
            default: break
            }
        }
        return "Xatolik yuz berdi. Qayta urinib ko'ring"
    }
}
