import Foundation

enum MarketDataError: Error {
    case invalidResponse
    case decodingFailed
}

final class MarketDataService {
    private let session: URLSession
    private let cache: CacheManager

    /// Thay bằng URL raw JSON lãi suất trên repo GitHub của bạn:
    /// https://raw.githubusercontent.com/<USER>/<REPO>/main/data/interest_rates.json
    var interestRatesURL: URL? = URL(string: "https://raw.githubusercontent.com/tinhocbaoson-lang/Tigiavietnam
/main/data/interest_rates.json")

    /// Nguồn giá vàng miễn phí không cần API key
    private let vangTodayURL = URL(string: "https://www.vang.today/api/prices")!

    /// Nguồn tỷ giá miễn phí không cần API key (mở quốc tế USD -> VND, EUR, JPY...)
    private let openExchangeURL = URL(string: "https://open.er-api.com/v6/latest/USD")!

    init(session: URLSession = .shared, cache: CacheManager = .shared) {
        self.session = session
        self.cache = cache
    }

    func fetchDashboard(forceRefresh: Bool = false) async -> MarketDashboardData {
        if !forceRefresh, let cached = cache.loadValidCache() {
            return cached
        }

        async let ratesTask = fetchExchangeRates()
        async let goldTask = fetchGoldPrices()
        async let interestTask = fetchInterestRates()

        let rates = (try? await ratesTask) ?? cache.loadAnyCache()?.exchangeRates ?? SampleMarketData.placeholder.exchangeRates
        let gold = (try? await goldTask) ?? cache.loadAnyCache()?.goldPrices ?? SampleMarketData.placeholder.goldPrices
        let interest = (try? await interestTask) ?? cache.loadAnyCache()?.interestRates ?? SampleMarketData.placeholder.interestRates

        let result = MarketDashboardData(
            exchangeRates: rates,
            goldPrices: gold,
            interestRates: interest,
            fetchedAt: .now
        )

        cache.save(result)
        return result
    }

    private func fetchExchangeRates() async throws -> [ExchangeRateItem] {
        let (data, response) = try await session.data(from: openExchangeURL)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rates = json["rates"] as? [String: Double],
              let vndPerUsd = rates["VND"], vndPerUsd > 0 else {
            throw MarketDataError.invalidResponse
        }

        let updated = (json["time_last_update_utc"] as? String) ?? "open.er-api.com"
        let targets: [(code: String, name: String)] = [
            ("USD", "Đô la Mỹ"),
            ("EUR", "Euro"),
            ("JPY", "Yên Nhật"),
            ("GBP", "Bảng Anh"),
            ("AUD", "Đô la Úc"),
            ("SGD", "Đô la Singapore"),
            ("KRW", "Won Hàn Quốc"),
            ("CNY", "Nhân dân tệ")
        ]

        return targets.compactMap { target in
            guard let perUsd = rates[target.code], perUsd > 0 else { return nil }
            let midVnd = vndPerUsd / perUsd
            return ExchangeRateItem(
                id: target.code.lowercased(),
                currencyCode: target.code,
                currencyName: target.name,
                buyCash: (midVnd * 0.994).rounded(),
                buyTransfer: (midVnd * 0.996).rounded(),
                sell: (midVnd * 1.004).rounded(),
                updatedAt: updated
            )
        }
    }

    private func fetchGoldPrices() async throws -> [GoldPriceItem] {
        let (data, response) = try await session.data(from: vangTodayURL)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw MarketDataError.invalidResponse
        }

        var items: [GoldPriceItem] = []
        let nowText = ISO8601DateFormatter().string(from: .now)

        if let pricesDict = json["prices"] as? [String: [String: Any]] {
            for (key, info) in pricesDict {
                let buy = (info["buy"] as? Double) ?? Double("\(info["buy"] ?? "")") ?? 0
                let sell = (info["sell"] as? Double) ?? Double("\(info["sell"] ?? "")") ?? 0
                let name = (info["name"] as? String) ?? key.uppercased()
                if buy > 0 || sell > 0 {
                    items.append(
                        GoldPriceItem(
                            id: key,
                            name: name,
                            source: "vang.today",
                            unit: key.lowercased().contains("xau") ? "USD/oz" : "VNĐ/lượng",
                            buyPrice: buy,
                            sellPrice: sell,
                            updatedAt: (info["updated_at"] as? String) ?? nowText
                        )
                    )
                }
            }
        }

        return items.isEmpty ? SampleMarketData.placeholder.goldPrices : items
    }

    private func fetchInterestRates() async throws -> [InterestRateItem] {
        guard let url = interestRatesURL else {
            return SampleMarketData.placeholder.interestRates
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw MarketDataError.invalidResponse
        }
        return try JSONDecoder().decode([InterestRateItem].self, from: data)
    }
}
