//
//  AppLinks.swift
//  Moodlet
//
//  External links shown in Settings and on every paywall.
//

import Foundation

enum AppLinks {
    static let terms = URL(string: "https://yourfutureself.is/terms")!
    static let privacy = URL(string: "https://yourfutureself.is/privacy")!

    // Crisis resources
    /// US 988 Suicide & Crisis Lifeline (call or text).
    static let call988 = URL(string: "tel:988")!
    static let text988 = URL(string: "sms:988")!
    /// International directory of free, confidential helplines.
    static let findAHelpline = URL(string: "https://findahelpline.com")!
    static let manageSubscriptions = URL(string: "https://apps.apple.com/account/subscriptions")!
}

enum AppInfo {
    /// Marketing version and build from the bundle, e.g. "1.0 (1)".
    static var versionString: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }
}
