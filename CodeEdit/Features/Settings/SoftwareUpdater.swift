//
//  SoftwareUpdater.swift
//  CodeEdit
//
//  Created by Austin Condiff on 9/19/22.
//

import Foundation
import Sparkle

class SoftwareUpdater: NSObject, ObservableObject, SPUUpdaterDelegate, @unchecked Sendable {
    private var updater: SPUUpdater?
    private var automaticallyChecksForUpdatesObservation: NSKeyValueObservation?
    private var lastUpdateCheckDateObservation: NSKeyValueObservation?

    /// Guarded by `appcastURLLock` because the value is written on the main actor after the release lookup
    /// and read by Sparkle from the updater delegate callback. `nil` means "let Sparkle use the Info.plist feed".
    private let appcastURLLock = NSLock()
    private var storedAppcastURL: URL?

    private var appcastURL: URL? {
        get {
            appcastURLLock.lock()
            defer { appcastURLLock.unlock() }
            return storedAppcastURL
        }
        set {
            appcastURLLock.lock()
            defer { appcastURLLock.unlock() }
            storedAppcastURL = newValue
        }
    }

    @Published var automaticallyChecksForUpdates = false {
        didSet {
            updater?.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        }
    }

    @Published var lastUpdateCheckDate: Date?

    @Published var includePrereleaseVersions = true {
        didSet {
            UserDefaults.standard.setValue(includePrereleaseVersions, forKey: "includePrereleaseVersions")
        }
    }

    private var feedURLTask: Task<(), Never>?

    private func setFeedURL() async {
        let url = URL(string: "https://api.github.com/repos/CodeEditApp/CodeEdit/releases/latest")!
        let request = URLRequest(url: url)
        guard let data = try? await URLSession.shared.data(for: request),
              let result = try? JSONDecoder().decode(GHAPIResult.self, from: data.0) else {
            // No release lookup: keep `appcastURL` unset so Sparkle falls back to the Info.plist feed.
            return
        }
        await MainActor.run {
            appcastURL = URL(
                string: "https://github.com/CodeEditApp/CodeEdit/releases/download/\(result.tagName)/appcast.xml"
            )!
        }
    }

    override init() {
        super.init()
        updater = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: self,
            userDriverDelegate: nil
        ).updater

        // Releases before the Sparkle 2.10 migration persisted the feed URL through `setFeedURL`,
        // which now conflicts with ``feedURLString(for:)``. Clear it once so the delegate wins.
        updater?.clearFeedURLFromUserDefaults()

        feedURLTask = Task {
            await setFeedURL()
        }

        automaticallyChecksForUpdatesObservation = updater?.observe(
            \.automaticallyChecksForUpdates,
            options: [.initial, .new, .old],
            changeHandler: { [unowned self] updater, change in
                guard change.newValue != change.oldValue else { return }
                self.automaticallyChecksForUpdates = updater.automaticallyChecksForUpdates
            }
        )

        lastUpdateCheckDateObservation = updater?.observe(
            \.lastUpdateCheckDate,
            options: [.initial, .new, .old],
            changeHandler: { [unowned self] updater, _ in
                self.lastUpdateCheckDate = updater.lastUpdateCheckDate
            }
        )

        includePrereleaseVersions = UserDefaults.standard.bool(forKey: "includePrereleaseVersions")
    }

    deinit {
        feedURLTask?.cancel()
    }

    func allowedChannels(for updater: SPUUpdater) -> Set<String> {
        // TODO: Uncomment when production build is released. 
        // if includePrereleaseVersions {
        return ["dev"]
        // }
        // return []
    }

    func feedURLString(for updater: SPUUpdater) -> String? {
        appcastURL?.absoluteString
    }

    func checkForUpdates() {
        updater?.checkForUpdates()
    }

    private struct GHAPIResult: Codable {
        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
        }

        var tagName: String
    }
}
