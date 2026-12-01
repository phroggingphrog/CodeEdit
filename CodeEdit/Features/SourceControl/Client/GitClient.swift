//
//  GitClient.swift
//  CodeEdit
//
//  Created by Matthijs Eikelenboom on 26/11/2022.
//

import Combine
import Foundation
import OSLog

class GitClient: @unchecked Sendable {
    enum GitClientError: Error {
        case outputError(String)
        case notGitRepository
        case failedToDecodeURL
        case noRemoteConfigured
        /// Git could not be found or started at all.
        case gitUnavailable
        /// Apple's `/usr/bin/git` shim cannot run inside the app sandbox, see ``GitExecutableResolver``.
        case gitNotRunnableInSandbox
        // Status parsing
        case statusParseEarlyEnd
        case invalidStatus(_ char: Character)
        case statusInvalidChangeType(_ type: Character)

        var description: String {
            switch self {
            case .outputError(let string): string
            case .notGitRepository: "Not a git repository"
            case .failedToDecodeURL: "Failed to decode URL"
            case .noRemoteConfigured: "No remote configured"
            case .gitUnavailable:
                """
                CodeEdit could not find a usable Git installation. Install Git, for example with \
                `brew install git`, and try again.
                """
            case .gitNotRunnableInSandbox:
                """
                CodeEdit could not run Git. The Git that macOS provides at \(GitExecutableResolver.systemGitPath) \
                cannot run inside an app sandbox. Install Git, for example with `brew install git`, and CodeEdit \
                will use that installation automatically.
                """
            case .statusParseEarlyEnd: "Invalid status, found end of string too early"
            case let .invalidStatus(char): "Invalid status received: \(char)"
            case let .statusInvalidChangeType(char): "Status invalid change type: \(char)"
            }
        }
    }

    let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "GitClient")

    internal let directoryURL: URL
    internal let shellClient: ShellClient

    /// The Git binary to run. `nil` falls back to whatever `git` the shell finds on `PATH`.
    internal let gitExecutable: String?

    private let configClient: GitConfigClient

    init(
        directoryURL: URL,
        shellClient: ShellClient,
        gitExecutable: String? = GitExecutableResolver.resolve()
    ) {
        self.directoryURL = directoryURL
        self.shellClient = shellClient
        self.gitExecutable = gitExecutable
        self.configClient = GitConfigClient(projectURL: directoryURL, shellClient: shellClient)
    }

    func getConfig<T: GitConfigRepresentable>(key: String) async throws -> T? {
        return try await configClient.get(key: key, global: false)
    }

    func setConfig<T: GitConfigRepresentable>(key: String, value: T) async {
        await configClient.set(key: key, value: value, global: false)
    }

    /// Runs a git command, it will prepend the command with `cd <directoryURL>;git`,
    /// If you need to run "git checkout", pass "checkout" as the command parameter
    internal func run(_ command: String) async throws -> String {
        let output = try shellClient.run(generateCommand(command))
        return try processCommonErrors(output)
    }

    internal typealias LiveCommandStream = AsyncThrowingMapSequence<AsyncThrowingStream<String, Error>, String>

    /// Runs a git command in same way as `run`, but returns a async stream of the output
    internal func runLive(_ command: String) -> LiveCommandStream {
        return runLive(customCommand: generateCommand(command))
    }

    /// Here you can run a custom command, this is needed for git clone
    internal func runLive(customCommand: String) -> LiveCommandStream {
        return shellClient
            .runAsync(customCommand)
            .map { output in
                return try self.processCommonErrors(output)
            }
    }

    private func generateCommand(_ command: String) -> String {
        GitExecutableResolver.command(command, in: directoryURL, executable: gitExecutable)
    }

    func processCommonErrors(_ output: String) throws -> String {
        if output.contains("cannot be used within an App Sandbox") {
            throw GitClientError.gitNotRunnableInSandbox
        }

        if output.contains("command not found: git") || output.contains("git: not found") {
            throw GitClientError.gitUnavailable
        }

        if output.contains("fatal: not a git repository") {
            throw GitClientError.notGitRepository
        }

        if output.contains("fatal: No remote configured") {
            throw GitClientError.noRemoteConfigured
        }

        if output.hasPrefix("fatal:") {
            throw GitClientError.outputError(output)
        }

        return output
    }
}
