import SwiftUI

enum InterestCalculationMode: String, CaseIterable, Identifiable {
    case termPreset = "Theo kỳ hạn"
    case customDates = "Theo ngày / tháng / năm"

    var id: String { rawValue }
}

struct InterestCalculatorView: View {
    let items: [InterestRateItem]

    @State private var depositText: String = "100.000.000"
    @State private var selectedBank: String = "Vietcombank"
    @State private var selectedTermMonths: Int = 12
    @State private var demandDays: Int = 30
    @State private var calcMode: InterestCalculationMode = .customDates
    @State private var startDate: Date = .now
    @State private var endDate: Date = Calendar.current.date(byAdding: .year, value: 1, to: .now) ?? .now
    @FocusState private var isFocused: Bool

    private let calendar = Calendar.current

    private var availableItems: [InterestRateItem] {
        items.isEmpty ? SampleMarketData.defaultVietnamInterestRates : items
    }

    private var banks: [String] {
        var seen = Set<String>()
        return availableItems.compactMap { item in
            if seen.contains(item.bankName) { return nil }
            seen.insert(item.bankName)
            return item.bankName
        }
    }

    private var termsForSelectedBank: [InterestRateItem] {
        let filtered = availableItems.filter { $0.bankName == selectedBank }
        let list = filtered.isEmpty ? availableItems : filtered
        return list.sorted { $0.termMonths < $1.termMonths }
    }

    private var currentRateItem: InterestRateItem {
        termsForSelectedBank.first(where: { $0.termMonths == selectedTermMonths }) ?? termsForSelectedBank[0]
    }

    private var principalAmount: Double {
        return VNFormat.parse(depositText)
    }

    /// Số ngày thực tế giữa Ngày gửi và Ngày tính lãi / đáo hạn
    private var calculatedDaysBetweenDates: Int {
        let s = calendar.startOfDay(for: startDate)
        let e = calendar.startOfDay(for: endDate)
        let diff = calendar.dateComponents([.day], from: s, to: e).day ?? 0
        return max(1, diff)
    }

    /// Lãi suất áp dụng theo khoảng ngày hoặc theo kỳ hạn đã chọn
    private var effectiveAnnualRatePercent: Double {
        if calcMode == .customDates {
            if calculatedDaysBetweenDates < 30 {
                // Dưới 1 tháng áp dụng lãi suất không kỳ hạn của ngân hàng
                return termsForSelectedBank.first(where: { $0.isDemandDeposit })?.ratePercent ?? currentRateItem.ratePercent
            } else if calculatedDaysBetweenDates < 90 {
                return termsForSelectedBank.first(where: { $0.termMonths == 1 })?.ratePercent ?? currentRateItem.ratePercent
            } else if calculatedDaysBetweenDates < 180 {
                return termsForSelectedBank.first(where: { $0.termMonths == 3 })?.ratePercent ?? currentRateItem.ratePercent
            } else if calculatedDaysBetweenDates < 365 {
                return termsForSelectedBank.first(where: { $0.termMonths == 6 })?.ratePercent ?? currentRateItem.ratePercent
            } else {
                return termsForSelectedBank.first(where: { $0.termMonths == 12 })?.ratePercent ?? currentRateItem.ratePercent
            }
        }
        return currentRateItem.ratePercent
    }

    private var activePeriodDescription: String {
        if calcMode == .customDates {
            return "\(calculatedDaysBetweenDates) ngày (\(VNFormat.shortDate(startDate)) → \(VNFormat.shortDate(endDate)))"
        } else if currentRateItem.isDemandDeposit {
            return "Không kỳ hạn • \(demandDays) ngày"
        } else {
            return currentRateItem.termLabel
        }
    }

