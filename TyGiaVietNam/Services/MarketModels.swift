import Foundation

struct ExchangeRateItem: Identifiable, Codable, Hashable {
    let id: String
    let currencyCode: String
    let currencyName: String
    let buyCash: Double?
    let buyTransfer: Double?
    let sell: Double?
    let updatedAt: String
}

struct GoldPriceItem: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let source: String
    let unit: String
    let buyPrice: Double
    let sellPrice: Double
    let updatedAt: String
}

struct InterestRateItem: Identifiable, Codable, Hashable {
    let id: String
    let bankName: String
    let term: String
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
                buyCash: 25150,
                buyTransfer: 25180,
                sell: 25540,
                updatedAt: "Mẫu cục bộ"
            ),
            ExchangeRateItem(
                id: "eur",
                currencyCode: "EUR",
                currencyName: "Euro",
                buyCash: 26800,
                buyTransfer: 27050,
                sell: 27850,
                updatedAt: "Mẫu cục bộ"
            ),
            ExchangeRateItem(
                id: "jpy",
                currencyCode: "JPY",
                currencyName: "Yên Nhật",
                buyCash: 162,
                buyTransfer: 164,
                sell: 171,
                updatedAt: "Mẫu cục bộ"
            )
        ],
        goldPrices: [
            GoldPriceItem(
                id: "sjc",
                name: "Vàng miếng SJC",
                source: "Vang.today / Nguồn mẫu",
                unit: "VNĐ/lượng",
                buyPrice: 84_000_000,
                sellPrice: 86_500_000,
                updatedAt: "Mẫu cục bộ"
            ),
            GoldPriceItem(
                id: "xau",
                name: "Vàng thế giới (XAU/USD)",
                source: "Vang.today / Nguồn mẫu",
                unit: "USD/oz",
                buyPrice: 2720,
                sellPrice: 2722,
                updatedAt: "Mẫu cục bộ"
            )
        ],
        interestRates: [
            InterestRateItem(
                id: "vcb-12m",
                bankName: "Vietcombank",
                term: "12 tháng",
                ratePercent: 4.7,
                note: "Tham khảo"
            ),
            InterestRateItem(
                id: "bidv-12m",
                bankName: "BIDV",
                term: "12 tháng",
                ratePercent: 4.7,
                note: "Tham khảo"
            )
        ],
        fetchedAt: .now
    )
}
