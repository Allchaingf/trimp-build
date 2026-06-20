//
//  NotificationManager.swift
//  TrimBuild
//
//  Real local notifications via UNUserNotificationCenter — schedule & cancel.
//

import Foundation
import UserNotifications
import SwiftUI

final class NotificationManager: ObservableObject {
    @Published var authorized: Bool = false
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = false

    private let center = UNUserNotificationCenter.current()

    init() { refreshStatus() }

    func refreshStatus() {
        center.getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
            }
        }
    }

    /// Requests permission; calls back with the granted flag on the main queue.
    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                self?.authorized = granted
                self?.notificationsEnabled = granted
                completion?(granted)
            }
        }
    }

    func schedule(_ reminder: TrimReminder) {
        guard reminder.enabled else { cancel(reminder); return }

        let content = UNMutableNotificationContent()
        content.title = reminder.displayTitle
        var body = "Trim Build reminder"
        if !reminder.roomTitle.isEmpty { body = "Room: \(reminder.roomTitle)" }
        content.body = body
        content.sound = .default

        let trigger = makeTrigger(for: reminder)
        let request = UNNotificationRequest(identifier: reminder.notificationID,
                                            content: content, trigger: trigger)
        center.add(request) { error in
            if let error = error { print("Schedule error: \(error)") }
        }
    }

    func cancel(_ reminder: TrimReminder) {
        center.removePendingNotificationRequests(withIdentifiers: [reminder.notificationID])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    /// Re-syncs all reminders (called after a bulk change or toggle).
    func resyncAll(_ reminders: [TrimReminder]) {
        cancelAll()
        guard notificationsEnabled else { return }
        for r in reminders where r.enabled { schedule(r) }
    }

    private func makeTrigger(for reminder: TrimReminder) -> UNNotificationTrigger {
        let cal = Calendar.current
        switch reminder.repeatRule {
        case .none:
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute],
                                           from: max(reminder.date, Date().addingTimeInterval(5)))
            return UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        case .daily:
            let comps = cal.dateComponents([.hour, .minute], from: reminder.date)
            return UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        case .weekly:
            let comps = cal.dateComponents([.weekday, .hour, .minute], from: reminder.date)
            return UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        }
    }
}