    private var interestEarned: Double {
        if calcMode == .customDates {
            return principalAmount * (effectiveAnnualRatePercent / 100.0) * (Double(calculatedDaysBetweenDates) / 365.0)
        } else if currentRateItem.isDemandDeposit {
            return principalAmount * (currentRateItem.ratePercent / 100.0) * (Double(demandDays) / 365.0)
        } else {
            return principalAmount * (currentRateItem.ratePercent / 100.0) * (Double(currentRateItem.termMonths) / 12.0)
        }
    }

    private var totalMaturity: Double {
        principalAmount + interestEarned
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 16) {
                    Label("Tính tiền lãi ngân hàng Việt Nam", systemImage: "percent.ar")
                        .font(.headline)

                    // Nhập số tiền gửi (tự động chèn dấu chấm phân cách hàng nghìn)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Số tiền gửi (VNĐ)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack {
                            TextField("Ví dụ: 100.000.000", text: $depositText)
                                .keyboardType(.numberPad)
                                .focused($isFocused)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .onChange(of: depositText) { _, newValue in
                                    let formatted = VNFormat.formatLiveIntegerInput(newValue)
                                    if formatted != newValue {
                                        depositText = formatted
                                    }
                                }

                            if !depositText.isEmpty {
                                Button {
                                    depositText = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Text("VNĐ")
                                .font(.subheadline.bold())
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        HStack(spacing: 8) {
                            ForEach([50_000_000, 100_000_000, 500_000_000], id: \.self) { preset in
                                Button {
                                    depositText = VNFormat.integer(Double(preset))
                                } label: {
                                    Text("\(VNFormat.integer(Double(preset))) đ")
                                        .font(.caption.weight(.medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color(.tertiarySystemGroupedBackground))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    // Chọn ngân hàng Việt Nam
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Chọn ngân hàng tại Việt Nam (\(banks.count) ngân hàng)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(banks, id: \.self) { bank in
                                    Button {
                                        selectedBank = bank
                                        if !termsForSelectedBank.contains(where: { $0.termMonths == selectedTermMonths }),
                                           let firstTerm = termsForSelectedBank.first?.termMonths {
                                            selectedTermMonths = firstTerm
                                        }
                                    } label: {
                                        Text(bank)
                                            .font(.subheadline.weight(.semibold))
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(selectedBank == bank ? Color.indigo : Color(.tertiarySystemGroupedBackground))
                                            .foregroundStyle(selectedBank == bank ? .white : .primary)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }

                    // Chế độ tính lãi: Theo ngày/tháng/năm hoặc Theo kỳ hạn
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Cách tính thời gian gửi")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Picker("Cách tính thời gian gửi", selection: $calcMode) {
                            ForEach(InterestCalculationMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    if calcMode == .customDates {
                        // Chọn Ngày / Tháng / Năm gửi và Ngày / Tháng / Năm tính lãi
                        VStack(spacing: 12) {
                            DatePicker(
                                "Ngày gửi (Ngày/Tháng/Năm)",
                                selection: $startDate,
                                displayedComponents: .date
                            )
                            .environment(\.locale, Locale(identifier: "vi_VN"))
                            .font(.subheadline.weight(.medium))
                            .onChange(of: startDate) { _, newStart in
                                if endDate <= newStart {
                                    endDate = calendar.date(byAdding: .day, value: 30, to: newStart) ?? newStart
                                }
                            }

                            Divider()

                            DatePicker(
                                "Ngày đáo hạn / tính lãi",
                                selection: $endDate,
                                in: calendar.date(byAdding: .day, value: 1, to: startDate)...Date.distantFuture,
                                displayedComponents: .date
                            )
                            .environment(\.locale, Locale(identifier: "vi_VN"))
                            .font(.subheadline.weight(.medium))

                            // Phím chọn nhanh mốc thời gian tính từ Ngày gửi
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    quickDateButton(title: "+30 ngày", days: 30)
                                    quickDateButton(title: "+3 tháng", months: 3)
                                    quickDateButton(title: "+6 tháng", months: 6)
                                    quickDateButton(title: "+1 năm", years: 1)
                                    quickDateButton(title: "+2 năm", years: 2)
                                }
                            }
                        }
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground).opacity(0.65))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        // Chọn kỳ hạn có sẵn hoặc Không kỳ hạn
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Chọn kỳ hạn gửi (bao gồm Không kỳ hạn)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(termsForSelectedBank) { termItem in
                                        Button {
                                            selectedTermMonths = termItem.termMonths
                                        } label: {
                                            VStack(spacing: 2) {
                                                Text(termItem.termLabel)
                                                    .font(.caption.bold())
                                                Text(VNFormat.decimal(termItem.ratePercent, fractionDigits: 2) + "%")
                                                    .font(.caption2)
                                            }
                                            .frame(minWidth: 84)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 8)
                                            .background(selectedTermMonths == termItem.termMonths ? Color.indigo : Color(.tertiarySystemGroupedBackground))
                                            .foregroundStyle(selectedTermMonths == termItem.termMonths ? .white : .primary)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                    }
                                }
                            }
                        }

                        if currentRateItem.isDemandDeposit {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Số ngày gửi không kỳ hạn")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("\(demandDays) ngày")
                                        .font(.caption.bold())
                                        .foregroundStyle(.indigo)
                                }

                                HStack(spacing: 8) {
                                    ForEach([7, 15, 30, 90, 180], id: \.self) { days in
                                        Button {
                                            demandDays = days
                                        } label: {
                                            Text("\(days) ngày")
                                                .font(.caption.weight(.medium))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(demandDays == days ? Color.indigo.opacity(0.18) : Color(.tertiarySystemGroupedBackground))
                                                .foregroundStyle(demandDays == days ? .indigo : .primary)
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                            }
                            .padding(12)
                            .background(Color(.tertiarySystemGroupedBackground).opacity(0.6))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // Kết quả tiền lãi
                    VStack(spacing: 10) {
                        HStack {
                            Text("Thời gian tính lãi")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(activePeriodDescription)
                                .font(.caption.bold())
                                .foregroundStyle(.indigo)
                                .multilineTextAlignment(.trailing)
                        }
                        HStack {
                            Text("Lãi suất áp dụng")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(VNFormat.percent(effectiveAnnualRatePercent))
                                .font(.subheadline.bold())
                                .foregroundStyle(.indigo)
                        }
                        Divider()
                        HStack {
                            Text("Tiền lãi nhận được")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("+\(VNFormat.vnd(interestEarned))")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundStyle(.green)
                        }
                        HStack {
                            Text("Tổng gốc và lãi ước tính")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(VNFormat.vnd(totalMaturity))
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    .padding(14)
                    .background(Color.indigo.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))

                // Bảng lãi suất của ngân hàng đang chọn
                VStack(alignment: .leading, spacing: 12) {
                    Text("Bảng lãi suất \(selectedBank)")
                        .font(.headline)

                    ForEach(termsForSelectedBank) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.termLabel)
                                    .font(.subheadline.bold())
                                Text(item.note ?? "Tham khảo")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(VNFormat.percent(item.ratePercent))
                                .font(.subheadline.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.indigo.opacity(0.12))
                                .foregroundStyle(.indigo)
                                .clipShape(Capsule())
                        }
                        if item.id != termsForSelectedBank.last?.id {
                            Divider()
                        }
                    }
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Xong") { isFocused = false }
            }
        }
        .onAppear {
            if let firstBank = banks.first, !banks.contains(selectedBank) {
                selectedBank = firstBank
            }
        }
    }

    private func quickDateButton(title: String, days: Int = 0, months: Int = 0, years: Int = 0) -> some View {
        Button {
            var comps = DateComponents()
            if days != 0 { comps.day = days }
            if months != 0 { comps.month = months }
            if years != 0 { comps.year = years }
            if let next = calendar.date(byAdding: comps, to: startDate) {
                endDate = next
            }
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.indigo.opacity(0.12))
                .foregroundStyle(.indigo)
                .clipShape(Capsule())
        }
    }
}
