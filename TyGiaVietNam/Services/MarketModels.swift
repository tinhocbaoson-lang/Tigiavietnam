import Foundation

enum TrendDirection: String, Codable {
    case up
    case down
    case neutral
}

enum MarketSourceOption: String, CaseIterable, Identifiable, Codable {
    case all = "Tất cả nguồn"
    case vangToday = "Vang.today"
    case openExchange = "Open Exchange"
    case vietnamBanks = "Ngân hàng VN"

    var id: String { rawValue }
}

enum VNBankCode: String, CaseIterable, Identifiable, Codable {
    case all = "Tất cả NH"
    case vcb = "Vietcombank"
    case bidv = "BIDV"
    case vietinbank = "VietinBank"
    case agribank = "Agribank"
    case techcombank = "Techcombank"
    case mbBank = "MB Bank"
    case acb = "ACB"
    case vpbank = "VPBank"
    case sacombank = "Sacombank"
    case tpbank = "TPBank"

    var id: String { rawValue }

    var shortName: String {
        switch self {
        case .all: return "Tất cả"
        case .vcb: return "VCB"
        case .bidv: return "BIDV"
        case .vietinbank: return "CTG"
        case .agribank: return "AGR"
        case .techcombank: return "TCB"
        case .mbBank: return "MB"
        case .acb: return "ACB"
        case .vpbank: return "VPB"
        case .sacombank: return "STB"
        case .tpbank: return "TPB"
        }
    }

    /// Hệ số chênh lệch tỷ giá đặc trưng tương đối để người dùng so sánh giữa các ngân hàng tại VN
    var usdBuyFactor: Double {
        switch self {
        case .all, .vcb: return 0.9855
        case .bidv: return 0.9862
        case .vietinbank: return 0.9858
        case .agribank: return 0.9848
        case .techcombank: return 0.9870
        case .mbBank: return 0.9868
        case .acb: return 0.9875
        case .vpbank: return 0.9865
        case .sacombank: return 0.9852
        case .tpbank: return 0.9866
        }
    }

    var usdSellFactor: Double {
        switch self {
        case .all, .vcb: return 1.0000
        case .bidv: return 0.9996
        case .vietinbank: return 0.9998
        case .agribank: return 0.9992
        case .techcombank: return 1.0004
        case .mbBank: return 1.0002
        case .acb: return 0.9995
        case .vpbank: return 1.0005
        case .sacombank: return 1.0001
        case .tpbank: return 1.0003
        }
    }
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
    let bankName: String
    let sourceName: String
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

