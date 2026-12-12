import AppKit
import Observation
import ToDoCore
import ToDoCloud

/// Runs the sync engine at the right moments: at launch, 2 s after a change, every minute while
/// open, and when the Mac wakes. Does nothing unless the user is signed in.
@MainActor @Observable
final class SyncCoordinator {
    let account: AccountService
    private let model: AppModel
    private let cursorPrefix: String
    private(set) var lastSync: Date?
    private(set) var lastError = false
    /// The last failure was a connection problem (otherwise a server or sign-in problem).
    private(set) var lastErrorIsNetwork = false
    private(set) var running = false
    /// Called after data from another Mac was applied (reminders follow).
    var onRemoteChange: (() -> Void)?

    @ObservationIgnored private var engine: SyncEngine?
    @ObservationIgnored private var engineUser: UUID?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var debounce: Task<Void, Never>?
    @ObservationIgnored private var again = false

    init(account: AccountService, model: AppModel, cursorPrefix: String = "todo.sync.cursor") {
        self.account = account; self.model = model; self.cursorPrefix = cursorPrefix
    }

    func start() {
        guard timer == nil, account.state != .unavailable else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            MainActor.assumeIsolated { self.syncNow() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { self.syncNow() }
        }
        syncNow()
    }

    /// Local data changed: sync shortly, so a burst of edits (typing a note) becomes one round.
    func changed() {
        debounce?.cancel()
        debounce = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.syncNow()
        }
    }

    func syncNow() {
        guard let backend = account.backend, let user = account.userID else { return }
        if running { again = true; return }
        if engineUser != user {
            let e = SyncEngine(store: model.store, backend: backend, cursorKey: "\(cursorPrefix).\(user)")
            // First sign-in on this Mac, or another account: upload what is here (nothing is lost).
            let lastUserKey = "\(cursorPrefix).lastUser"
            if UserDefaults.standard.string(forKey: lastUserKey) != user.uuidString {
                e.markAllDirty()
                UserDefaults.standard.set(user.uuidString, forKey: lastUserKey)
            }
            engine = e
            engineUser = user
        }
        guard let engine else { return }
        running = true
        Task {
            do {
                if try await engine.syncOnce() {
                    model.reloadAfterSync()
                    onRemoteChange?()
                }
                lastSync = .now
                lastError = false
            } catch {
                lastError = true
                lastErrorIsNetwork = AccountService.isNetwork(error)
            }
            running = false
            if again { again = false; syncNow() }
        }
    }

    func signedOut() {
        engine = nil; engineUser = nil; lastSync = nil; lastError = false
    }
}
