//
//  GitExecutableResolverTests.swift
//  CodeEditTests
//

import Foundation
import Testing
@testable import CodeEdit

/// Records the commands a caller plans to run instead of running them.
final class RecordingShellClient: ShellClient {
    private(set) var commands: [String] = []
    var output: String

    init(output: String = "") {
        self.output = output
    }

    override func run(_ args: String...) throws -> String {
        commands.append(args.joined(separator: " "))
        return output
    }
}

@Suite
struct GitExecutableResolverTests {
    @Test
    func resolvesAGitThatCanRun() throws {
        GitExecutableResolver.resetCache()
        defer { GitExecutableResolver.resetCache() }

        // Fails on a machine with no Git at all, which is a legitimate environment, so skip instead.
        guard let resolved = GitExecutableResolver.resolve() else {
            return
        }
        #expect(GitExecutableResolver.probe(resolved))
    }

    /// The app runs sandboxed, and the system `git` shim cannot start there. Whatever the resolver returns must
    /// actually run inside this process's sandbox, which is exactly what the test host proves.
    @Test
    func resolvedGitRunsInThisProcessSandbox() throws {
        GitExecutableResolver.resetCache()
        defer { GitExecutableResolver.resetCache() }

        let resolved = try #require(GitExecutableResolver.resolve(), "No usable Git installation")

        let process = Process()
        process.executableURL = URL(filePath: resolved)
        process.arguments = ["--version"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()

        let output = String(bytes: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        #expect(process.terminationStatus == 0, "Running \(resolved) failed: \(output)")
        #expect(output.hasPrefix("git version"), "Unexpected output from \(resolved): \(output)")
    }

    @Test
    func prefersARealGitOverTheSystemShim() throws {
        let installedGit = try #require(
            GitExecutableResolver.installedGitPaths.first {
                FileManager.default.isExecutableFile(atPath: $0)
            },
            "No non-system Git installed on this machine"
        )

        GitExecutableResolver.resetCache()
        defer { GitExecutableResolver.resetCache() }

        let resolved = GitExecutableResolver.resolve()
        #expect(
            resolved != GitExecutableResolver.systemGitPath,
            "Resolved the system shim, which cannot run inside the app sandbox"
        )
        #expect(GitExecutableResolver.probe(installedGit))
    }

    @Test
    func neverOffersTheSystemShimAsAnythingButTheLastResort() {
        // A login shell that answers with the shim must not be able to pre-empt a real Git installation.
        let shell = RecordingShellClient(output: "\(GitExecutableResolver.systemGitPath)\n")
        let candidates = GitExecutableResolver.candidatePaths(environment: [:], shellClient: shell)

        #expect(candidates.last == GitExecutableResolver.systemGitPath)
        #expect(candidates.dropLast().contains(GitExecutableResolver.systemGitPath) == false)
        #expect(shell.commands == ["command -v git"])
    }

    @Test
    func environmentOverrideComesFirst() {
        let shell = RecordingShellClient(output: "")
        let candidates = GitExecutableResolver.candidatePaths(
            environment: [
                GitExecutableResolver.overrideEnvironmentKey: "/custom/git",
                "DEVELOPER_DIR": "/Applications/Xcode.app/Contents/Developer"
            ],
            shellClient: shell
        )

        #expect(Array(candidates.prefix(2)) == [
            "/custom/git",
            "/Applications/Xcode.app/Contents/Developer/usr/bin/git"
        ])
    }

    @Test
    func candidatePathsAreDeduplicated() {
        let shell = RecordingShellClient(output: "")
        let candidates = GitExecutableResolver.candidatePaths(
            environment: [GitExecutableResolver.overrideEnvironmentKey: GitExecutableResolver.systemGitPath],
            shellClient: shell
        )

        #expect(candidates.count == Set(candidates).count)
        #expect(candidates.last == GitExecutableResolver.systemGitPath)
    }

    @Test
    func loginShellAnswerSkipsStartupBanners() {
        let shell = RecordingShellClient(output: "Welcome to your shell\n^C\n/usr/local/bin/git\n")
        #expect(GitExecutableResolver.loginShellGitPath(shellClient: shell) == "/usr/local/bin/git")
    }

    @Test
    func probeRejectsThingsThatAreNotGit() {
        #expect(GitExecutableResolver.probe("/bin/echo") == false)
        #expect(GitExecutableResolver.probe("/does/not/exist/git") == false)
        #expect(GitExecutableResolver.probe("/etc/passwd") == false)
    }

    @Test
    func commandQuotesExecutableAndDirectory() {
        let command = GitExecutableResolver.command(
            "status -z --porcelain=2 -u",
            in: URL(filePath: "/tmp/My Repo"),
            executable: "/opt/My Tools/bin/git"
        )

        #expect(command == "cd \"/tmp/My Repo\";'/opt/My Tools/bin/git' status -z --porcelain=2 -u")
    }

    @Test
    func commandEscapesSingleQuotes() {
        #expect("/tmp/it's/git".singleQuotedForShell == #"'/tmp/it'\''s/git'"#)
    }

    @Test
    func commandFallsBackToPathLookup() {
        #expect(
            GitExecutableResolver.command("status", in: nil, executable: nil) == "'git' status"
        )
    }
}
