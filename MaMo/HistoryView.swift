//
//  HistoryView.swift
//  MaMo
//
//  Created by CHUN CHU on 2025-10-23.
//  Updated with monthly cycling + chart analysis.
//

import SwiftUI
import Charts

struct HistoryView: View {
    @ObservedObject private var billManager = CyclingBillManager.shared
    @State private var showChart = true
    @State private var selectedBill: BillCycle?
    
    var body: some View {
        NavigationView {
            VStack {
                if billManager.archivedBills.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(billManager.archivedBills.sorted(by: { $0.startDate > $1.startDate })) { bill in
                            Section(
                                header: Text("\(bill.startDate.formatted(date: .abbreviated, time: .omitted)) – \(bill.endDate.formatted(date: .abbreviated, time: .omitted))")
                            ) {
                                HStack {
                                    Text("Total:")
                                        .font(.subheadline)
                                    Spacer()
                                    Text("$\(bill.totalAmount, specifier: "%.2f")")
                                        .font(.headline)
                                }
                                .padding(.vertical, 6)
                                .onTapGesture {
                                    withAnimation {
                                        selectedBill = (selectedBill == bill) ? nil : bill
                                    }
                                }
                                
                                if selectedBill == bill {
                                    ChartView(bill: bill)
                                        .frame(height: 220)
                                        .transition(.opacity)
                                }
                                
                                ForEach(bill.transactions) { tx in
                                    row(tx)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .tint(.black)
        }
    }
    
    private func row(_ tx: Transaction) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(colorFromName(tx.category?.colorName ?? "gray").opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: tx.category?.icon ?? "tag")
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(tx.category?.name ?? "—")
                    .font(.subheadline).fontWeight(.semibold)
                if !tx.note.isEmpty {
                    Text(tx.note)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("$\(tx.amountText)")
                    .font(.headline)
                Text(tx.date, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 6)
    }
    
    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "list.bullet.rectangle")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text("No archived bills yet")
                .font(.headline)
            Text("Once a cycle ends, your transactions will appear here.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.top, 40)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Chart View
private struct ChartView: View {
    var bill: BillCycle
    
    struct Slice: Identifiable {
        let id = UUID()
        let category: String
        let amount: Double
    }
    
    private var data: [Slice] {
        bill.categorySummary.map { Slice(category: $0.key, amount: $0.value) }
    }
    
    var body: some View {
        Chart(data) { slice in
            SectorMark(
                angle: .value("Amount", slice.amount),
                innerRadius: .ratio(0.6),
                angularInset: 1
            )
            .foregroundStyle(by: .value("Category", slice.category))
            .annotation(position: .overlay) {
                Text(slice.category)
                    .font(.caption2)
                    .foregroundColor(.white)
            }
        }
        .chartLegend(.visible)
    }
}

#Preview {
    HistoryView()
        .environmentObject(TransactionStore.shared)
}
