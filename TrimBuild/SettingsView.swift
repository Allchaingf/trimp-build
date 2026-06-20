//
//  SettingsView.swift
//  TrimBuild
//
//  Every control is wired: theme applies instantly, defaults flow into new rooms,
//  notifications hit UNUserNotificationCenter, and data can be cleared.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppDataStore
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.presentationMode) var presentationMode

    @AppStorage("defaultTrimType") private var defTrim = TrimType.skirting.rawValue
    @AppStorage("defaultUnits") private var defUnits = Units.meters.rawValue
    @AppStorage("defaultCurrency") private var defCurrency = "USD"
    @AppStorage("defaultStickLength") private var defStick = 2.4
    @AppStorage("defaultCutWaste") private var defWaste = 8.0

    @State private var toast: String?
    @State private var showClearConfirm = false

    private let currencies = ["USD", "EUR", "GBP", "CAD", "AUD"]

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {

                    // Appearance
                    SectionTitle(text: "Appearance", icon: "paintbrush.fill")
                    TBCard {
                        VStack(alignment: .leading, spacing: 12) {
                            FieldLabel(text: "Theme — applies instantly")
                            HStack(spacing: 10) {
                                ForEach(AppTheme.allCases) { t in
                                    themeChip(t)
                                }
                            }
                        }
                    }

                    // Defaults
                    SectionTitle(text: "Defaults for new rooms", icon: "slider.horizontal.3")
                    TBCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Group {
                                FieldLabel(text: "Trim Type")
                                ChipPicker(items: TrimType.allCases,
                                           selection: Binding(get: { TrimType(rawValue: defTrim) ?? .skirting },
                                                              set: { defTrim = $0.rawValue }),
                                           label: { $0.short }, icon: { $0.icon })
                                Divider().background(TB.divider)
                                FieldLabel(text: "Units")
                                WrapSelector(items: Units.allCases,
                                             selection: Binding(get: { Units(rawValue: defUnits) ?? .meters },
                                                                set: { defUnits = $0.rawValue }),
                                             label: { $0.label })
                            }
                            Group {
                                Divider().background(TB.divider)
                                FieldLabel(text: "Currency")
                                ChipPicker(items: currencies.map { IDString($0) },
                                           selection: Binding(get: { IDString(defCurrency) }, set: { defCurrency = $0.value }),
                                           label: { $0.value })
                                Divider().background(TB.divider)
                                TBSlider(title: "Stick Length", value: $defStick, range: 1.0...6.0, step: 0.1, suffix: "m")
                                TBSlider(title: "Cut Waste", value: $defWaste, range: 0...25, step: 1, suffix: "%")
                            }
                        }
                    }

                    // Notifications
                    SectionTitle(text: "Notifications", icon: "bell.fill")
                    TBCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Toggle(isOn: Binding(get: { notifications.notificationsEnabled },
                                                 set: { setNotifications($0) })) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Local reminders").font(.system(size: 15, weight: .bold)).foregroundColor(TB.onCard)
                                    Text(notifications.authorized ? "Allowed by the system" : "Permission required")
                                        .font(.system(size: 11)).foregroundColor(TB.onCardMuted)
                                }
                            }.toggleStyle(SwitchToggleStyle(tint: TB.primary))

                            if notifications.notificationsEnabled {
                                Divider().background(TB.divider)
                                Text("\(store.reminders.filter { $0.enabled }.count) active reminder(s)")
                                    .font(.system(size: 12)).foregroundColor(TB.onCardSub)
                                TBButton(title: "Re-sync Reminders", icon: "arrow.triangle.2.circlepath", kind: .secondary) {
                                    notifications.resyncAll(store.reminders); toast = "Reminders re-synced"
                                }
                            }
                        }
                    }

                    // Data
                    SectionTitle(text: "Data", icon: "externaldrive.fill")
                    TBCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Rooms stored").font(.system(size: 14, weight: .semibold)).foregroundColor(TB.onCard)
                                Spacer()
                                Text("\(store.rooms.count)").font(.system(size: 14, weight: .heavy)).foregroundColor(TB.primary)
                            }
                            Text("Everything stays on this device. No account, no cloud.")
                                .font(.system(size: 11)).foregroundColor(TB.onCardMuted)
                            TBButton(title: "Clear All Data", icon: "trash.fill", kind: .danger) { showClearConfirm = true }
                        }
                    }

                    // About
                    SectionTitle(text: "About", icon: "info.circle.fill")
                    TBCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "ruler.fill").foregroundColor(TB.primary)
                                Text("Trim Build").font(.system(size: 16, weight: .heavy)).foregroundColor(TB.onCard)
                                Spacer()
                                Text("v1.0").font(.system(size: 12, weight: .bold)).foregroundColor(TB.onCardMuted)
                            }
                            Text("Pocket linear-trim calculator: perimeter, corners, miters and a stick-by-stick cut list. Estimates only — verify on site before cutting.")
                                .font(.system(size: 12)).foregroundColor(TB.onCardSub)
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.vertical, 12)
            }
            .background(TB.bgGradient.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { presentationMode.wrappedValue.dismiss() }
                        .foregroundColor(TB.primary).font(.system(size: 16, weight: .bold))
                }
            }
            .actionSheet(isPresented: $showClearConfirm) {
                ActionSheet(title: Text("Clear all data?"),
                            message: Text("This permanently deletes all rooms and reminders on this device."),
                            buttons: [
                                .destructive(Text("Delete everything")) { clearAll() },
                                .cancel()
                            ])
            }
            .toast($toast)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .preferredColorScheme(theme.colorScheme)
    }

    private func themeChip(_ t: AppTheme) -> some View {
        let active = theme.theme == t
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { theme.theme = t }
            toast = "\(t.label) theme"
        } label: {
            VStack(spacing: 8) {
                Image(systemName: t.icon).font(.system(size: 20, weight: .bold))
                    .foregroundColor(active ? TB.onPrimary : TB.onCardSub)
                Text(t.label).font(.system(size: 12, weight: .bold))
                    .foregroundColor(active ? TB.onPrimary : TB.onCardSub)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(active ? AnyView(TB.primaryGradient) : AnyView(TB.cardAlt))
            .cornerRadius(14)
        }.buttonStyle(PressableStyle())
    }

    private func setNotifications(_ on: Bool) {
        if on {
            notifications.requestAuthorization { granted in
                if granted {
                    notifications.notificationsEnabled = true
                    notifications.resyncAll(store.reminders)
                    toast = "Notifications enabled"
                } else {
                    notifications.notificationsEnabled = false
                    toast = "Enable in iOS Settings"
                }
            }
        } else {
            notifications.notificationsEnabled = false
            notifications.cancelAll()
            toast = "Notifications off"
        }
    }

    private func clearAll() {
        store.rooms = []
        store.reminders = []
        store.selectedRoomID = nil
        store.saveRooms(); store.saveReminders()
        notifications.cancelAll()
        toast = "All data cleared"
    }
}
