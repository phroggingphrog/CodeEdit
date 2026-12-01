//
//  ProjectNavigatorFileManagementUITests.swift
//  CodeEditUITests
//
//  Created by Khan Winter on 1/15/25.
//

import XCTest

@MainActor
final class ProjectNavigatorFileManagementUITests: XCTestCase {

    var app: XCUIApplication!
    var window: XCUIElement!
    var navigator: XCUIElement!
    var path: String!

    private func prepareWorkspace(_ fixture: (XCUIApplication, String)) {
        (app, path) = fixture
        window = Query.getWindow(app)
        XCTAssertTrue(window.waitForExistence(timeout: 5), "Window not found")
        window.toolbars.firstMatch.click()

        navigator = Query.Window.getProjectNavigator(window)
        XCTAssertTrue(navigator.exists, "Navigator not found")
        XCTAssertEqual(Query.Navigator.getRows(navigator).count, 1, "Found more than just the root file.")
    }

    func testNewFilesAppear() throws {
        prepareWorkspace(try App.launchWithTempDir())

        // Create a few files, one in the base path and one inside a new folder. They should all appear in the navigator

        guard FileManager.default.createFile(atPath: path.appending("/newFile.txt"), contents: nil) else {
            XCTFail("Failed to create test file")
            return
        }

        try FileManager.default.createDirectory(
            atPath: path.appending("/New Folder"),
            withIntermediateDirectories: true
        )

        guard FileManager.default.createFile(
            atPath: path.appending("/New Folder/My New JS File.jsx"),
            contents: nil
        ) else {
            XCTFail("Failed to create second test file")
            return
        }

        guard Query.Navigator.getProjectNavigatorRow(
            fileTitle: "newFile.txt",
            navigator
        ).waitForExistence(timeout: 2.0) else {
            XCTFail("newFile.txt did not appear")
            return
        }

        guard Query.Navigator.getProjectNavigatorRow(
            fileTitle: "New Folder",
            navigator
        ).waitForExistence(timeout: 2.0) else {
            XCTFail("New Folder did not appear")
            return
        }

        let folderRow = Query.Navigator.getProjectNavigatorRow(fileTitle: "New Folder", navigator)
        folderRow.disclosureTriangles.element.click()

        guard Query.Navigator.getProjectNavigatorRow(
            fileTitle: "My New JS File.jsx",
            navigator
        ).waitForExistence(timeout: 2.0) else {
            XCTFail("New file inside the folder did not appear when folder was opened.")
            return
        }
    }

    func testCreateNewFiles() throws {
        prepareWorkspace(try App.launchWithWritableTempDir())

        // Add a few files with the navigator button
        for idx in 0..<5 {
            let addButton = window.descendants(matching: .any).matching(identifier: "addButton").firstMatch
            addButton.click()
            let addMenu = addButton.menus.firstMatch
            addMenu.menuItems["Add File"].click()

            let title = idx > 0 ? "untitled\(idx)" : "untitled"
            let newFileRow = Query.Navigator.getProjectNavigatorRow(fileTitle: title, navigator)
            guard newFileRow.waitForExistence(timeout: 5) else {
                XCTFail("The navigator didn't show \(title)")
                return
            }
            XCTAssertTrue(newFileRow.isSelected)
            XCTAssertTrue(FileManager.default.fileExists(atPath: path.appending("/\(title)")))

            let tabBar = Query.Window.getTabBar(window)
            XCTAssertTrue(tabBar.exists)
            let newFileTab = Query.TabBar.getTab(labeled: title, tabBar)
            XCTAssertTrue(newFileTab.waitForExistence(timeout: 5))

            let newFileEditor = Query.Window.getFirstEditor(window)
            XCTAssertTrue(newFileEditor.waitForExistence(timeout: 5))
            XCTAssertNotNil(newFileEditor.value as? String)
        }
    }
}
