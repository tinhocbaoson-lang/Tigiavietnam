import SwiftUI

struct ContentView: View {
    @State private var dashboard: MarketDashboardData = SampleMarketData.placeholder
    @State private var isLoading = false
    @State private var selectedTab = 0

    private let service = MarketDataService()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Chuyên mục", selection: $selectedTab) {
                    Text("Tỷ giá").tag(0)
                    Text("Giá vàng").tag(1)
                    Text("Lãi suất").tag(2)
                }
                .pickerStyle(.segmented)
                .padding()

                Group {
                    switch selectedTab {
                    case 0:
                        exchangeRatesList
                    case 1:
                        goldPricesList
                    default:
                        interestRatesList
                    }
                }
            }
            .navigationTitle("Tỷ Giá Việt Nam")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await loadData(forceRefresh: true) }
                    } label: {
                        if isLoading {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(isLoading)
                }
            }
            .task {
                await loadData(forceRefresh: false)
            }
        }
    }

    private var exchangeRatesList: some View {
        List(dashboard.exchangeRates) { item in
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(item.currencyCode) • \(item.currencyName)")
                        .font(.headline)
                    Text("Cập nhật: \(item.updatedAt)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    if let buy = item.buyTransfer ?? item.buyCash {
                        Text("Mua: \(formatVND(buy))")
                            .font(.subheadline)
                    }
                    if let sell = item.sell {
                        Text("Bán: \(formatVND(sell))")
                            .font(.subheadline.bold())
                    }
                }
            }
        }
        .refreshable {
            await loadData(forceRefresh: true)
        }
    }

    private var goldPricesList: some View {
        List(dashboard.goldPrices) { item in
            VStack(alignment: .leading, spacing: 6) {
                Text(item.name)
                    .font(.headline)
                HStack {
                    Text("Mua: \(formatPrice(item.buyPrice, unit: item.unit))")
                    Spacer()
                    Text("Bán: \(formatPrice(item.sellPrice, unit: item.unit))")
                        .bold()
                }
                .font(.subheadline)
                Text("\(item.source) • \(item.unit)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .refreshable {
            await loadData(forceRefresh: true)
        }
    }

    private var interestRatesList: some View {
        List(dashboard.interestRates) { item in
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.bankName)
                        .font(.headline)
                    Text("Kỳ hạn: \(item.term)\(item.note.map { " • \($0)" } ?? "")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(String(format: "%.2f%%/năm", item.ratePercent))
                    .font(.headline)
                    .foregroundStyle(.blue)
            }
        }
        .refreshable {
            await loadData(forceRefresh: true)
        }
    }

    private func loadData(forceRefresh: Bool) async {
        isLoading = true
        defer { isLoading = false }
        dashboard = await service.fetchDashboard(forceRefresh: forceRefresh)
    }

    private func formatVND(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let str = formatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
        return "\(str) đ"
    }

    private func formatPrice(_ value: Double, unit: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = unit.contains("USD") ? 2 : 0
        let str = formatter.string(from: NSNumber(value: value)) ?? "\(value)"
        return str
    }
}
