import SwiftUI

struct SelectedChartContext: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let unit: String
    let currentPrice: Double
    let trend: TrendDirection
    let points: [PriceHistoryPoint]
}

struct ContentView: View {
    @State private var dashboard: MarketDashboardData = SampleMarketData.placeholder
    @State private var isLoading = false
    @State private var selectedTab = 0
    @State private var chartContext: SelectedChartContext?

    private let service = MarketDataService()
    private let cache = CacheManager.shared

    var body: some View {
        TabView(selection: $selectedTab) {
            overviewTab
                .tabItem {
                    Label("Thị trường", systemImage: "chart.line.uptrend.xyaxis")
                }
                .tag(0)

            converterTab
                .tabItem {
                    Label("Đổi tiền", systemImage: "arrow.left.arrow.right")
                }
                .tag(1)

            interestTab
                .tabItem {
                    Label("Tính lãi", systemImage: "banknote")
                }
                .tag(2)
        }
        .tint(Color(red: 0.06, green: 0.46, blue: 0.43))
        .sheet(item: $chartContext) { ctx in
            PriceHistoryChartSheet(
                title: ctx.title,
                subtitle: ctx.subtitle,
                unit: ctx.unit,
                currentPrice: ctx.currentPrice,
                trend: ctx.trend,
                points: ctx.points
            )
        }
        .task {
            await loadData(forceRefresh: false)
        }
    }

    // MARK: - Tab 1: Thị trường Vàng miếng, Vàng nhẫn & Tỷ giá

    private var overviewTab: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    heroHeaderCard

