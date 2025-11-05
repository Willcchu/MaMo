//
//  StatsView.swift
//  MaMo
//

import SwiftUI

struct StatsView: View {
    @ObservedObject private var store = TransactionStore.shared
    @State private var month = Date()

    private var monthTx: [Transaction] {
        store.items.filter { Calendar.current.isDate($0.date, equalTo: month, toGranularity: .month) }
    }

    private var total: Double {
        monthTx.reduce(0.0) { acc, tx in
            acc + (Double(tx.amountText) ?? 0.0)
        }
    }

    private var byCategory: [(name: String, total: Double, icon: String, color: Color)] {
        let grouped = Dictionary(grouping: monthTx) { $0.category?.name ?? "—" }
        return grouped.map { (key, arr) in
            let sum = arr.reduce(0.0) { $0 + (Double($1.amountText) ?? 0.0) }
            let any = arr.first
            let icon = any?.category?.icon ?? "tag"
            let color = colorFromName(any?.category?.colorName ?? "gray")
            return (name: key, total: sum, icon: icon, color: color)
        }
        .sorted { $0.total > $1.total }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header

                summaryCard

                if byCategory.isEmpty {
                    emptyState
                } else {
                    categoryBreakdown
                    barChart
                }
            }
            .padding(16)
        }
        .navigationTitle("Stats")
        .navigationBarTitleDisplayMode(.inline)
        .tint(.black)
    }

    private var header: some View {
        HStack {
            DatePicker("", selection: $month, displayedComponents: [.date])
                .datePickerStyle(.compact)
                .labelsHidden()
            Spacer()
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("This Month")
                .font(.caption).foregroundColor(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("$")
                    .font(.title2).foregroundColor(.secondary)
                Text(String(format: "%.2f", total))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.secondary.opacity(0.15)))
    }

    private var categoryBreakdown: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("By Category")
                .font(.caption).foregroundColor(.secondary)
            ForEach(byCategory, id: \.name) { item in
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(item.color.opacity(0.18))
                            .frame(width: 28, height: 28)
                        Image(systemName: item.icon)
                    }
                    Text(item.name)
                        .font(.subheadline)
                    Spacer()
                    Text(String(format: "$%.2f", item.total))
                        .font(.subheadline).fontWeight(.semibold)
                }
                .padding(.vertical, 6)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.secondary.opacity(0.15)))
    }

    private var barChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Top Categories")
                .font(.caption).foregroundColor(.secondary)
            let top = Array(byCategory.prefix(6))
            let maxVal = max(top.map(\.total).max() ?? 1, 1)

            VStack(spacing: 10) {
                ForEach(top, id: \.name) { item in
                    HStack(spacing: 10) {
                        Text(item.name)
                            .font(.caption)
                            .frame(width: 80, alignment: .leading)
                            .lineLimit(1)
                        GeometryReader { geo in
                            let w = geo.size.width * CGFloat(item.total / maxVal)
                            RoundedRectangle(cornerRadius: 8)
                                .fill(item.color.opacity(0.55))
                                .frame(width: w, height: 10)
                        }
                        .frame(height: 10)
                        Text(String(format: "$%.0f", item.total))
                            .font(.caption)
                            .frame(width: 56, alignment: .trailing)
                    }
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.secondary.opacity(0.15)))
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.bar.doc.horizontal")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text("No data for this month")
                .font(.headline)
            Text("Add some transactions to see insights here.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.top, 40)
        .frame(maxWidth: .infinity)
    }
}


#Preview {
    StatsView()
}
