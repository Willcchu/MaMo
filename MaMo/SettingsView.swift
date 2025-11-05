//
//  SettingsView.swift
//  MaMo
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var userSettings: UserSettings
    @ObservedObject private var tplStore = TemplateStore.shared
    @ObservedObject private var billManager = CyclingBillManager.shared   // ✅ 新增：周期账单管理
    @State private var showTZPicker = false

    var body: some View {
        NavigationView {
            List {
                // MARK: General Section
                Section("General") {
                    Toggle(isOn: $userSettings.prefersRightHandMode) {
                        Label("Right-hand mode", systemImage: "hand.draw")
                    }

                    // ✅ 每月结算周期设置
                    HStack {
                        Label("Monthly Cycle Start", systemImage: "calendar")
                        Spacer()
                        Stepper(value: $userSettings.monthStartDay, in: 1...28, step: 1) {
                            Text("Day \(userSettings.monthStartDay)")
                                .foregroundColor(.primary)
                                .fontWeight(.medium)
                        }
                        .onChange(of: userSettings.monthStartDay) { newValue in
                            // 每当用户修改周期起始日，就重新计算当前账单周期
                            billManager.checkCycleAndArchiveIfNeeded(startDay: newValue)
                        }
                    }

                    // ✅ 时区选择
                    HStack {
                        Label("Time Zone", systemImage: "clock")
                        Spacer()
                        Button(TimeZone(identifier: userSettings.timeZoneIdentifier)?.abbreviation() ?? "TZ") {
                            showTZPicker = true
                        }
                        .foregroundColor(.primary)
                    }
                }

                // MARK: Templates Section
                Section("Templates") {
                    if tplStore.templates.isEmpty {
                        Text("No templates yet")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(tplStore.templates) { tpl in
                            HStack {
                                Image(systemName: tpl.category?.icon ?? "bookmark")
                                VStack(alignment: .leading) {
                                    Text(tpl.title).font(.subheadline).fontWeight(.semibold)
                                    if let name = tpl.category?.name {
                                        Text(name).font(.caption).foregroundColor(.secondary)
                                    }
                                }
                                Spacer()
                                Text("$\(tpl.amountText)")
                                    .font(.subheadline)
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    tplStore.remove(tpl.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                        Button(role: .destructive) {
                            tplStore.clearAll()
                        } label: {
                            Label("Clear all templates", systemImage: "trash")
                        }
                    }
                }

                // MARK: Cycle Info Section
                Section("Current Cycle") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Start: \(billManager.currentCycle.startDate.formatted(date: .abbreviated, time: .omitted))")
                        Text("End: \(billManager.currentCycle.endDate.formatted(date: .abbreviated, time: .omitted))")
                        Text("Transactions this cycle: \(billManager.currentCycle.transactions.count)")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .font(.subheadline)
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showTZPicker) {
                TZPicker(selectedIdentifier: $userSettings.timeZoneIdentifier)
            }
        }
        .tint(.black)
    }
}

// MARK: - TimeZone Picker
private struct TZPicker: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedIdentifier: String

    @State private var filter: String = ""
    private var items: [String] {
        TimeZone.knownTimeZoneIdentifiers.filter { id in
            filter.isEmpty || id.localizedCaseInsensitiveContains(filter)
        }
    }

    var body: some View {
        NavigationView {
            List {
                ForEach(items, id: \.self) { id in
                    Button {
                        selectedIdentifier = id
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(id).font(.subheadline)
                                if let tz = TimeZone(identifier: id) {
                                    Text("\(tz.identifier) — \(tz.abbreviation() ?? "")")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                            if id == selectedIdentifier {
                                Image(systemName: "checkmark").foregroundColor(.accentColor)
                            }
                        }
                        .foregroundColor(.primary)
                    }
                }
            }
            .navigationTitle("Select Time Zone")
            .searchable(text: $filter, placement: .navigationBarDrawer(displayMode: .always))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(.black)
    }
}

#Preview {
    SettingsView()
        .environmentObject(UserSettings())
}
