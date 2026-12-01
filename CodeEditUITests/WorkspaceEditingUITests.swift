//
//  WorkspaceEditingUITests.swift
//  CodeEditUITests
//

import XCTest

@MainActor
final class WorkspaceEditingUITests: XCTestCase {
    func testSavedEditSurvivesReopeningFile() throws {
        let (app, path) = try App.launchWithWritableTempDir()
        defer {
            app.terminate()
            try? FileManager.default.removeItem(atPath: path)
        }

        let fileName = "EditingFixture.txt"
        let fileURL = URL(fileURLWithPath: path, isDirectory: true).appendingPathComponent(fileName)
        try "Before".write(to: fileURL, atomically: true, encoding: .utf8)

        let window = Query.getWindow(app)
        let navigator = Query.Window.getProjectNavigator(window)
        let row = Query.Navigator.getProjectNavigatorRow(fileTitle: fileName, navigator)
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.doubleClick()

        let editor = Query.Window.getFirstEditor(window)
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertEqual(editor.value as? String, "Before")
        editor.click()
        editor.typeKey("a", modifierFlags: .command)
        let editedText = "Saved on macOS 27"
        editor.typeText(editedText)
        XCTAssertEqual(editor.value as? String, editedText)
        editor.typeKey("s", modifierFlags: .command)
        XCTAssertEqual(try String(contentsOf: fileURL, encoding: .utf8), editedText)

        let tab = Query.TabBar.getTab(labeled: fileName, Query.Window.getTabBar(window))
        app.typeKey("w", modifierFlags: .command)
        XCTAssertTrue(tab.waitForNonExistence(timeout: 5))
        row.doubleClick()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertEqual(editor.value as? String, editedText)
    }
}
