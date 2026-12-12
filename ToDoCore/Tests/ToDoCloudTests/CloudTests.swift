import Foundation
import Testing
import PostgREST
@testable import ToDoCloud
import ToDoCore

struct CloudConfigTests {
    func write(_ dict: [String: Any]) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("cfg-\(UUID()).plist")
        try PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0).write(to: url)
        return url
    }

    @Test func validPlistLoads() throws {
        let cfg = CloudConfig.load(from: try write(["URL": "https://abc.supabase.co", "PublishableKey": "sb_publishable_x"]))
        #expect(cfg?.url.host == "abc.supabase.co" && cfg?.publishableKey == "sb_publishable_x")
    }

    @Test func badPlistsAreNil() throws {
        #expect(CloudConfig.load(from: URL(fileURLWithPath: "/nope.plist")) == nil)
        #expect(CloudConfig.load(from: nil) == nil)
        #expect(CloudConfig.load(from: try write(["URL": "https://abc.supabase.co", "PublishableKey": ""])) == nil)
        #expect(CloudConfig.load(from: try write(["URL": "http://abc.supabase.co", "PublishableKey": "k"])) == nil)
        #expect(CloudConfig.load(from: try write(["PublishableKey": "k"])) == nil)
    }
}

struct RowCodingTests {
    @Test func taskRowSnakeCase() throws {
        let row = TaskRow(id: UUID(), title: "Kitob", day: "2026-12-11", minutes: 540, important: true,
                          repeatRule: "daily", reminder: "atTime", icon: "📚", color: "pink", duration: 30,
                          createdAt: Date(timeIntervalSince1970: 1_800_000_000.123),
                          deleted: false, clientUpdatedAt: Date(timeIntervalSince1970: 1_800_000_100.456))
        let data = try PostgrestClient.Configuration.jsonEncoder.encode(row)
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["repeat_rule"] as? String == "daily")
        #expect(json["client_updated_at"] is String && json["created_at"] is String)
        let back = try PostgrestClient.Configuration.jsonDecoder.decode(TaskRow.self, from: data)
        #expect(back.id == row.id)
        #expect(back.title == row.title)
        #expect(back.day == row.day)
        let drift = abs(back.clientUpdatedAt.timeIntervalSince(row.clientUpdatedAt))
        #expect(drift < 0.001)
    }

    @Test func serverRowWithMicrosecondsDecodes() throws {
        let json = #"{"task_id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","day":"2026-12-11","done":false,"client_updated_at":"2026-12-11T10:00:00.123456+00:00","updated_at":"2026-12-11T10:00:01.5+00:00","user_id":"6F9619FF-8B86-D011-B42D-00C04FC964FF"}"#
        let s = try PostgrestClient.Configuration.jsonDecoder.decode(Stamped<CompletionRow>.self, from: Data(json.utf8))
        #expect(s.row.done == false && s.row.day == "2026-12-11")
        #expect(s.updatedAt > s.row.clientUpdatedAt)
    }
}

@MainActor
struct AccountServiceTests {
    @Test func noConfigIsUnavailable() {
        #expect(AccountService(config: nil).state == .unavailable)
    }

    @Test func recognisesOnlyItsOwnSignInLink() {
        #expect(AccountService.redirectURL.absoluteString == "uz.jasmina.todo://login")
        #expect(AccountService.isSignInLink(URL(string: "uz.jasmina.todo://login?code=abc")!))
        #expect(AccountService.isSignInLink(URL(string: "uz.jasmina.todo://login#access_token=x")!))
        #expect(!AccountService.isSignInLink(URL(string: "https://example.com/login?code=abc")!))
        #expect(!AccountService.isSignInLink(URL(string: "uz.jasmina.todo://other")!))
    }

    @Test func foreignLinkDoesNothing() async {
        let svc = AccountService(config: CloudConfig(url: URL(string: "https://127.0.0.1:9")!, publishableKey: "k"),
                                 storageKey: "test-\(UUID())")
        await svc.signIn(from: URL(string: "https://example.com/?code=1")!)
        #expect(svc.state == .signedOut && svc.errorKey == nil)
    }

    @Test func serverSignOutShowsSignedOut() {
        let svc = AccountService(config: CloudConfig(url: URL(string: "https://127.0.0.1:9")!, publishableKey: "k"),
                                 storageKey: "test-\(UUID())")
        svc.debugShow(.signedIn(email: "a@b.uz"))
        svc.handle(.signedOut)
        #expect(svc.state == .signedOut && svc.userID == nil)
        #expect(AccountService.isNetwork(URLError(.notConnectedToInternet)))
        #expect(!AccountService.isNetwork(CocoaError(.fileNoSuchFile)))
    }

    @Test func badEmailNeedsNoNetwork() async {
        let svc = AccountService(config: CloudConfig(url: URL(string: "https://127.0.0.1:9")!, publishableKey: "k"),
                                 storageKey: "test-\(UUID())")
        await svc.sendCode(to: "abc")
        #expect(svc.errorKey == "Email noto'g'ri")
        #expect(svc.state == .signedOut)
        #expect(AccountService.normalized(" Ali@Mail.UZ ") == "ali@mail.uz")
    }
}

struct CursorFilterTests {
    @Test func filterValueIsAFullTimestamp() {
        let d = Date(timeIntervalSince1970: 1_797_000_000.5)
        let s = SupabaseBackend.filterValue(d)
        #expect(s.hasPrefix("2026-") && s.contains("T") && s.hasSuffix("Z"))
        #expect(s.contains(".500"))
    }
}

struct WelcomeGateTests {
    @Test func showsOnlyWhileSignedOutAndNotSkipped() {
        #expect(AccountService.needsWelcome(.signedOut, skipped: false))
        #expect(AccountService.needsWelcome(.codeSent(email: "a@b.uz"), skipped: false))
        #expect(!AccountService.needsWelcome(.signedOut, skipped: true))
        #expect(!AccountService.needsWelcome(.signedIn(email: "a@b.uz"), skipped: false))
        #expect(!AccountService.needsWelcome(.unavailable, skipped: false))
    }
}
