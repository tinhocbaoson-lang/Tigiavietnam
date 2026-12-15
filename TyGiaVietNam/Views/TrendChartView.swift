import SwiftUI
import Charts

struct TrendBadgeView: View {
    let trend: TrendDirection
    let deltaText: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
                .font(.caption.bold())
            Text(deltaText)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(badgeColor.opacity(0.14))
        .foregroundStyle(badgeColor)
        .clipShape(Capsule())
    }

    private var iconName: String {
        switch trend {
        case .up: return "arrow.up.right"
        case .down: return "arrow.down.right"
        case .neutral: return "minus"
        }
    }

    private var badgeColor: Color {
        switch trend {
        case .up: return .green
        case .down: return .red
        case .neutral: return .secondary
        }
    }
}

struct PriceHistoryChartSheet: View {
    let title: String
    let subtitle: String
    let unit: String
    let currentPrice: Double
    let trend: TrendDirection
    let points: [PriceHistoryPoint]

    @Environment(\.dismiss) private var dismiss

    private var chartColor: Color {
        switch trend {
        case .up: return .green
        case .down: return .red
        case .neutral: return .orange
        }
    }

    private var yDomain: ClosedRange<Double> {
        let values = points.map(\.value)
        guard let minVal = values.min(), let maxVal = values.max() else {
            return (currentPrice * 0.99)...(currentPrice * 1.01)
        }
        if abs(maxVal - minVal) < 1 {
            let pad = max(currentPrice * 0.002, 10)
            return (minVal - pad)...(maxVal + pad)
        }
        let pad = (maxVal - minVal) * 0.15
        return (minVal - pad)...(maxVal + pad)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(VNFormat.integer(currentPrice))
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                        Text(unit)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Biểu đồ lịch sử ghi nhận")
                            .font(.headline)
                        Spacer()
                        Text("\(points.count) mốc")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if points.count >= 2 {
                        Chart(points) { point in
                            AreaMark(
                                x: .value("Thời gian", point.timestamp),
                                yStart: .value("Thấp nhất", yDomain.lowerBound),
                                yEnd: .value("Giá", point.value)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [chartColor.opacity(0.32), chartColor.opacity(0.02)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Thời gian", point.timestamp),
                                y: .value("Giá", point.value)
                            )
                            .foregroundStyle(chartColor)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                            PointMark(
                                x: .value("Thời gian", point.timestamp),
                                y: .value("Giá", point.value)
                            )
                            .foregroundStyle(chartColor)
                            .symbolSize(30)
                        }
                        .chartYScale(domain: yDomain)
                        .frame(height: 220)
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "chart.xyaxis.line")
                                .font(.system(size: 36))
                                .foregroundStyle(.orange)
                            Text("Đang tích lũy dữ liệu biểu đồ")
                                .font(.headline)
                            Text("Ứng dụng bắt đầu lưu lịch sử giá từ lần mở đầu tiên của bạn. Hãy bấm làm mới ở các lần sau để xem đường biến động chi tiết.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                    }
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Spacer()
            }
            .padding()
            .background(Color(.systemGroupedBackground))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }
}
