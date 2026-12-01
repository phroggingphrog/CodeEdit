//
//  SoftwareUpdater.swift
//  CodeEdit
//
//  Created by Austin Condiff on 9/19/22.
//

import Foundation
import Sparkle

@MainActor
final class SoftwareUpdater: NSObject, ObservableObject, SPUUpdaterDelegate {
    static let shared = SoftwareUpdater()

    private var controller: SPUStandardUpdaterController?
    private var automaticallyChecksForUpdatesObservation: NSKeyValueObservation?
    private var lastUpdateCheckDateObservation: NSKeyValueObservation?
    private var appcastURL: URL?

    @Published var automaticallyChecksForUpdates = false {
        didSet {
            guard let updater = controller?.updater,
                  updater.automaticallyChecksForUpdates != automaticallyChecksForUpdates else { return }
            updater.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        }
    }

    @Published var lastUpdateCheckDate: Date?

    @Published var includePrereleaseVersions = true {
        didSet {
            UserDefaults.standard.setValue(includePrereleaseVersions, forKey: "includePrereleaseVersions")
        }
    }

    private func loadFeedURL() async {
        let url = URL(string: "https://api.github.com/repos/CodeEditApp/CodeEdit/releases/latest")!
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let result = try? JSONDecoder().decode(GHAPIResult.self, from: data) else { return }
        appcastURL = URL(string: "https://github.com/CodeEditApp/CodeEdit/releases/download/")?
            .appendingPathComponent(result.tagName)
            .appendingPathComponent("appcast.xml")
    }

    override private init() {
        super.init()
        let controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: self,
            userDriverDelegate: nil
        )
        self.controller = controller
        let updater = controller.updater

        // Earlier releases persisted a feed override through the old Sparkle API.
        updater.clearFeedURLFromUserDefaults()
        includePrereleaseVersions = UserDefaults.standard.bool(forKey: "includePrereleaseVersions")
        automaticallyChecksForUpdates = updater.automaticallyChecksForUpdates
        lastUpdateCheckDate = updater.lastUpdateCheckDate

        automaticallyChecksForUpdatesObservation = updater.observe(
            \.automaticallyChecksForUpdates
        ) { [weak self] _, _ in
            Task { @MainActor in
                guard let self, let updater = self.controller?.updater,
                      self.automaticallyChecksForUpdates != updater.automaticallyChecksForUpdates else { return }
                self.automaticallyChecksForUpdates = updater.automaticallyChecksForUpdates
            }
        }
        lastUpdateCheckDateObservation = updater.observe(\.lastUpdateCheckDate) { [weak self] _, _ in
            Task { @MainActor in
                self?.lastUpdateCheckDate = self?.controller?.updater.lastUpdateCheckDate
            }
        }
        controller.startUpdater()
        Task { [weak self] in await self?.loadFeedURL() }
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
        controller?.checkForUpdates(nil)
    }

    private struct GHAPIResult: Codable {
        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
        }

        var tagName: String
    }
}
