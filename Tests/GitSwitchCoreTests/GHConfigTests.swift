import XCTest
@testable import GitSwitchCore

final class GHConfigTests: XCTestCase {
    func testParsesUsersAndActiveAccount() {
        let yaml = """
        github.com:
            git_protocol: https
            users:
                alice:
                bob:
            user: bob
        """
        let accounts = GHConfig.parse(yaml: yaml)
        XCTAssertEqual(accounts.map(\.login), ["alice", "bob"])
        XCTAssertEqual(accounts.filter(\.isActive).map(\.login), ["bob"])
        XCTAssertEqual(accounts.map(\.host), ["github.com", "github.com"])
    }

    func testPerUserSettingsAreNotTreatedAsLogins() {
        let yaml = """
        github.com:
            users:
                alice:
                    git_protocol: ssh
                    oauth_token: gho_secret
                bob:
            user: alice
        """
        let accounts = GHConfig.parse(yaml: yaml)
        XCTAssertEqual(accounts.map(\.login), ["alice", "bob"])
        XCTAssertTrue(accounts[0].isActive)
        XCTAssertFalse(accounts[1].isActive)
    }

    func testMultipleHosts() {
        let yaml = """
        github.com:
            users:
                alice:
            user: alice
        ghe.example.com:
            users:
                work-alice:
            user: work-alice
        """
        let accounts = GHConfig.parse(yaml: yaml)
        XCTAssertEqual(accounts.count, 2)
        XCTAssertEqual(accounts[0].host, "github.com")
        XCTAssertEqual(accounts[1].host, "ghe.example.com")
        XCTAssertTrue(accounts.allSatisfy(\.isActive))
    }

    func testActiveMarkerBeforeUsersBlock() {
        let yaml = """
        github.com:
            user: bob
            users:
                alice:
                bob:
        """
        let accounts = GHConfig.parse(yaml: yaml)
        XCTAssertEqual(accounts.filter(\.isActive).map(\.login), ["bob"])
    }

    func testTabsAndCommentsAreTolerated() {
        let yaml = "github.com:\n\t# a comment\n\tusers:\n\t\talice:\n\tuser: alice\n"
        let accounts = GHConfig.parse(yaml: yaml)
        XCTAssertEqual(accounts.map(\.login), ["alice"])
        XCTAssertTrue(accounts[0].isActive)
    }

    func testEmptyAndMalformedInput() {
        XCTAssertTrue(GHConfig.parse(yaml: "").isEmpty)
        XCTAssertTrue(GHConfig.parse(yaml: "not yaml at all").isEmpty)
        XCTAssertTrue(GHConfig.parse(yaml: "github.com:\n    git_protocol: https\n").isEmpty)
    }
}
