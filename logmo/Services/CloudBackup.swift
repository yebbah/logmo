import Foundation
import SwiftData

/// Backs up to a folder the person chose in Files (normally in iCloud Drive). The app remembers the folder with a
/// security-scoped bookmark and writes `logmo-backup.json` into it; iCloud Drive does the syncing. No iCloud entitlement or server.
enum CloudBackup {
    static let fileName = "logmo-backup.json"
    /// An automatic backup is due when the last one is more than this old.
    static let interval: TimeInterval = 20 * 3600

    enum Key {
        static let bookmark = "cloudBackupBookmark"      // Data; this phone only, not in the backup
        static let folderName = "cloudBackupFolder"
        static let auto = "cloudBackupAuto"
        static let last = "cloudBackupLast"              // seconds since 1970
        static let error = "cloudBackupError"
    }

    /// Pure: is an automatic backup due?
    static func isDue(auto: Bool, hasFolder: Bool, last: Date?, now: Date) -> Bool {
        guard auto, hasFolder else { return false }
        guard let last else { return true }
        return now.timeIntervalSince(last) > interval
    }

    /// Writes the data into the folder at `folder` (already accessible), replacing the previous copy.
    static func write(_ data: Data, to folder: URL) throws {
        let url = folder.appendingPathComponent(fileName)
        var coordError: NSError?
        var writeError: Error?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordError) { u in
            do { try data.write(to: u, options: .atomic) } catch { writeError = error }
        }
        if let e = coordError ?? (writeError as NSError?) { throw e }
    }

    /// Remembers the chosen folder.
    static func remember(_ folder: URL, defaults: UserDefaults = .standard) throws {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        defaults.set(try folder.bookmarkData(), forKey: Key.bookmark)
        defaults.set(folder.lastPathComponent, forKey: Key.folderName)
        defaults.removeObject(forKey: Key.error)
    }

    static func forget(defaults: UserDefaults = .standard) {
        for k in [Key.bookmark, Key.folderName, Key.last, Key.error] { defaults.removeObject(forKey: k) }
        defaults.set(false, forKey: Key.auto)
    }

    static func lastBackup(_ defaults: UserDefaults = .standard) -> Date? {
        let t = defaults.double(forKey: Key.last)
        return t > 0 ? Date(timeIntervalSince1970: t) : nil
    }

    /// Makes a backup now into the remembered folder. Records the time on success and a plain message on failure.
    @MainActor @discardableResult
    static func backUpNow(_ context: ModelContext, defaults: UserDefaults = .standard, now: Date = Date()) -> Bool {
        guard let bookmark = defaults.data(forKey: Key.bookmark) else { return false }
        do {
            var stale = false
            let folder = try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale)
            let scoped = folder.startAccessingSecurityScopedResource()
            defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
            try write(try Backup.encode(Backup.make(context)), to: folder)
            if stale, let fresh = try? folder.bookmarkData() { defaults.set(fresh, forKey: Key.bookmark) }
            defaults.set(now.timeIntervalSince1970, forKey: Key.last)
            defaults.removeObject(forKey: Key.error)
            return true
        } catch {
            defaults.set("Couldn't save to the folder (\(error.localizedDescription)). Choose it again, or check that iCloud Drive is on.", forKey: Key.error)
            return false
        }
    }

    /// Called when the app goes to the background.
    @MainActor
    static func backUpIfDue(_ context: ModelContext, defaults: UserDefaults = .standard, now: Date = Date()) {
        if isDue(auto: defaults.bool(forKey: Key.auto), hasFolder: defaults.data(forKey: Key.bookmark) != nil, last: lastBackup(defaults), now: now) {
            backUpNow(context, defaults: defaults, now: now)
        }
    }
}
