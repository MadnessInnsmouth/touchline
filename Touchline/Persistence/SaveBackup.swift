//
//  SaveBackup.swift
//  Touchline
//
//  iOS deletes an app's own folder when the app is deleted, saves and all.
//  This keeps a copy of every save (and datapack) in a folder the player
//  picks in the Files app (iCloud Drive, or a folder in On My iPhone), which
//  survives deleting the app. After reinstalling, Restore copies it back.
//

import Foundation

public final class SaveBackup {
    public static let shared = SaveBackup()

    private let bookmarkKey = "tlBackupFolderBookmark"
    private let queue = DispatchQueue(label: "touchline.save-backup", qos: .utility)
    private var lastCopy = Date.distantPast
    private let fileManager = FileManager.default

    /// The name of the sub-folder made inside the chosen folder.
    public static let folderName = "Touchline Backup"

    private init() {}

    /// Backing up is switched on (a folder has been chosen).
    public var isOn: Bool { UserDefaults.standard.data(forKey: bookmarkKey) != nil }

    /// The chosen folder's name, for Settings.
    public var chosenFolderName: String? { resolvedFolder()?.lastPathComponent }

    /// When the last copy finished, for Settings.
    public var lastBackupText: String? {
        guard let date = UserDefaults.standard.object(forKey: "tlBackupLastDate") as? Date else { return nil }
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: date)
    }

    private var documents: URL? { fileManager.urls(for: .documentDirectory, in: .userDomainMask).first }

    private func resolvedFolder() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, bookmarkDataIsStale: &stale) else { return nil }
        if stale, let fresh = try? url.bookmarkData() { UserDefaults.standard.set(fresh, forKey: bookmarkKey) }
        return url
    }

    /// Remembers the folder the player picked and backs up straight away.
    public func choose(folder url: URL) throws {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let data = try url.bookmarkData()
        UserDefaults.standard.set(data, forKey: bookmarkKey)
        backUpNow()
    }

    /// Stops backing up (the copies already made stay where they are).
    public func turnOff() {
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
    }

    /// After an autosave: copies at most every two minutes.
    public func backUpSoon() {
        queue.async {
            guard self.isOn, Date().timeIntervalSince(self.lastCopy) > 120 else { return }
            self.copyEverything()
        }
    }

    public func backUpNow(completion: ((Bool) -> Void)? = nil) {
        queue.async {
            let ok = self.copyEverything()
            if let completion { DispatchQueue.main.async { completion(ok) } }
        }
    }

    /// Copies every file in the app's Documents folder into the backup.
    @discardableResult
    private func copyEverything() -> Bool {
        guard let folder = resolvedFolder(), let documents else { return false }
        let access = folder.startAccessingSecurityScopedResource()
        defer { if access { folder.stopAccessingSecurityScopedResource() } }
        let target = folder.appendingPathComponent(Self.folderName, isDirectory: true)
        do {
            try fileManager.createDirectory(at: target, withIntermediateDirectories: true)
            for item in try fileManager.contentsOfDirectory(at: documents, includingPropertiesForKeys: nil) {
                let destination = target.appendingPathComponent(item.lastPathComponent)
                if fileManager.fileExists(atPath: destination.path) { try fileManager.removeItem(at: destination) }
                try fileManager.copyItem(at: item, to: destination)
            }
            lastCopy = Date()
            UserDefaults.standard.set(Date(), forKey: "tlBackupLastDate")
            return true
        } catch {
            return false
        }
    }

    /// Copies a backup back into the app. `url` is the chosen folder or the
    /// "Touchline Backup" folder inside it. Returns how many files came back.
    public func restore(from url: URL) throws -> Int {
        guard let documents else { return 0 }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let inner = url.appendingPathComponent(Self.folderName, isDirectory: true)
        let source = fileManager.fileExists(atPath: inner.path) ? inner : url
        var count = 0
        for item in try fileManager.contentsOfDirectory(at: source, includingPropertiesForKeys: nil) {
            let destination = documents.appendingPathComponent(item.lastPathComponent)
            if fileManager.fileExists(atPath: destination.path) { try fileManager.removeItem(at: destination) }
            try fileManager.copyItem(at: item, to: destination)
            count += 1
        }
        // Keep backing up to the same place.
        if let data = try? url.bookmarkData() { UserDefaults.standard.set(data, forKey: bookmarkKey) }
        return count
    }
}
