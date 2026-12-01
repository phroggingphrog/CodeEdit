//
//  FileHelper.swift
//  CodeEdit
//
//  Created by Tommy Ludwig on 18.11.23.
//

import Foundation

enum FileHelper {
    /// Reads a text file, using UTF-8 when the file allows it and falling back to the encoding it declares.
    /// - Parameter url: The file to read.
    /// - Returns: The file's text, or `nil` if it cannot be read as text.
    static func readText(at url: URL) -> String? {
        if let content = try? String(contentsOf: url, encoding: .utf8) {
            return content
        }
        var declaredEncoding: String.Encoding = .utf8
        return try? String(contentsOf: url, usedEncoding: &declaredEncoding)
    }

    static func urlIsFolder(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        return exists && isDirectory.boolValue
    }

    static func urlIsFile(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        return exists && !isDirectory.boolValue
    }
}