                    // Giá vàng miếng & vàng nhẫn
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Giá vàng trong nước", systemImage: "sparkles")
                                .font(.headline)
                            Spacer()
                            Text("Chạm thẻ xem biểu đồ")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        ForEach(dashboard.goldPrices) { gold in
                            Button {
                                openGoldChart(gold)
                            } label: {
                                goldCardView(gold)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Tỷ giá ngoại tệ
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Tỷ giá ngoại tệ", systemImage: "dollarsign.arrow.circlepath")
                                .font(.headline)
                            Spacer()
                            Text("Chạm để xem biểu đồ")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        VStack(spacing: 0) {
                            ForEach(dashboard.exchangeRates) { rate in
                                Button {
                                    openRateChart(rate)
                                } label: {
                                    rateRowView(rate)
                                }
                                .buttonStyle(.plain)

                                if rate.id != dashboard.exchangeRates.last?.id {
                                    Divider()
                                        .padding(.leading, 52)
                                }
                            }
                        }
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Tỷ Giá Việt Nam")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await loadData(forceRefresh: true) }
                    } label: {
                        if isLoading {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise.circle.fill")
                                .font(.title3)
                        }
                    }
                    .disabled(isLoading)
                    .accessibilityLabel("Cập nhật dữ liệu")
                }
            }
            .refreshable {
                await loadData(forceRefresh: true)
            }
        }
    }

    // MARK: - Tab 2: Đổi tiền hai chiều

    private var converterTab: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    CurrencyConverterView(rates: dashboard.exchangeRates)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Đổi Tiền Hai Chiều")
        }
    }

    // MARK: - Tab 3: Tính tiền lãi tiết kiệm

    private var interestTab: some View {
        NavigationStack {
            InterestCalculatorView(items: dashboard.interestRates)
                .navigationTitle("Tính Tiền Lãi")
        }
    }

    // MARK: - Subviews

    private var heroHeaderCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("BẢNG TIN TÀI CHÍNH")
                        .font(.caption.bold())
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.8))
                    Text("Tỷ Giá & Vàng Hôm Nay")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                }
                Spacer()
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 28))
                    .foregroundStyle(.yellow)
                    .padding(10)
                    .background(.white.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            HStack(spacing: 12) {
                if let usd = dashboard.exchangeRates.first(where: { $0.currencyCode == "USD" }) {
                    quickMetricPill(title: "USD Bán ra", value: VNFormat.vnd(usd.sell), trend: usd.trend)
                }
                if let sjc = dashboard.goldPrices.first {
                    quickMetricPill(title: sjc.category.rawValue, value: "\(VNFormat.decimal(sjc.sellPrice / 1_000_000, fractionDigits: 1)) triệu", trend: sjc.trend)
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.14, blue: 0.28),
                    Color(red: 0.06, green: 0.44, blue: 0.41)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(color: Color(red: 0.05, green: 0.25, blue: 0.32).opacity(0.25), radius: 10, y: 5)
    }

    private func quickMetricPill(title: String, value: String, trend: TrendDirection) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
            HStack(spacing: 6) {
                Text(value)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Image(systemName: trend == .down ? "arrow.down.right" : "arrow.up.right")
                    .font(.caption2.bold())
                    .foregroundStyle(trend == .down ? .red : .green)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func goldCardView(_ gold: GoldPriceItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Circle()
                        .fill(gold.category == .bar ? Color.yellow.opacity(0.22) : Color.orange.opacity(0.2))
                        .frame(width: 36, height: 36)
                        .overlay {
                            Image(systemName: gold.category == .bar ? "rectangle.fill" : "circle.circle.fill")
                                .foregroundStyle(gold.category == .bar ? .orange : .yellow)
                        }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(gold.name)
                            .font(.headline)
                        Text("\(gold.category.rawValue) • \(gold.updatedAt)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                TrendBadgeView(
                    trend: gold.trend,
                    deltaText: VNFormat.deltaVND(gold.delta)
                )
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Giá mua vào")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(VNFormat.vnd(gold.buyPrice))
                        .font(.subheadline.weight(.semibold))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Giá bán ra")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(VNFormat.vnd(gold.sellPrice))
                        .font(.headline)
                        .foregroundStyle(.orange)
                }
            }
            .padding(10)
            .background(Color(.tertiarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }

    private func rateRowView(_ rate: ExchangeRateItem) -> some View {
        HStack(spacing: 12) {
            Text(flagEmoji(for: rate.currencyCode))
                .font(.title2)
                .frame(width: 40, height: 40)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(rate.currencyCode)
                        .font(.headline)
                    TrendBadgeView(
                        trend: rate.trend,
                        deltaText: VNFormat.deltaVND(rate.delta)
                    )
                }
                Text(rate.currencyName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text("Bán ra: \(VNFormat.vnd(rate.sell))")
                    .font(.subheadline.bold())
                Text("Mua chuyển khoản: \(VNFormat.vnd(rate.buyTransfer))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: - Actions & Helpers

    private func loadData(forceRefresh: Bool) async {
        isLoading = true
        defer { isLoading = false }
        dashboard = await service.fetchDashboard(forceRefresh: forceRefresh)
    }

    private func openGoldChart(_ gold: GoldPriceItem) {
        let pts = cache.history(for: "gold_\(gold.id)")
        chartContext = SelectedChartContext(
            title: gold.name,
            subtitle: "\(gold.category.rawValue) • Giá bán ra",
            unit: gold.unit,
            currentPrice: gold.sellPrice,
            trend: gold.trend,
            points: pts.isEmpty ? [PriceHistoryPoint(value: gold.sellPrice)] : pts
        )
    }

    private func openRateChart(_ rate: ExchangeRateItem) {
        let pts = cache.history(for: "fx_\(rate.id)")
        chartContext = SelectedChartContext(
            title: "\(rate.currencyCode) / VNĐ",
            subtitle: "\(rate.currencyName) • Giá ngân hàng bán ra",
            unit: "VNĐ",
            currentPrice: rate.sell,
            trend: rate.trend,
            points: pts.isEmpty ? [PriceHistoryPoint(value: rate.sell)] : pts
        )
    }

    private func flagEmoji(for code: String) -> String {
        switch code {
        case "USD": return "🇺🇸"
        case "GBP": return "🇬🇧"
        case "EUR": return "🇪🇺"
        case "JPY": return "🇯🇵"
        case "AUD": return "🇦🇺"
        case "SGD": return "🇸🇬"
        case "KRW": return "🇰🇷"
        case "CNY": return "🇨🇳"
        default: return "💱"
        }
    }
}
