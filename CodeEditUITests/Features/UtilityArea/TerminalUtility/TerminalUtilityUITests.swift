//
//  TerminalUtilityUITests.swift
//  CodeEditUITests
//
//  Created by Khan Winter on 8/8/25.
//

import XCTest

@MainActor
final class TerminalUtilityUITests: XCTestCase {
    var app: XCUIApplication!
    var window: XCUIElement!
    var utilityArea: XCUIElement!
    var path: String!

    override func setUp() async throws {
        // MainActor required for async compatibility which is required to make this method throwing
        try await MainActor.run {
            (app, path) = try App.launchWithTempDir()

            window = Query.getWindow(app)
            XCTAssertTrue(window.exists, "Window not found")
            window.toolbars.firstMatch.click()

            utilityArea = Query.Window.getUtilityArea(window)
            XCTAssertTrue(utilityArea.exists, "Utility Area not found")
        }
    }

    func testTerminalsInputData() throws {
        let terminal = utilityArea.textViews["Terminal Emulator"]
        XCTAssertTrue(terminal.exists)
        terminal.click()
        let marker = "codeedit-test-" + UUID().uuidString
        terminal.typeText("echo " + marker)
        terminal.typeKey(.enter, modifierFlags: [])

        waitForOutput(marker, in: terminal)
    }

    func testTerminalsKeepData() throws {
        var terminal = utilityArea.textViews["Terminal Emulator"]
        XCTAssertTrue(terminal.exists)
        terminal.click()
        let marker = "codeedit-test-" + UUID().uuidString
        terminal.typeText("echo " + marker)
        terminal.typeKey(.enter, modifierFlags: [])

        waitForOutput(marker, in: terminal)

        let terminals = utilityArea.descendants(matching: .any).matching(identifier: "terminalsList").element
        XCTAssertTrue(terminals.exists)
        terminals.click()

        let terminalRow = terminals.cells.firstMatch
        XCTAssertTrue(terminalRow.exists)
        terminalRow.click()

        terminal = utilityArea.textViews["Terminal Emulator"]
        XCTAssertTrue(terminal.exists)

        waitForOutput(marker, in: terminal)
    }

    private func waitForOutput(_ marker: String, in terminal: XCUIElement) {
        // Match command output on its own line, excluding shell echoes and suggestions.
        let output = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value CONTAINS %@", "\n" + marker),
            object: terminal
        )
        XCTAssertEqual(XCTWaiter.wait(for: [output], timeout: 5), .completed)
    }
}
