//
//  GitClient+Validate.swift
//  CodeEdit
//
//  Created by Austin Condiff on 11/29/23.
//

import Foundation

extension GitClient {
    /// Determines if the current directory is a valid git repository.
    ///
    /// Runs `git rev-parse --is-inside-work-tree`.
    ///
    /// - Returns: True, if git finds a valid repository.
    func validate() async -> Bool {
        do {
            let output = try await run("rev-parse --is-inside-work-tree")
            return output.trimmingCharacters(in: .whitespacesAndNewlines) == "true"
        } catch let error as GitClientError {
            switch error {
            case .gitUnavailable, .gitNotRunnableInSandbox:
                // Not a repository problem: Git itself could not run. Leave a trace for support.
                logger.error("Unable to run git: \(error.description, privacy: .public)")
            default:
                break
            }
            return false
        } catch {
            return false
        }
    }
}
