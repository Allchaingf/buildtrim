//
//  SettingsView.swift
//  BuildTrim — Eave Trim
//
//  Every control is wired: theme (preferredColorScheme), accent, units,
//  currency, notifications and local data management.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @ObservedObject private var notifier = NotificationManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showClear = false

    private let currencies = ["$", "£", "€", "₽", "¥"]

    var body: some View {
        ZStack {
            BTBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {

                    // Appearance
                    settingsCard("Appearance", "paintbrush.fill") {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Theme").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                            HStack(spacing: 8) {
                                ForEach(AppThemeMode.allCases) { m in
                                    themeButton(m)
                                }
                            }
                            Divider()
                            Toggle(isOn: $theme.accentIsYellow) {
                                HStack(spacing: 8) {
                                    Circle().fill(theme.accent).frame(width: 16, height: 16)
                                    Text("Yellow accent").font(.system(size: 14, weight: .semibold)).foregroundColor(BTColor.inkPrimary)
                                }
                            }.toggleStyle(SwitchToggleStyle(tint: theme.accent))
                        }
                    }

                    // Units & currency
                    settingsCard("Units & Currency", "ruler.fill") {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Measurement").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                            HStack(spacing: 8) {
                                unitButton("Metric (m)", !theme.useImperial) { theme.useImperial = false }
                                unitButton("Imperial (ft)", theme.useImperial) { theme.useImperial = true }
                            }
                            Divider()
                            StringChips(title: "Currency", options: currencies, selection: $theme.currencySymbol)
                            Text("Sample: \(theme.money(1234.5)) · 12.5 \(theme.unitLength) · 8 \(theme.unitArea)")
                                .font(.system(size: 11)).foregroundColor(BTColor.inkMuted)
                        }
                    }

                    // Notifications
                    settingsCard("Notifications", "bell.fill") {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: notifier.authorized ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(notifier.authorized ? BTColor.statusOK : BTColor.statusWarn)
                                Text(notifier.authorized ? "Allowed" : "Not allowed")
                                    .font(.system(size: 14, weight: .semibold)).foregroundColor(BTColor.inkPrimary)
                                Spacer()
                                Text("\(store.reminders.count) scheduled").font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                            }
                            if !notifier.authorized {
                                BTSecondaryButton(title: "Enable Notifications", icon: "bell.fill") { notifier.requestAuthorization() }
                            }
                            if !store.reminders.isEmpty {
                                BTGhostButton(title: "Cancel All Reminders", icon: "bell.slash.fill", tint: BTColor.danger) {
                                    for r in store.reminders { notifier.cancel(r) }
                                    store.reminders.removeAll()
                                    store.flash("Reminders cancelled")
                                }
                            }
                        }
                    }

                    // Data
                    settingsCard("Local Data", "internaldrive.fill") {
                        VStack(alignment: .leading, spacing: 12) {
                            InfoRow(label: "Eaves runs", value: "\(store.roofs.count)")
                            InfoRow(label: "Defects logged", value: "\(store.openDefects)")
                            InfoRow(label: "Storage", value: "On this device only")
                            Button(action: { showClear = true }) {
                                HStack { Image(systemName: "trash.fill"); Text("Clear All Data").fontWeight(.semibold) }
                                    .font(.system(size: 15)).foregroundColor(.white)
                                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(BTColor.danger))
                            }
                            Button(action: { hasCompletedOnboarding = false }) {
                                Text("Replay Onboarding").font(.system(size: 13, weight: .semibold)).foregroundColor(BTColor.rafter)
                            }
                        }
                    }

                    // Privacy / about
                    settingsCard("Privacy", "lock.shield.fill") {
                        Text("Build Trim has no account and no sign-in. Every roof, photo, layout, calculation and PDF stays on this device. Nothing is uploaded — you choose when to export or share.")
                            .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                    }

                    Text("Build Trim · Eave Trim · v1.0")
                        .font(.system(size: 11)).foregroundColor(BTColor.onDarkMuted)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { notifier.refreshAuthorization() }
        .alert(isPresented: $showClear) {
            Alert(title: Text("Clear all data?"),
                  message: Text("This permanently deletes every eaves run, photo and reminder on this device."),
                  primaryButton: .destructive(Text("Clear Everything")) { clearAll() },
                  secondaryButton: .cancel())
        }
    }

    private func themeButton(_ m: AppThemeMode) -> some View {
        let on = theme.mode == m
        return Button(action: {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { theme.mode = m }
        }) {
            VStack(spacing: 6) {
                Image(systemName: m.icon).font(.system(size: 18))
                Text(m.label).font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(on ? BTColor.bg : BTColor.inkSecondary)
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(ZStack {
                RoundedRectangle(cornerRadius: 12).fill(Color.white)
                if on { RoundedRectangle(cornerRadius: 12).fill(BTGradient.primaryButton) }
            })
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BTColor.cardBorder, lineWidth: on ? 0 : 1))
        }.buttonStyle(PlainButtonStyle())
    }

    private func unitButton(_ t: String, _ on: Bool, _ act: @escaping () -> Void) -> some View {
        Text(t).font(.system(size: 13, weight: .semibold))
            .foregroundColor(on ? BTColor.bg : BTColor.inkSecondary)
            .frame(maxWidth: .infinity).padding(.vertical, 10)
            .background(ZStack { RoundedRectangle(cornerRadius: 10).fill(Color.white)
                if on { RoundedRectangle(cornerRadius: 10).fill(BTGradient.secondaryButton) } })
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(BTColor.cardBorder, lineWidth: on ? 0 : 1))
            .onTapGesture(perform: act)
    }

    private func settingsCard<C: View>(_ title: String, _ icon: String, @ViewBuilder content: () -> C) -> some View {
        BTCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: icon).foregroundColor(BTColor.primary)
                    Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                }
                content()
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func clearAll() {
        for r in store.reminders { notifier.cancel(r) }
        for roof in store.roofs { PhotoStore.delete(roof.photoName); roof.defects.forEach { PhotoStore.delete($0.photoName) } }
        store.roofs.removeAll()
        store.reminders.removeAll()
        store.flash("All data cleared")
    }
}