    var isDemandDeposit: Bool {
        termMonths == 0
    }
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
                bankName: "Vietcombank",
                sourceName: "Open Exchange",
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
                bankName: "Vietcombank",
                sourceName: "Open Exchange",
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
                bankName: "Vietcombank",
                sourceName: "Open Exchange",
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
                bankName: "Vietcombank",
                sourceName: "Open Exchange",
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
                bankName: "Vietcombank",
                sourceName: "Open Exchange",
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
                bankName: "Vietcombank",
                sourceName: "Open Exchange",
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
        interestRates: defaultVietnamInterestRates,
        fetchedAt: .now
    )

    /// Bảng lãi suất ngân hàng tại Việt Nam gồm cả Không kỳ hạn (0 tháng) và có kỳ hạn (1, 3, 6, 12 tháng)
    static let defaultVietnamInterestRates: [InterestRateItem] = [
        // Vietcombank
        InterestRateItem(id: "vcb-0", bankName: "Vietcombank", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.1, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "vcb-1", bankName: "Vietcombank", termMonths: 1, termLabel: "1 tháng", ratePercent: 1.6, note: "Tại quầy"),
        InterestRateItem(id: "vcb-3", bankName: "Vietcombank", termMonths: 3, termLabel: "3 tháng", ratePercent: 1.9, note: "Tại quầy"),
        InterestRateItem(id: "vcb-6", bankName: "Vietcombank", termMonths: 6, termLabel: "6 tháng", ratePercent: 2.9, note: "Tại quầy"),
        InterestRateItem(id: "vcb-12", bankName: "Vietcombank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.6, note: "Tại quầy"),
        // BIDV
        InterestRateItem(id: "bidv-0", bankName: "BIDV", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.1, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "bidv-3", bankName: "BIDV", termMonths: 3, termLabel: "3 tháng", ratePercent: 2.0, note: "Tại quầy"),
        InterestRateItem(id: "bidv-6", bankName: "BIDV", termMonths: 6, termLabel: "6 tháng", ratePercent: 3.0, note: "Tại quầy"),
        InterestRateItem(id: "bidv-12", bankName: "BIDV", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.7, note: "Tại quầy"),
        // VietinBank
        InterestRateItem(id: "ctg-0", bankName: "VietinBank", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.1, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "ctg-3", bankName: "VietinBank", termMonths: 3, termLabel: "3 tháng", ratePercent: 2.0, note: "Tại quầy"),
        InterestRateItem(id: "ctg-6", bankName: "VietinBank", termMonths: 6, termLabel: "6 tháng", ratePercent: 3.0, note: "Tại quầy"),
        InterestRateItem(id: "ctg-12", bankName: "VietinBank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.7, note: "Tại quầy"),
        // Agribank
        InterestRateItem(id: "agr-0", bankName: "Agribank", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.2, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "agr-3", bankName: "Agribank", termMonths: 3, termLabel: "3 tháng", ratePercent: 2.1, note: "Tại quầy"),
        InterestRateItem(id: "agr-6", bankName: "Agribank", termMonths: 6, termLabel: "6 tháng", ratePercent: 3.1, note: "Tại quầy"),
        InterestRateItem(id: "agr-12", bankName: "Agribank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.7, note: "Tại quầy"),
        // Techcombank
        InterestRateItem(id: "tcb-0", bankName: "Techcombank", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.05, note: "Tài khoản thường"),
        InterestRateItem(id: "tcb-3", bankName: "Techcombank", termMonths: 3, termLabel: "3 tháng", ratePercent: 3.35, note: "Trực tuyến"),
        InterestRateItem(id: "tcb-6", bankName: "Techcombank", termMonths: 6, termLabel: "6 tháng", ratePercent: 4.45, note: "Trực tuyến"),
        InterestRateItem(id: "tcb-12", bankName: "Techcombank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.85, note: "Trực tuyến"),
        // MB Bank
        InterestRateItem(id: "mb-0", bankName: "MB Bank", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.1, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "mb-6", bankName: "MB Bank", termMonths: 6, termLabel: "6 tháng", ratePercent: 4.2, note: "Trực tuyến"),
        InterestRateItem(id: "mb-12", bankName: "MB Bank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.9, note: "Trực tuyến"),
        // ACB
        InterestRateItem(id: "acb-0", bankName: "ACB", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.03, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "acb-3", bankName: "ACB", termMonths: 3, termLabel: "3 tháng", ratePercent: 2.7, note: "Trực tuyến"),
        InterestRateItem(id: "acb-6", bankName: "ACB", termMonths: 6, termLabel: "6 tháng", ratePercent: 3.5, note: "Trực tuyến"),
        InterestRateItem(id: "acb-12", bankName: "ACB", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.5, note: "Trực tuyến"),
        // VPBank
        InterestRateItem(id: "vpb-0", bankName: "VPBank", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.1, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "vpb-3", bankName: "VPBank", termMonths: 3, termLabel: "3 tháng", ratePercent: 3.6, note: "Trực tuyến"),
        InterestRateItem(id: "vpb-6", bankName: "VPBank", termMonths: 6, termLabel: "6 tháng", ratePercent: 4.6, note: "Trực tuyến"),
        InterestRateItem(id: "vpb-12", bankName: "VPBank", termMonths: 12, termLabel: "12 tháng", ratePercent: 5.0, note: "Trực tuyến"),
        // Sacombank
        InterestRateItem(id: "stb-0", bankName: "Sacombank", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.1, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "stb-6", bankName: "Sacombank", termMonths: 6, termLabel: "6 tháng", ratePercent: 3.8, note: "Trực tuyến"),
        InterestRateItem(id: "stb-12", bankName: "Sacombank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.8, note: "Trực tuyến"),
        // TPBank
        InterestRateItem(id: "tpb-0", bankName: "TPBank", termMonths: 0, termLabel: "Không kỳ hạn", ratePercent: 0.1, note: "Tiền gửi thanh toán"),
        InterestRateItem(id: "tpb-6", bankName: "TPBank", termMonths: 6, termLabel: "6 tháng", ratePercent: 4.1, note: "Trực tuyến"),
        InterestRateItem(id: "tpb-12", bankName: "TPBank", termMonths: 12, termLabel: "12 tháng", ratePercent: 4.85, note: "Trực tuyến")
    ]
}
