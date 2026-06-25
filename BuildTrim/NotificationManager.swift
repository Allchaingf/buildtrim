//
//  NotificationManager.swift
//  BuildTrim — Eave Trim
//
//  Real UNUserNotificationCenter scheduling for local upkeep nudges:
//  check vents / attic damp, inspect joints after wind, buy more board.
//

import Foundation
import Combine
import UserNotifications

final class NotificationManager: NSObject, ObservableObject {
    static let shared = NotificationManager()

    @Published var authorized: Bool = false

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        refreshAuthorization()
    }

    func refreshAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
            }
        }
    }

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion?(granted)
            }
        }
    }

    func schedule(_ reminder: EaveReminder, roofTitle: String?) {
        requestAuthorization { granted in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = reminder.kind.rawValue
            var body = reminder.kind.body
            if let t = roofTitle, !t.isEmpty { body += "\nRoof: \(t)" }
            content.body = body
            content.sound = .default

            var triggerDate = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute], from: reminder.date)

            let repeats = reminder.repeats != .once
            switch reminder.repeats {
            case .weekly:
                triggerDate = Calendar.current.dateComponents([.weekday, .hour, .minute], from: reminder.date)
            case .monthly:
                triggerDate = Calendar.current.dateComponents([.day, .hour, .minute], from: reminder.date)
            case .seasonal:
                // Approximate a quarterly nudge with a monthly repeat on day 1.
                triggerDate = Calendar.current.dateComponents([.day, .hour, .minute], from: reminder.date)
            case .once:
                break
            }

            let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: repeats)
            let request = UNNotificationRequest(identifier: reminder.notificationID,
                                                content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
        }
    }

    func cancel(_ reminder: EaveReminder) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [reminder.notificationID])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler:
                                            @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }
}
