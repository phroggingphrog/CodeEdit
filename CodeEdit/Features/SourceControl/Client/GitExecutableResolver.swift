//
//  GitExecutableResolver.swift
//  CodeEdit
//

import Foundation
import OSLog

/// Finds a `git` executable that can run inside CodeEdit's App Sandbox, and builds the shell commands that use it.
///
/// `/usr/bin/git` is not a Git binary on current macOS versions. It is an `xcselect` tool shim that asks `xcrun`
/// where the developer tools live, and `xcrun` refuses to run inside a sandboxed process:
///
///     xcrun: error: cannot be used within an App Sandbox.
///
/// CodeEdit keeps its sandbox, so it has to call a real Git binary instead of the shim. Resolution order is:
///
/// 1. `CODEEDIT_GIT_PATH`, for users whose Git lives somewhere unusual (also used by tests).
/// 2. `$DEVELOPER_DIR/usr/bin/git`, when a developer directory is configured for this process.
/// 3. The `git` the user's login shell resolves, so their own Git installation and shell configuration win.
/// 4. The install locations used by common Git distributions.
/// 5. `/usr/bin/git`, the system shim, as a last resort.
///
/// Every candidate is probed by running `--version`; candidates that fail the probe - the shim inside the sandbox
/// for example - are skipped. The result is cached for the lifetime of the process, since resolution runs processes.
enum GitExecutableResolver {
    /// Environment variable that overrides Git resolution.
    static let overrideEnvironmentKey = "CODEEDIT_GIT_PATH"

    /// Path of the system shim. Kept as a last resort only; see the type documentation.
    static let systemGitPath = "/usr/bin/git"

    /// Locations used by common Git distributions, most specific first.
    static let installedGitPaths = [
        "/opt/homebrew/bin/git",                            // Homebrew, Apple Silicon
        "/usr/local/bin/git",                               // Homebrew, Intel, and the git-scm.com installer
        "/opt/local/bin/git",                               // MacPorts
        "/Library/Developer/CommandLineTools/usr/bin/git"   // Command Line Tools: a real binary, not the shim
    ]

    /// How long a candidate gets to answer `--version` before it is considered unusable.
    private static let probeTimeout = DispatchTimeInterval.seconds(2)

    private struct Resolution {
        var isResolved = false
        var path: String?
    }

    private static let cachedResolution = OSAllocatedUnfairLock(initialState: Resolution())

    /// Returns the path of the first Git executable that answers `--version`, or `nil` if no candidate does.
    /// - Parameter shellClient: Used to ask the user's login shell where their `git` is.
    static func resolve(shellClient: ShellClient = .live()) -> String? {
        let cached = cachedResolution.withLock { $0 }
        if cached.isResolved {
            return cached.path
        }

        let resolved = candidatePaths(shellClient: shellClient).first(where: probe)
        cachedResolution.withLock { $0 = Resolution(isResolved: true, path: resolved) }
        return resolved
    }

    /// Clears the cached resolution. Only needed by tests, which exercise different environments.
    static func resetCache() {
        cachedResolution.withLock { $0 = Resolution() }
    }

    /// Candidate executables to probe, in preference order.
    ///
    /// The system shim is filtered out of every earlier position so that it can only ever be the last resort.
    /// - Parameters:
    ///   - environment: The environment to read the override and developer directory from.
    ///   - shellClient: Used to ask the user's login shell where their `git` is.
    static func candidatePaths(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        shellClient: ShellClient = .live()
    ) -> [String] {
        var candidates: [String] = []

        if let override = environment[overrideEnvironmentKey], !override.isEmpty {
            candidates.append(override)
        }

        if let developerDir = environment["DEVELOPER_DIR"], !developerDir.isEmpty {
            candidates.append("\(developerDir)/usr/bin/git")
        }

        if let shellGit = loginShellGitPath(shellClient: shellClient) {
            candidates.append(shellGit)
        }

        candidates.append(contentsOf: installedGitPaths)

        var uniqueCandidates: [String] = []
        for candidate in candidates where candidate != systemGitPath && !uniqueCandidates.contains(candidate) {
            uniqueCandidates.append(candidate)
        }
        uniqueCandidates.append(systemGitPath)

        return uniqueCandidates
    }

    /// Asks the user's login shell which `git` it would run, the same way the rest of CodeEdit runs Git.
    static func loginShellGitPath(shellClient: ShellClient) -> String? {
        guard let output = try? shellClient.run("command -v git") else {
            return nil
        }
        // Shell startup files may print banners; the answer is the last line that looks like an absolute path.
        return output
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .last { $0.hasPrefix("/") }
    }

    /// Runs `<executable> --version` and reports whether it printed a Git version.
    /// - Parameter executablePath: The candidate to probe.
    static func probe(_ executablePath: String) -> Bool {
        guard FileManager.default.isExecutableFile(atPath: executablePath) else {
            return false
        }

        let process = Process()
        process.executableURL = URL(filePath: executablePath)
        process.arguments = ["--version"]
        let stdout = Pipe()
        process.standardOutput = stdout
        process.standardError = FileHandle.nullDevice

        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }

        do {
            try process.run()
        } catch {
            return false
        }

        if finished.wait(timeout: .now() + probeTimeout) == .timedOut {
            process.terminate()
            process.waitUntilExit()
            return false
        }

        guard process.terminationStatus == 0 else {
            return false
        }

        let output = String(bytes: stdout.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)
        return output?.hasPrefix("git version") ?? false
    }

    /// Builds a shell command that runs Git with `arguments` inside `directory`.
    /// - Parameters:
    ///   - arguments: Everything after the executable, for example `"status -z --porcelain=2 -u"`.
    ///   - directory: The directory to run Git in, or `nil` to run it in the shell's working directory.
    ///   - executable: The resolved Git path, or `nil` to let the shell look up `git` on `PATH`.
    static func command(_ arguments: String, in directory: URL?, executable: String?) -> String {
        let changeDirectory = directory.map { "cd \($0.relativePath.escapedDirectory());" } ?? ""
        let git = (executable ?? "git").singleQuotedForShell
        return "\(changeDirectory)\(git) \(arguments)"
    }
}

extension String {
    /// Wraps the string in single quotes for a POSIX shell, escaping any single quotes it contains.
    var singleQuotedForShell: String {
        "'" + replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
