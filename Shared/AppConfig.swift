import Foundation

enum AppConfig {
    /// Change this if you enable App Groups with a paid Apple Developer account.
    /// With a free Apple ID (Personal Team), the app automatically falls back to local storage
    /// so both the App and all Lock Screen / Home Screen Widgets still work without signing errors.
    static let appGroupID = "group.com.shuweichou.widgetvocab"
    static let urlScheme = "widgetvocab"

    /// Returns the App Group container URL if the App Groups entitlement is active, else nil.
    static var sharedContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    static var isAppGroupAvailable: Bool {
        sharedContainerURL != nil
    }
}
