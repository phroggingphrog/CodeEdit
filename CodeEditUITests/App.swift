//
//  App.swift
//  CodeEditUITests
//
//  Created by Khan Winter on 7/21/24.
//

import XCTest

@MainActor
enum App {
    static func launchWithCodeEditWorkspace() -> XCUIApplication {
        let application = XCUIApplication()
        application.launchArguments = ["-ApplePersistenceIgnoreState", "YES", "--open", projectPath()]
        application.launch()
        return application
    }

    // Launches CodeEdit in a new directory and returns the directory path.
    static func launchWithTempDir() throws -> (XCUIApplication, String) {
        let path = try tempProjectPath()
        let application = XCUIApplication()
        application.launchArguments = ["-ApplePersistenceIgnoreState", "YES", "--open", path]
        application.launch()
        return (application, path)
    }

    // The Open panel grants CodeEdit write access to the test runner's temporary directory.
    static func launchWithWritableTempDir() throws -> (XCUIApplication, String) {
        let path = try tempProjectPath()
        let application = launch()
        application.typeKey("o", modifierFlags: .command)

        let openButton = application.windows.buttons["Open"].firstMatch
        guard openButton.waitForExistence(timeout: 5) else {
            throw UISetupError.openPanelDidNotAppear
        }
        application.typeKey("g", modifierFlags: [.command, .shift])
        application.typeText(path)
        application.typeKey(.return, modifierFlags: [])
        openButton.click()

        let workspace = Query.getWindow(application)
        guard workspace.waitForExistence(timeout: 5) else {
            throw UISetupError.workspaceDidNotOpen
        }
        return (application, path)
    }

    private enum UISetupError: Error {
        case openPanelDidNotAppear
        case workspaceDidNotOpen
    }

    static func launch() -> XCUIApplication {
        let application = XCUIApplication()
        application.launchArguments = ["-ApplePersistenceIgnoreState", "YES"]
        application.launch()
        return application
    }
}
