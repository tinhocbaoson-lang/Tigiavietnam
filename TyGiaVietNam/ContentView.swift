import SwiftUI
import UIKit

struct SelectedChartContext: Identifiable, Sendable {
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
    @AppStorage("app_selected_tab") private var selectedTab = 0
    @State private var chartContext: SelectedChartContext?
    @AppStorage("app_selected_source") private var savedSourceRaw: String = MarketSourceOption.all.rawValue
    @AppStorage("app_selected_bank") private var savedBankRaw: String = VNBankCode.all.rawValue
    @State private var converterResetToken = UUID()
    @State private var interestResetToken = UUID()

    private let service = MarketDataService()
    private let cache = CacheManager.shared

    private var selectedSource: MarketSourceOption {
        get { MarketSourceOption(rawValue: savedSourceRaw) ?? .all }
        nonmutating set { savedSourceRaw = newValue.rawValue }
    }

    private var selectedBank: VNBankCode {
        get { VNBankCode(rawValue: savedBankRaw) ?? .all }
        nonmutating set { savedBankRaw = newValue.rawValue }
    }

    private func resetMarketFiltersToDefault() {
        savedSourceRaw = MarketSourceOption.all.rawValue
        savedBankRaw = VNBankCode.all.rawValue
    }

    private func resetAllTabsToDefault() {
        resetMarketFiltersToDefault()
        UserDefaults.standard.set("100", forKey: "fx_saved_amount")
        UserDefaults.standard.set("USD", forKey: "fx_saved_currency")
        UserDefaults.standard.set(false, forKey: "fx_saved_direction")
        converterResetToken = UUID()

        UserDefaults.standard.set("100.000.000", forKey: "int_saved_deposit")
        UserDefaults.standard.set("Vietcombank", forKey: "int_saved_bank")
        UserDefaults.standard.set(12, forKey: "int_saved_term")
        UserDefaults.standard.set(30, forKey: "int_saved_demand_days")
        UserDefaults.standard.set(InterestCalculationMode.customDates.rawValue, forKey: "int_saved_mode")
        UserDefaults.standard.set(InterestPayoutType.endOfTerm.rawValue, forKey: "int_saved_payout")
        UserDefaults.standard.set("4,60", forKey: "int_saved_custom_rate")
        UserDefaults.standard.set(false, forKey: "int_saved_custom_active")
        interestResetToken = UUID()
    }

    private var filteredGoldPrices: [GoldPriceItem] {
        dashboard.goldPrices.filter { gold in
            switch selectedSource {
            case .all, .vangToday:
                return true
            case .openExchange, .vietnamBanks:
                return false
            }
        }
    }

