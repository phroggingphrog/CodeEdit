//
//  GitClientTests.swift
//  CodeEditTests
//
//  Created by Khan Winter on 9/11/25.
//

import Foundation
import Testing
@testable import CodeEdit

@Suite
struct GitClientTests {
    @Test
    func statusParseNullAtEnd() throws {
        try withTempDir { dirURL in
            // swiftlint:disable:next line_length
            let string = "1 .M N... 100644 100644 100644 eaef31cfa2a22418c00d7477da0b7151d122681e eaef31cfa2a22418c00d7477da0b7151d122681e CodeEdit/Features/SourceControl/Client/GitClient+Status.swift\01 AM N... 000000 100644 100644 0000000000000000000000000000000000000000 e0f5ce250b32cf6610a284b7a33ac114079f5159 CodeEditTests/Features/SourceControl/GitClientTests.swift\0"
            let client = GitClient(directoryURL: dirURL, shellClient: .live())
            let status = try client.parseStatusString(string)

            #expect(status.changedFiles.count == 2)
            // No null string at the end
            #expect(status.changedFiles[0].fileURL.lastPathComponent == "GitClient+Status.swift")
            #expect(status.changedFiles[1].fileURL.lastPathComponent == "GitClientTests.swift")
        }
    }

    @Test
    func commandsUseTheResolvedGitExecutable() async throws {
        let shellClient = RecordingShellClient()
        let client = GitClient(
            directoryURL: URL(filePath: "/tmp/Some Repo"),
            shellClient: shellClient,
            gitExecutable: "/opt/My Tools/bin/git"
        )

        _ = try await client.run("status -z --porcelain=2 -u")

        #expect(shellClient.commands == ["cd \"/tmp/Some Repo\";'/opt/My Tools/bin/git' status -z --porcelain=2 -u"])
    }

    @Test
    func configCommandsUseTheResolvedGitExecutable() async {
        let shellClient = RecordingShellClient()
        let client = GitConfigClient(
            projectURL: URL(filePath: "/tmp/Some Repo"),
            shellClient: shellClient,
            gitExecutable: "/opt/My Tools/bin/git"
        )

        _ = try? await client.get(key: "user.name", global: false) as String?

        #expect(shellClient.commands == ["cd \"/tmp/Some Repo\";'/opt/My Tools/bin/git' config user.name"])
    }

    @Test
    func sandboxShimFailureIsReportedAsSuch() {
        let client = GitClient(directoryURL: URL(filePath: "/tmp"), shellClient: .live(), gitExecutable: nil)

        #expect(throws: GitClient.GitClientError.self) {
            _ = try client.processCommonErrors("xcrun: error: cannot be used within an App Sandbox.\n")
        }

        do {
            _ = try client.processCommonErrors("xcrun: error: cannot be used within an App Sandbox.\n")
            Issue.record("Expected the sandbox failure to be reported")
        } catch let error as GitClient.GitClientError {
            guard case .gitNotRunnableInSandbox = error else {
                Issue.record("Expected .gitNotRunnableInSandbox, got \(error)")
                return
            }
            #expect(error.description.contains("app sandbox"))
        } catch {
            Issue.record("Unexpected error \(error)")
        }
    }

    @Test
    func missingGitIsReportedAsSuch() {
        let client = GitClient(directoryURL: URL(filePath: "/tmp"), shellClient: .live(), gitExecutable: nil)

        do {
            _ = try client.processCommonErrors("zsh:1: command not found: git\n")
            Issue.record("Expected the missing Git failure to be reported")
        } catch let error as GitClient.GitClientError {
            guard case .gitUnavailable = error else {
                Issue.record("Expected .gitUnavailable, got \(error)")
                return
            }
        } catch {
            Issue.record("Unexpected error \(error)")
        }
    }
}

/// Exercises a real repository through the same Git client the app uses.
///
/// If the Git client resolved a Git that cannot run - for example Apple's `xcrun` shim inside the sandbox - these
/// tests fail, which is exactly the regression they guard against.
@Suite
struct GitClientRepositoryTests {
    @Test
    func statusAndDiffInFixtureRepository() async throws {
        try await withTempDir { dir in
            let git = try #require(
                GitExecutableResolver.resolve(),
                "No usable Git installation, skipping the repository fixture"
            )
            try FixtureRepository.create(at: dir, git: git)

            let readme = dir.appending(path: "README.md")
            try "# Test\n".write(to: readme, atomically: true, encoding: .utf8)
            try FixtureRepository.run(["add", "README.md"], git: git, in: dir)
            try FixtureRepository.run(["commit", "-q", "-m", "Initial commit"], git: git, in: dir)

            let client = GitClient(directoryURL: dir, shellClient: .live(), gitExecutable: git)

            #expect(await client.validate())

            let cleanStatus = try await client.getStatus()
            #expect(cleanStatus.changedFiles.isEmpty)
            #expect(cleanStatus.untrackedFiles.isEmpty)

            let branch = try await client.getCurrentBranch()
            #expect(branch?.name.isEmpty == false)

            try "# Test\nChanged\n".write(to: readme, atomically: true, encoding: .utf8)

            let modifiedStatus = try await client.getStatus()
            #expect(modifiedStatus.changedFiles.map(\.fileURL.lastPathComponent) == ["README.md"])

            let diff = try await client.run("diff --name-only")
            #expect(diff.split(whereSeparator: \.isNewline).map(String.init) == ["README.md"])
        }
    }

    @Test
    func untrackedFileIsReported() async throws {
        try await withTempDir { dir in
            let git = try #require(GitExecutableResolver.resolve())
            try FixtureRepository.create(at: dir, git: git)
            try "// new\n".write(to: dir.appending(path: "New File.swift"), atomically: true, encoding: .utf8)

            let client = GitClient(directoryURL: dir, shellClient: .live(), gitExecutable: git)
            let status = try await client.getStatus()

            #expect(status.untrackedFiles.map(\.fileURL.lastPathComponent) == ["New File.swift"])
        }
    }

    @Test
    func directoryWithoutRepositoryIsNotAValidWorkspace() async throws {
        try await withTempDir { dir in
            let git = try #require(GitExecutableResolver.resolve())
            let client = GitClient(directoryURL: dir, shellClient: .live(), gitExecutable: git)

            #expect(await client.validate() == false)
        }
    }
}

private enum FixtureRepository {
    static func create(at directory: URL, git: String) throws {
        try run(["init", "-q"], git: git, in: directory)
        try run(["config", "user.email", "codeedit-tests@example.com"], git: git, in: directory)
        try run(["config", "user.name", "CodeEdit Tests"], git: git, in: directory)
        // Keep the fixture independent of the developer's signing configuration.
        try run(["config", "commit.gpgsign", "false"], git: git, in: directory)
    }

    static func run(_ arguments: [String], git: String, in directory: URL) throws {
        let process = Process()
        process.executableURL = URL(filePath: git)
        process.arguments = arguments
        process.currentDirectoryURL = directory
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        // Never reach the network, even for a submodule or LFS filter.
        process.environment = ProcessInfo.processInfo.environment.merging(
            ["GIT_TERMINAL_PROMPT": "0", "GIT_LFS_SKIP_SMUDGE": "1"],
            uniquingKeysWith: { _, new in new }
        )
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw FixtureError.gitFailed(arguments.joined(separator: " "), process.terminationStatus)
        }
    }

    enum FixtureError: Error {
        case gitFailed(String, Int32)
    }
}
