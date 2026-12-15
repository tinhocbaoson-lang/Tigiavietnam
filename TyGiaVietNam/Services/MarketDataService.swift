import Foundation

enum MarketDataError: Error, Sendable {
    case invalidResponse
    case decodingFailed
}

final class MarketDataService: @unchecked Sendable {
    private let session: URLSession
    private let cache: CacheManager

    var interestRatesURL: URL? = URL(string: "https://raw.githubusercontent.com/tinhocbaoson-lang/Tigiavietnam/main/data/interest_rates.json")
    private let vangTodayURL = URL(string: "https://www.vang.today/api/prices")!
    private let openExchangeURL = URL(string: "https://open.er-api.com/v6/latest/USD")!

    init(session: URLSession = .shared, cache: CacheManager = .shared) {
        self.session = session
        self.cache = cache
    }

    func fetchDashboard(forceRefresh: Bool = false) async -> MarketDashboardData {
        if !forceRefresh, let cached = cache.loadValidCache() {
            if cache.loadAllHistory().isEmpty {
                cache.recordSnapshot(dashboard: cached)
            }
            return cached
        }

        let previousCache = cache.loadAnyCache() ?? SampleMarketData.placeholder

        async let ratesTask = fetchExchangeRates(previous: previousCache.exchangeRates)
        async let goldTask = fetchGoldPrices(previous: previousCache.goldPrices)
        async let interestTask = fetchInterestRates()

        let rates = (try? await ratesTask) ?? previousCache.exchangeRates
        let gold = (try? await goldTask) ?? previousCache.goldPrices
        let interest = (try? await interestTask) ?? previousCache.interestRates

        let result = MarketDashboardData(
            exchangeRates: rates,
            goldPrices: gold,
            interestRates: interest,
            fetchedAt: .now
        )

        cache.save(result)
        cache.recordSnapshot(dashboard: result)
        return result
    }

    private func fetchExchangeRates(previous: [ExchangeRateItem]) async throws -> [ExchangeRateItem] {
        let (data, response) = try await session.data(from: openExchangeURL)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rates = json["rates"] as? [String: Double],
              let vndPerUsd = rates["VND"], vndPerUsd > 0 else {
            throw MarketDataError.invalidResponse
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "HH:mm 'ngày' dd/MM"
        let updated = formatter.string(from: .now)

        let targets: [(code: String, name: String)] = [
            ("USD", "Đô la Mỹ"),
            ("GBP", "Bảng Anh"),
            ("EUR", "Đồng Euro"),
            ("JPY", "Yên Nhật"),
            ("AUD", "Đô la Úc"),
            ("SGD", "Đô la Singapore"),
            ("KRW", "Won Hàn Quốc"),
            ("CNY", "Nhân dân tệ")
        ]

        let prevMap = Dictionary(uniqueKeysWithValues: previous.map { ($0.currencyCode, $0.sell) })

        return targets.compactMap { target in
            guard let perUsd = rates[target.code], perUsd > 0 else { return nil }
            let midVnd = vndPerUsd / perUsd
            let sellPrice = (midVnd * 1.004).rounded()
            let prevSell = prevMap[target.code] ?? sellPrice
            return ExchangeRateItem(
                id: target.code.lowercased(),
                currencyCode: target.code,
                currencyName: target.name,
                bankName: "Vietcombank",
                sourceName: "Open Exchange",
                buyCash: (midVnd * 0.994).rounded(),
                buyTransfer: (midVnd * 0.996).rounded(),
                sell: sellPrice,
                previousSell: prevSell,
                updatedAt: updated
            )
        }
    }

    private func fetchGoldPrices(previous: [GoldPriceItem]) async throws -> [GoldPriceItem] {
        let (data, response) = try await session.data(from: vangTodayURL)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw MarketDataError.invalidResponse
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "HH:mm 'ngày' dd/MM"
        let nowText = formatter.string(from: .now)

        let prevMap = Dictionary(uniqueKeysWithValues: previous.map { ($0.id, $0.sellPrice) })
        var barItem: GoldPriceItem?
        var ringItem: GoldPriceItem?

        if let pricesDict = json["prices"] as? [String: [String: Any]] {
            for (key, info) in pricesDict {
                let lowerKey = key.lowercased()
                let rawName = (info["name"] as? String) ?? key.uppercased()
                let lowerName = rawName.lowercased()

                let isRing = lowerKey.contains("nhan") || lowerName.contains("nhẫn")
                let isBar = lowerKey.contains("sjc") || lowerKey.contains("mieng") || lowerName.contains("miếng") || lowerName.contains("sjc")

                guard isRing || isBar else { continue }

                var buy = (info["buy"] as? Double) ?? Double("\(info["buy"] ?? "")") ?? 0
                var sell = (info["sell"] as? Double) ?? Double("\(info["sell"] ?? "")") ?? 0

                if sell > 0 && sell < 1_000 {
                    buy *= 1_000_000
                    sell *= 1_000_000
                } else if sell >= 1_000 && sell < 1_000_000 {
                    buy *= 1_000
                    sell *= 1_000
                }

                guard buy > 0 || sell > 0 else { continue }

                if isRing && ringItem == nil {
                    let prevSell = prevMap["nhan-9999"] ?? sell
                    ringItem = GoldPriceItem(
                        id: "nhan-9999",
                        name: rawName.isEmpty ? "Vàng nhẫn 9999" : rawName,
                        category: .ring,
                        source: "Vang.today",
                        unit: "VNĐ/lượng",
                        buyPrice: buy,
                        sellPrice: sell,
                        previousSellPrice: prevSell,
                        updatedAt: nowText
                    )
                } else if isBar && barItem == nil {
                    let prevSell = prevMap["sjc-bar"] ?? sell
                    barItem = GoldPriceItem(
                        id: "sjc-bar",
                        name: rawName.isEmpty ? "Vàng miếng SJC" : rawName,
                        category: .bar,
                        source: "Vang.today",
                        unit: "VNĐ/lượng",
                        buyPrice: buy,
                        sellPrice: sell,
                        previousSellPrice: prevSell,
                        updatedAt: nowText
                    )
                }
            }
        }

        let fallbackBar = previous.first(where: { $0.category == .bar }) ?? SampleMarketData.placeholder.goldPrices[0]
        let fallbackRing = previous.first(where: { $0.category == .ring }) ?? SampleMarketData.placeholder.goldPrices[1]

        return [barItem ?? fallbackBar, ringItem ?? fallbackRing]
    }

    private func fetchInterestRates() async throws -> [InterestRateItem] {
        guard let url = interestRatesURL else {
            return SampleMarketData.defaultVietnamInterestRates
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw MarketDataError.invalidResponse
        }
        let decoded = try JSONDecoder().decode([InterestRateItem].self, from: data)
        return decoded.isEmpty ? SampleMarketData.defaultVietnamInterestRates : decoded
    }
}
