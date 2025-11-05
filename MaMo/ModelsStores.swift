
//
//  ModelsStores.swift
//  MaMo
//
//  Shared models & persistence for MaMo
//

import SwiftUI

// MARK: - Helpers

/// 将可读颜色名转回 Color（与模板/交易持久化对应）
func colorFromName(_ name: String) -> Color {
    switch name.lowercased() {
    case "red": return .red
    case "orange": return .orange
    case "yellow": return .yellow
    case "green": return .green
    case "mint": return .mint
    case "teal": return .teal
    case "cyan": return .cyan
    case "blue": return .blue
    case "indigo": return .indigo
    case "purple": return .purple
    case "pink": return .pink
    case "brown": return .brown
    case "gray", "grey": return .gray
    default: return .gray
    }
}

func colorName(_ color: Color) -> String {
    // 简化：按常用色名回存（你也可以做更精细的映射）
    if color == .red { return "red" }
    if color == .orange { return "orange" }
    if color == .yellow { return "yellow" }
    if color == .green { return "green" }
    if color == .mint { return "mint" }
    if color == .teal { return "teal" }
    if color == .cyan { return "cyan" }
    if color == .blue { return "blue" }
    if color == .indigo { return "indigo" }
    if color == .purple { return "purple" }
    if color == .pink { return "pink" }
    if color == .brown { return "brown" }
    return "gray"
}

// MARK: - Models

struct CategoryDTO: Codable, Hashable {
    var name: String
    var icon: String
    var colorName: String
}

struct Transaction: Identifiable, Codable, Hashable {
    let id: UUID
    let amountText: String
    let category: CategoryDTO?
    let note: String
    let date: Date
    let timezoneIdentifier: String
}

struct TransactionTemplate: Identifiable, Codable, Hashable {
    let id: UUID
    let title: String       // 展示用途（默认 = 类别名或备注）
    let amountText: String
    let category: CategoryDTO?
    let note: String
}

// MARK: - Stores

final class TransactionStore: ObservableObject {
    static let shared = TransactionStore()
    @Published private(set) var items: [Transaction] = []

    private let key = "mamo.transactions.v1"

    private init() {
        load()
    }

    func add(_ tx: Transaction) {
        items.insert(tx, at: 0)
        save()
    }

    func clearAll() {
        items.removeAll()
        save()
    }

    private func save() {
        let data = try? JSONEncoder().encode(items)
        UserDefaults.standard.set(data, forKey: key)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let arr = try? JSONDecoder().decode([Transaction].self, from: data) else { return }
        items = arr
    }
}

final class TemplateStore: ObservableObject {
    static let shared = TemplateStore()
    @Published private(set) var templates: [TransactionTemplate] = []

    private let key = "mamo.templates.v1"

    private init() {
        load()
    }

    func add(_ tpl: TransactionTemplate) {
        // 去重：相同 title + amount + category + note 视为同模板
        if let idx = templates.firstIndex(where: {
            $0.title == tpl.title &&
            $0.amountText == tpl.amountText &&
            $0.category?.name == tpl.category?.name &&
            $0.note == tpl.note
        }) {
            templates[idx] = tpl
        } else {
            templates.insert(tpl, at: 0)
        }
        save()
    }

    func remove(_ id: UUID) {
        templates.removeAll { $0.id == id }
        save()
    }

    func clearAll() {
        templates.removeAll()
        save()
    }

    private func save() {
        let data = try? JSONEncoder().encode(templates)
        UserDefaults.standard.set(data, forKey: key)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let arr = try? JSONDecoder().decode([TransactionTemplate].self, from: data) else { return }
        templates = arr
    }
}
