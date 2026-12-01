//
//  ProjectPath.swift
//  CodeEditUITests
//
//  Created by Khan Winter on 7/10/24.
//

import Foundation

func projectPath() -> String {
    return String(
        URL(fileURLWithPath: #filePath)
            .pathComponents
            .prefix(while: { $0 != "CodeEditUITests" })
            .joined(separator: "/")
            .dropFirst()
    )
}

func tempProjectPath() throws -> String {
    let baseDir = FileManager.default.temporaryDirectory.appending(path: "CodeEditUITests")
    let id = UUID().uuidString
    let path = baseDir.appending(path: id)
    try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
    return path.path(percentEncoded: false)
}

func cleanUpTempProjectPaths() throws {
    let baseDir = FileManager.default.temporaryDirectory.appending(path: "CodeEditUITests")
    try FileManager.default.removeItem(at: baseDir)
}
