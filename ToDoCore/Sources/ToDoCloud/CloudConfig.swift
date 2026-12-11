import Foundation

/// Where the user's Supabase project lives. Read from Supabase.plist (keys `URL`, `PublishableKey`).
public struct CloudConfig: Sendable, Equatable {
    public let url: URL
    public let publishableKey: String

    public init(url: URL, publishableKey: String) {
        self.url = url; self.publishableKey = publishableKey
    }

    /// nil when the file is missing, a key is empty, or the URL is not https.
    public static func load(from file: URL?) -> CloudConfig? {
        guard let file, let data = try? Data(contentsOf: file),
              let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let raw = (dict["URL"] as? String)?.trimmingCharacters(in: .whitespaces),
              let url = URL(string: raw), url.scheme == "https", url.host != nil,
              let key = (dict["PublishableKey"] as? String)?.trimmingCharacters(in: .whitespaces), !key.isEmpty
        else { return nil }
        return CloudConfig(url: url, publishableKey: key)
    }
}
