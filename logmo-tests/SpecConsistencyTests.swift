import XCTest

/// Keeps the spec and the code from drifting apart: the PRD's version, the change log's latest build and project.yml must agree.
/// Reads the repository's files from the source tree, so it only runs where the sources are on disk (Xcode and the command line here).
final class SpecConsistencyTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }
    private func text(_ path: String) throws -> String {
        let url = root.appendingPathComponent(path)
        try XCTSkipUnless(FileManager.default.fileExists(atPath: url.path), "\(path) is not on disk")
        return try String(contentsOf: url, encoding: .utf8)
    }
    private func first(_ pattern: String, in s: String) -> [String]? {
        guard let r = try? NSRegularExpression(pattern: pattern, options: [.anchorsMatchLines]),
              let m = r.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        return (1..<m.numberOfRanges).map { String(s[Range(m.range(at: $0), in: s)!]) }
    }

    private let prdPath = "_bmad-output/planning-artifacts/prds/prd-logmo-s3-2026-11-11/prd.md"

    func testPRDFrontMatterMatchesTitle() throws {
        let prd = try text(prdPath)
        let front = try XCTUnwrap(first(#"^version: ([0-9.]+)$"#, in: prd))[0]
        let title = try XCTUnwrap(first(#"^# logmo: Product Requirements \(v([0-9.]+)\)"#, in: prd))[0]
        XCTAssertEqual(front, title, "the PRD's front matter version and its title disagree")
    }

    func testChangeLogLatestBuildMatchesProjectAndPRD() throws {
        let log = try text("docs/changelog.md")
        let yml = try text("project.yml")
        let prd = try text(prdPath)
        let top = try XCTUnwrap(first(#"^## Build ([0-9]+) \(version [0-9.]+\), PRD v([0-9.]+)"#, in: log))
        let build = try XCTUnwrap(first(#"CURRENT_PROJECT_VERSION: "([0-9]+)""#, in: yml))[0]
        let title = try XCTUnwrap(first(#"^# logmo: Product Requirements \(v([0-9.]+)\)"#, in: prd))[0]
        XCTAssertEqual(top[0], build, "the change log's newest build is not project.yml's build number")
        XCTAssertEqual(top[1], title, "the change log's newest build was made to a different PRD version than the PRD's")
    }

    func testGuidesNameTheCurrentBuild() throws {
        let yml = try text("project.yml")
        let build = try XCTUnwrap(first(#"CURRENT_PROJECT_VERSION: "([0-9]+)""#, in: yml))[0]
        XCTAssertTrue(try text("docs/production-guide.md").contains("(build \(build))"), "docs/production-guide.md names another build")
        XCTAssertTrue(try text("docs/release-notes.md").contains("(build \(build))"), "docs/release-notes.md names another build")
    }

    func testDecisionNumbersAreUniqueAndInOrder() throws {
        let prd = try text(prdPath)
        let nums = prd.components(separatedBy: "\n").compactMap { l -> Int? in
            guard l.hasPrefix("| D"), let end = l.dropFirst(3).firstIndex(of: " ") else { return nil }
            return Int(l[l.index(l.startIndex, offsetBy: 3)..<end])
        }
        XCTAssertFalse(nums.isEmpty)
        XCTAssertEqual(nums, nums.sorted(), "decision rows are out of order")
        XCTAssertEqual(Set(nums).count, nums.count, "a decision number is used twice")
    }

    func testRequirementsAreInOrder() throws {
        let prd = try text(prdPath)
        let nums = prd.components(separatedBy: "\n").compactMap { l -> Int? in
            guard l.hasPrefix("**FR-"), let dot = l.firstIndex(of: ".") else { return nil }
            return Int(l[l.index(l.startIndex, offsetBy: 5)..<dot])
        }
        XCTAssertEqual(nums, nums.sorted(), "requirements are out of order")
    }
}
