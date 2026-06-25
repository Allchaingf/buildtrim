//
//  AppStore.swift
//  BuildTrim — Eave Trim
//
//  Single source of truth for all roofs + reminders. Everything is local:
//  records serialise to JSON in UserDefaults, photos to the Documents dir.
//  No account, no network.
//

import SwiftUI
import Combine

// MARK: - Reminder model

struct EaveReminder: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: ReminderKind = .checkVents
    var date = Date()
    var roofID: UUID?
    var repeats: ReminderRepeat = .once
    var notificationID: String { "reminder-\(id.uuidString)" }
}

// MARK: - Store

final class AppStore: ObservableObject {
    @Published var roofs: [RoofRecord] = [] { didSet { saveRoofs() } }
    @Published var reminders: [EaveReminder] = [] { didSet { saveReminders() } }

    /// Transient confirmation toast surfaced after a save / apply.
    @Published var toast: String? = nil

    private let roofsKey = "bt.roofs.v1"
    private let remindersKey = "bt.reminders.v1"

    init() {
        loadRoofs()
        loadReminders()
    }

    // MARK: Roof CRUD

    func addRoof(_ roof: RoofRecord) {
        roofs.insert(roof, at: 0)
    }

    @discardableResult
    func update(_ roof: RoofRecord) -> Bool {
        guard let idx = roofs.firstIndex(where: { $0.id == roof.id }) else { return false }
        roofs[idx] = roof
        return true
    }

    func roof(_ id: UUID?) -> RoofRecord? {
        guard let id = id else { return nil }
        return roofs.first(where: { $0.id == id })
    }

    func deleteRoof(_ id: UUID) {
        if let r = roof(id), let photo = r.photoName {
            PhotoStore.delete(photo)
        }
        roofs.removeAll { $0.id == id }
        // Drop reminders attached to the removed roof.
        for rem in reminders where rem.roofID == id {
            NotificationManager.shared.cancel(rem)
        }
        reminders.removeAll { $0.roofID == id }
    }

    func duplicate(_ id: UUID) {
        guard var r = roof(id) else { return }
        r.id = UUID()
        r.title += " (copy)"
        r.date = Date()
        r.signoff = Signoff()
        roofs.insert(r, at: 0)
        flash("Roof duplicated")
    }

    // MARK: Reminder CRUD

    func addReminder(_ reminder: EaveReminder) {
        reminders.insert(reminder, at: 0)
        NotificationManager.shared.schedule(reminder, roofTitle: roof(reminder.roofID)?.title)
    }

    func deleteReminder(_ reminder: EaveReminder) {
        NotificationManager.shared.cancel(reminder)
        reminders.removeAll { $0.id == reminder.id }
    }

    // MARK: Toast

    func flash(_ message: String) {
        toast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in
            if self?.toast == message { self?.toast = nil }
        }
    }

    // MARK: Persistence

    private func saveRoofs() {
        if let data = try? JSONEncoder().encode(roofs) {
            UserDefaults.standard.set(data, forKey: roofsKey)
        }
    }
    private func loadRoofs() {
        guard let data = UserDefaults.standard.data(forKey: roofsKey),
              let decoded = try? JSONDecoder().decode([RoofRecord].self, from: data) else { return }
        roofs = decoded
    }
    private func saveReminders() {
        if let data = try? JSONEncoder().encode(reminders) {
            UserDefaults.standard.set(data, forKey: remindersKey)
        }
    }
    private func loadReminders() {
        guard let data = UserDefaults.standard.data(forKey: remindersKey),
              let decoded = try? JSONDecoder().decode([EaveReminder].self, from: data) else { return }
        reminders = decoded
    }

    // MARK: Aggregate analytics (for Reports / Roofs header)

    var totalLinear: Double {
        roofs.reduce(0) { $0 + EaveEngine.summary(for: $1).totalLinear }
    }
    var ventilatedCount: Int {
        roofs.filter { EaveEngine.summary(for: $0).ventSufficient }.count
    }
    var openDefects: Int {
        roofs.reduce(0) { $0 + $1.defects.count }
    }
    var averageReadiness: Double {
        guard !roofs.isEmpty else { return 0 }
        return roofs.reduce(0) { $0 + EaveEngine.summary(for: $1).readiness } / Double(roofs.count)
    }
}

// MARK: - Photo store (local Documents directory)

enum PhotoStore {
    static var dir: URL {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("EavePhotos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    @discardableResult
    static func save(_ image: UIImage) -> String? {
        let name = UUID().uuidString + ".jpg"
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        do {
            try data.write(to: dir.appendingPathComponent(name))
            return name
        } catch { return nil }
    }

    static func load(_ name: String?) -> UIImage? {
        guard let name = name else { return nil }
        return UIImage(contentsOfFile: dir.appendingPathComponent(name).path)
    }

    static func delete(_ name: String?) {
        guard let name = name else { return }
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
    }
}
