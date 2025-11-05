//
//  CyclingBillManager.swift
//  MaMo
//
//  Created by CHUN CHU on 2025-11-05.
//

import SwiftUI
import Charts

final class CyclingBillManager: ObservableObject {
    static let shared = CyclingBillManager()
    
    @Published private(set) var archivedBills: [BillCycle] = []
    @Published var currentCycle: BillCycle
    
    private let txStore = TransactionStore.shared
    private let calendar = Calendar.current
    
    private init() {
        let start = Self.currentCycleStart(for: UserSettings().monthStartDay)
        self.currentCycle = BillCycle(id: UUID(), startDate: start, endDate: Self.nextCycleStart(for: start))
    }
    
    // 计算当前周期开始日期
    static func currentCycleStart(for startDay: Int) -> Date {
        let now = Date()
        let calendar = Calendar.current
        var comps = calendar.dateComponents([.year, .month, .day], from: now)
        comps.day = startDay
        let thisMonthStart = calendar.date(from: comps)!
        if now < thisMonthStart {
            return calendar.date(byAdding: .month, value: -1, to: thisMonthStart)!
        } else {
            return thisMonthStart
        }
    }
    
    static func nextCycleStart(for start: Date) -> Date {
        Calendar.current.date(byAdding: .month, value: 1, to: start)!
    }
    
    // 检查并在周期结束后自动归档
    func checkCycleAndArchiveIfNeeded(startDay: Int) {
        let now = Date()
        if now >= currentCycle.endDate {
            archiveCurrentCycle()
            let newStart = Self.currentCycleStart(for: startDay)
            currentCycle = BillCycle(id: UUID(), startDate: newStart, endDate: Self.nextCycleStart(for: newStart))
            txStore.clearAll() // ✅ 自动清零
        }
    }
    
    private func archiveCurrentCycle() {
        let txs = txStore.items
        guard !txs.isEmpty else { return }
        let bill = BillCycle(id: UUID(), startDate: currentCycle.startDate, endDate: currentCycle.endDate, transactions: txs)
        archivedBills.append(bill)
    }
}

// MARK: - Model
struct BillCycle: Identifiable, Hashable {
    let id: UUID
    let startDate: Date
    let endDate: Date
    var transactions: [Transaction] = []
    
    var totalAmount: Double {
        transactions.compactMap { Double($0.amountText) }.reduce(0, +)
    }
    
    var categorySummary: [String: Double] {
        Dictionary(grouping: transactions, by: { $0.category?.name ?? "Other" }).mapValues {
            $0.compactMap { Double($0.amountText) }.reduce(0, +)
        }
    }
}