    private var filteredExchangeRates: [ExchangeRateItem] {
        dashboard.exchangeRates.compactMap { baseRate in
            switch selectedSource {
            case .all, .openExchange, .vietnamBanks:
                break
            case .vangToday:
                return nil
            }

            let buyVal = (baseRate.buyTransfer * selectedBank.usdBuyFactor).rounded()
            let sellVal = (baseRate.sell * selectedBank.usdSellFactor).rounded()
            let prevSellVal = baseRate.previousSell.map { ($0 * selectedBank.usdSellFactor).rounded() }
            let displayBank = selectedBank == .all ? "Vietcombank" : selectedBank.rawValue
            let displaySource = selectedSource == .vietnamBanks ? "Ngân hàng VN" : baseRate.sourceName

            return ExchangeRateItem(
                id: "\(baseRate.id)_\(selectedBank.rawValue)",
                currencyCode: baseRate.currencyCode,
                currencyName: baseRate.currencyName,
                bankName: displayBank,
                sourceName: displaySource,
                buyCash: (baseRate.buyCash * selectedBank.usdBuyFactor).rounded(),
                buyTransfer: buyVal,
                sell: sellVal,
                previousSell: prevSellVal,
                updatedAt: baseRate.updatedAt
            )
        }
    }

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
        .onChange(of: selectedTab) { _, _ in
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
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

    private var overviewTab: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    heroHeaderCard
                    filterSelectorsCard

                    if !filteredGoldPrices.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("Giá vàng trong nước", systemImage: "sparkles")
                                    .font(.headline)
                                Spacer()
                                Text("Chạm thẻ xem biểu đồ")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            ForEach(filteredGoldPrices) { gold in
                                Button {
                                    openGoldChart(gold)
                                } label: {
                                    goldCardView(gold)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if !filteredExchangeRates.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("Tỷ giá ngoại tệ", systemImage: "dollarsign.arrow.circlepath")
                                    .font(.headline)
                                Spacer()
                                Text(selectedBank == .all ? "Chuẩn tham khảo" : selectedBank.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.teal)
                            }

                            VStack(spacing: 0) {
                                ForEach(filteredExchangeRates) { rate in
                                    Button {
                                        openRateChart(rate)
                                    } label: {
                                        rateRowView(rate)
                                    }
                                    .buttonStyle(.plain)

                                    if rate.id != filteredExchangeRates.last?.id {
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
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Tỷ Giá Việt Nam")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button("Đặt lại bộ lọc mặc định", systemImage: "arrow.counterclockwise") {
                            resetMarketFiltersToDefault()
                        }
                        Button("Đặt lại toàn bộ tab mặc định", systemImage: "rotate.3d") {
                            resetAllTabsToDefault()
                        }
                    } label: {
                        Label("Mặc định", systemImage: "arrow.counterclockwise")
                            .font(.caption.weight(.semibold))
                    }
                }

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

    private var filterSelectorsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Bộ lọc hiển thị")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer()
                if selectedSource != .all || selectedBank != .all {
                    Button {
                        resetMarketFiltersToDefault()
                    } label: {
                        Label("Mặc định", systemImage: "arrow.counterclockwise")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.teal.opacity(0.12))
                            .foregroundStyle(.teal)
                            .clipShape(Capsule())
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Chọn nguồn dữ liệu")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MarketSourceOption.allCases) { src in
                            Button {
                                selectedSource = src
                            } label: {
                                Text(src.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(selectedSource == src ? Color.teal : Color(.tertiarySystemGroupedBackground))
                                    .foregroundStyle(selectedSource == src ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Chọn ngân hàng")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(VNBankCode.allCases) { bank in
                            Button {
                                selectedBank = bank
                            } label: {
                                Text(bank.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(selectedBank == bank ? Color.blue : Color(.tertiarySystemGroupedBackground))
                                    .foregroundStyle(selectedBank == bank ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var converterTab: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    CurrencyConverterView(rates: filteredExchangeRates.isEmpty ? dashboard.exchangeRates : filteredExchangeRates)
                        .id(converterResetToken)
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Đổi Tiền Hai Chiều")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UserDefaults.standard.set("", forKey: "fx_saved_amount")
                        converterResetToken = UUID()
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    } label: {
                        Label("Xóa trắng", systemImage: "eraser")
                            .font(.caption.weight(.semibold))
                    }
                }
            }
        }
    }

    private var interestTab: some View {
        NavigationStack {
            InterestCalculatorView(items: dashboard.interestRates)
                .id(interestResetToken)
                .navigationTitle("Tính Tiền Lãi")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            UserDefaults.standard.set("", forKey: "int_saved_deposit")
                            UserDefaults.standard.set("0,00", forKey: "int_saved_custom_rate")
                            UserDefaults.standard.set(true, forKey: "int_saved_custom_active")
                            interestResetToken = UUID()
                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        } label: {
                            Label("Xóa trắng", systemImage: "eraser")
                                .font(.caption.weight(.semibold))
                        }
                    }
                }
        }
    }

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
                if let usd = (filteredExchangeRates.first(where: { $0.currencyCode == "USD" }) ?? dashboard.exchangeRates.first(where: { $0.currencyCode == "USD" })) {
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
                        Text("\(gold.category.rawValue) • \(gold.source) • \(gold.updatedAt)")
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
                Text("\(rate.currencyName) • \(rate.bankName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text("Bán ra: \(VNFormat.vnd(rate.sell))")
                    .font(.subheadline.bold())
                Text("Thu vào: \(VNFormat.vnd(rate.buyTransfer))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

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
        let baseKey = rate.currencyCode.lowercased()
        let pts = cache.history(for: "fx_\(baseKey)")
        chartContext = SelectedChartContext(
            title: "\(rate.currencyCode) / VNĐ",
            subtitle: "\(rate.currencyName) • \(rate.bankName) • Giá bán ra",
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
