import Foundation

enum TrendDirection: String, Codable {
    case up
    case down
    case neutral
}

struct PriceHistoryPoint: Identifiable, Codable, Hashable {
    let id: UUID
    let timestamp: Date
    let value: Double

    init(id: UUID = UUID(), timestamp: Date = .now, value: Double) {
        self.id = id
        self.timestamp = timestamp
        self.value = value
    }
}

struct ExchangeRateItem: Identifiable, Codable, Hashable {
    let id: String
    let currencyCode: String
    let currencyName: String
    let buyCash: Double
    let buyTransfer: Double
    let sell: Double
    let previousSell: Double?
    let updatedAt: String

    var delta: Double {
        guard let prev = previousSell else { return 0 }
        return sell - prev
    }

    var trend: TrendDirection {
        if delta > 0.5 { return .up }
        if delta < -0.5 { return .down }
        return .neutral
    }
}

enum GoldCategory: String, Codable {
    case bar = "Vàng miếng"
    case ring = "Vàng nhẫn"
}

struct GoldPriceItem: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let category: GoldCategory
    let source: String
    let unit: String
    let buyPrice: Double
    let sellPrice: Double
    let previousSellPrice: Double?
    let updatedAt: String

    var delta: Double {
        guard let prev = previousSellPrice else { return 0 }
        return sellPrice - prev
    }

    var trend: TrendDirection {
        if delta > 500 { return .up }
        if delta < -500 { return .down }
        return .neutral
    }
}

struct InterestRateItem: Identifiable, Codable, Hashable {
    let id: String
    let bankName: String
    let termMonths: Int
    let termLabel: String
    let ratePercent: Double
    let note: String?
}

struct MarketDashboardData: Codable {
    let exchangeRates: [ExchangeRateItem]
    let goldPrices: [GoldPriceItem]
    let interestRates: [InterestRateItem]
    let fetchedAt: Date
}

enum SampleMarketData {
    static let placeholder = MarketDashboardData(
        exchangeRates: [
            ExchangeRateItem(
                id: "usd",
                currencyCode: "USD",
                currencyName: "Đô la Mỹ",
                buyCash: 25160,
                buyTransfer: 25190,
                sell: 25540,
                previousSell: 25510,
                updatedAt: "Vừa cập nhật"
            ),
            ExchangeRateItem(
                id: "gbp",
                currencyCode: "GBP",
                currencyName: "Bảng Anh",
                buyCash: 31720,
                buyTransfer: 31980,
                sell: 32650,
                previousSell: 32710,
                updatedAt: "Vừa cập nhật"
            ),
            ExchangeRateItem(
                id: "eur",
                currencyCode: "EUR",
                currencyName: "Đồng Euro",
                buyCash: 26820,
                buyTransfer: 27060,
                sell: 27840,
                previousSell: 27840,
                updatedAt: "Vừa cập nhật"
            ),
            ExchangeRateItem(
                id: "jpy",
                currencyCode: "JPY",
                currencyName: "Yên Nhật",
                buyCash: 162,
                buyTransfer: 164,
                sell: 171,
                previousSell: 170,
                updatedAt: "Vừa cập nhật"
            ),
            ExchangeRateItem(
                id: "aud",
                currencyCode: "AUD",
                currencyName: "Đô la Úc",
                buyCash: 16120,
                buyTransfer: 16250,
                sell: 16780,
                previousSell: 16810,
                updatedAt: "Vừa cập nhật"
            ),
            ExchangeRateItem(
                id: "sgd",
                currencyCode: "SGD",
                currencyName: "Đô la Singapore",
                buyCash: 18540,
                buyTransfer: 18690,
                sell: 19240,
                previousSell: 19210,
                updatedAt: "Vừa cập nhật"
            )
        ],
        goldPrices: [
            GoldPriceItem(
                id: "sjc-bar",
                name: "Vàng miếng SJC 1 lượng",
                category: .bar,
                source: "vang.today",
                unit: "VNĐ/lượng",
                buyPrice: 84_200_000,
                sellPrice: 86_700_000,
                previousSellPrice: 86_300_000,
                updatedAt: "Vừa cập nhật"
            ),
            GoldPriceItem(
                id: "nhan-9999",
                name: "Vàng nhẫn tròn trơn 9999",
                category: .ring,
                source: "vang.today",
                unit: "VNĐ/lượng",
                buyPrice: 83_600_000,
                sellPrice: 85_400_000,
                previousSellPrice: 85_550_000,
                updatedAt: "Vừa cập nhật"
            )
        ],
        interestRates: [
            InterestRateItem(id: "vcb-1", bankName: "Vietcombank", termMonths: 1, termLabel: "1 tháng", ratePercent: 1.6, note: "Tại quầy"),
            InterestRateItem(id: "vcb-3", bankName: "Vietcombank", termMonths: 3, termLabel: "3 tháng", ratePercent: 1.9, note: "Tại quầy"),
            InterestRateItem(id: "vcb-6", bankName: "Vietcombank", termMonths: 6, termLabel: "6 tháng", ratePercent: 2.9, note: "Tại quầy"),
            InterestRateItem(id: "vcb-12", bankName: "Vietcombank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.6, note: "Tại quầy"),
            InterestRateItem(id: "bidv-3", bankName: "BIDV", termMonths: 3, termLabel: "3 tháng", ratePercent: 2.0, note: "Tại quầy"),
            InterestRateItem(id: "bidv-6", bankName: "BIDV", termMonths: 6, termLabel: "6 tháng", ratePercent: 3.0, note: "Tại quầy"),
            InterestRateItem(id: "bidv-12", bankName: "BIDV", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.7, note: "Tại quầy"),
            InterestRateItem(id: "tcb-3", bankName: "Techcombank", termMonths: 3, termLabel: "3 tháng", ratePercent: 3.35, note: "Trực tuyến"),
            InterestRateItem(id: "tcb-6", bankName: "Techcombank", termMonths: 6, termLabel: "6 tháng", ratePercent: 4.45, note: "Trực tuyến"),
            InterestRateItem(id: "tcb-12", bankName: "Techcombank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.85, note: "Trực tuyến"),
            InterestRateItem(id: "mb-6", bankName: "MB Bank", termMonths: 6, termLabel: "6 tháng", ratePercent: 4.2, note: "Trực tuyến"),
            InterestRateItem(id: "mb-12", bankName: "MB Bank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.9, note: "Trực tuyến")
        ],
        fetchedAt: .now
    )
}
