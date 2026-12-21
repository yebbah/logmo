import XCTest
@testable import logmo

final class CloudBackupTests: XCTestCase {
    func testDueRules() {
        let now = Date()
        XCTAssertFalse(CloudBackup.isDue(auto: false, hasFolder: true, last: nil, now: now))
        XCTAssertFalse(CloudBackup.isDue(auto: true, hasFolder: false, last: nil, now: now))
        XCTAssertTrue(CloudBackup.isDue(auto: true, hasFolder: true, last: nil, now: now))
        XCTAssertFalse(CloudBackup.isDue(auto: true, hasFolder: true, last: now.addingTimeInterval(-3600), now: now))
        XCTAssertTrue(CloudBackup.isDue(auto: true, hasFolder: true, last: now.addingTimeInterval(-21 * 3600), now: now))
    }

    func testWriteReplacesPreviousCopy() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try CloudBackup.write(Data("one".utf8), to: dir)
        try CloudBackup.write(Data("two".utf8), to: dir)
        let read = try Data(contentsOf: dir.appendingPathComponent(CloudBackup.fileName))
        XCTAssertEqual(String(decoding: read, as: UTF8.self), "two")
    }

    func testRememberAndForget() throws {
        let d = UserDefaults(suiteName: UUID().uuidString)!
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("logmo-bk-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try CloudBackup.remember(dir, defaults: d)
        XCTAssertNotNil(d.data(forKey: CloudBackup.Key.bookmark))
        d.set(true, forKey: CloudBackup.Key.auto)
        CloudBackup.forget(defaults: d)
        XCTAssertNil(d.data(forKey: CloudBackup.Key.bookmark))
        XCTAssertFalse(d.bool(forKey: CloudBackup.Key.auto))
    }

    func testShareKeysAreInBackup() {
        for k in [SettingsKey.shareStyle, SettingsKey.shareWeeks, SettingsKey.shareRecovery, SettingsKey.shareCycle, SettingsKey.shareNotes] {
            XCTAssertTrue(BackupFile.settingKeys.contains(k), k)
        }
    }
}
