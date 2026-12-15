import Foundation

final class CacheManager: @unchecked Sendable {
    static let shared = CacheManager()

    private let dashboardURL: URL
    private let historyURL: URL
    private let ttlSeconds: TimeInterval

    init(ttlSeconds: TimeInterval = 5 * 60) {
        self.ttlSeconds = ttlSeconds
        let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.dashboardURL = docsDir.appendingPathComponent("market_dashboard_cache.json")
        self.historyURL = docsDir.appendingPathComponent("market_price_history.json")
    }

    func loadValidCache() -> MarketDashboardData? {
        guard let data = try? Data(contentsOf: dashboardURL),
              let cached = try? JSONDecoder().decode(MarketDashboardData.self, from: data) else {
            return nil
        }
        if Date().timeIntervalSince(cached.fetchedAt) <= ttlSeconds {
            return cached
        }
        return nil
    }

    func loadAnyCache() -> MarketDashboardData? {
        guard let data = try? Data(contentsOf: dashboardURL) else { return nil }
        return try? JSONDecoder().decode(MarketDashboardData.self, from: data)
    }

    func save(_ dashboard: MarketDashboardData) {
        if let data = try? JSONEncoder().encode(dashboard) {
            try? data.write(to: dashboardURL, options: .atomic)
        }
    }

    func loadAllHistory() -> [String: [PriceHistoryPoint]] {
        guard let data = try? Data(contentsOf: historyURL),
              let dict = try? JSONDecoder().decode([String: [PriceHistoryPoint]].self, from: data) else {
            return [:]
        }
        return dict
    }

    func history(for key: String) -> [PriceHistoryPoint] {
        return loadAllHistory()[key] ?? []
    }

    func recordSnapshot(dashboard: MarketDashboardData) {
        var all = loadAllHistory()
        let now = Date()

        for rate in dashboard.exchangeRates {
            appendPoint(key: "fx_\(rate.id)", value: rate.sell, at: now, into: &all)
        }
        for gold in dashboard.goldPrices {
            appendPoint(key: "gold_\(gold.id)", value: gold.sellPrice, at: now, into: &all)
        }

        if let data = try? JSONEncoder().encode(all) {
            try? data.write(to: historyURL, options: .atomic)
        }
    }

    private func appendPoint(key: String, value: Double, at date: Date, into dict: inout [String: [PriceHistoryPoint]]) {
        guard value > 0 else { return }
        var points = dict[key] ?? []
        if let last = points.last {
            if abs(last.value - value) < 0.01 && date.timeIntervalSince(last.timestamp) < 60 {
                return
            }
        }
        points.append(PriceHistoryPoint(timestamp: date, value: value))
        if points.count > 120 {
            points = Array(points.suffix(120))
        }
        dict[key] = points
    }
}
