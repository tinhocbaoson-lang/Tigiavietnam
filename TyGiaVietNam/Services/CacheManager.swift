import Foundation

final class CacheManager {
    static let shared = CacheManager()

    private let fileURL: URL
    private let ttlSeconds: TimeInterval

    init(ttlSeconds: TimeInterval = 15 * 60) {
        self.ttlSeconds = ttlSeconds
        let cachesDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        self.fileURL = cachesDir.appendingPathComponent("market_dashboard_cache.json")
    }

    func loadValidCache() -> MarketDashboardData? {
        guard let data = try? Data(contentsOf: fileURL),
              let cached = try? JSONDecoder().decode(MarketDashboardData.self, from: data) else {
            return nil
        }
        if Date().timeIntervalSince(cached.fetchedAt) <= ttlSeconds {
            return cached
        }
        return nil
    }

    func loadAnyCache() -> MarketDashboardData? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(MarketDashboardData.self, from: data)
    }

    func save(_ dashboard: MarketDashboardData) {
        if let data = try? JSONEncoder().encode(dashboard) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
