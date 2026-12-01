//
//  CEWorkspaceFileManagerDirectoryEventTests.swift
//  CodeEditTests
//

import Foundation
import Testing
@testable import CodeEdit

@Suite
struct DirectoryEventTests {
    @Test
    func resolvesParentOfEventPathWithSpaces() throws {
        try withTempDir { dir in
            let folderName = "New Folder"
            let folderURL = dir.appending(path: folderName, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)

            let fileManager = CEWorkspaceFileManager(
                folderUrl: dir,
                ignoredFilesAndFolders: [],
                sourceControlManager: nil
            )
            defer { fileManager.cleanUp() }

            let parent = fileManager.parentFileItem(forEventPath: folderURL.appending(path: "notes.txt").path)

            #expect(parent?.url.lastPathComponent == folderName)
        }
    }

    @Test
    func resolvesWorkspaceRootFromEventPath() throws {
        try withTempDir { dir in
            let fileManager = CEWorkspaceFileManager(
                folderUrl: dir,
                ignoredFilesAndFolders: [],
                sourceControlManager: nil
            )
            defer { fileManager.cleanUp() }

            let parent = fileManager.parentFileItem(forEventPath: dir.appending(path: "README.md").path)

            #expect(parent === fileManager.workspaceItem)
        }
    }

    @Test
    func unknownEventPathResolvesToNothing() throws {
        try withTempDir { dir in
            let fileManager = CEWorkspaceFileManager(
                folderUrl: dir,
                ignoredFilesAndFolders: [],
                sourceControlManager: nil
            )
            defer { fileManager.cleanUp() }

            let parent = fileManager.parentFileItem(forEventPath: "/somewhere/else/file.txt")

            #expect(parent == nil)
        }
    }
}
