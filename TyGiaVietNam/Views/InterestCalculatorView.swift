import SwiftUI
import UIKit

enum InterestCalculationMode: String, CaseIterable, Identifiable {
    case termPreset = "Theo kỳ hạn"
    case customDates = "Theo ngày / tháng / năm"

    var id: String { rawValue }
}

enum InterestPayoutType: String, CaseIterable, Identifiable {
    case endOfTerm = "Lãi cuối kỳ"
    case monthly = "Lãi hàng tháng"
    case compound = "Lãi kép nhập gốc"

    var id: String { rawValue }
}

struct InterestCalculatorView: View {
    let items: [InterestRateItem]

    @AppStorage("int_saved_deposit") private var depositText: String = "100.000.000"
    @AppStorage("int_saved_bank") private var selectedBank: String = "Vietcombank"
    @AppStorage("int_saved_term") private var selectedTermMonths: Int = 12
    @AppStorage("int_saved_demand_days") private var demandDays: Int = 30
    @AppStorage("int_saved_mode") private var savedModeRaw: String = InterestCalculationMode.customDates.rawValue
    @AppStorage("int_saved_payout") private var savedPayoutRaw: String = InterestPayoutType.endOfTerm.rawValue
    @AppStorage("int_saved_custom_rate") private var customRateText: String = "4,60"
    @AppStorage("int_saved_custom_active") private var isCustomRateActive: Bool = false

    @State private var startDate: Date = .now
    @State private var endDate: Date = Calendar.current.date(byAdding: .year, value: 1, to: .now) ?? .now
    @State private var rateSliderValue: Double = 4.6

    @FocusState private var isDepositFocused: Bool
    @FocusState private var isRateFocused: Bool

    private let calendar = Calendar.current

    private var calcMode: InterestCalculationMode {
        get { InterestCalculationMode(rawValue: savedModeRaw) ?? .customDates }
        nonmutating set { savedModeRaw = newValue.rawValue }
    }

    private var payoutType: InterestPayoutType {
        get { InterestPayoutType(rawValue: savedPayoutRaw) ?? .endOfTerm }
        nonmutating set { savedPayoutRaw = newValue.rawValue }
    }

    private var isAnyFieldFocused: Bool {
        isDepositFocused || isRateFocused
    }

    private func hideKeyboard() {
        isDepositFocused = false
        isRateFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func clearToBlank() {
        depositText = ""
        isCustomRateActive = true
        customRateText = "0,00"
        rateSliderValue = 0.0
        hideKeyboard()
    }

    private func resetToDefaults() {
        depositText = "100.000.000"
        selectedBank = banks.first(where: { $0 == "Vietcombank" }) ?? (banks.first ?? "Vietcombank")
        selectedTermMonths = 12
        demandDays = 30
        calcMode = .customDates
        payoutType = .endOfTerm
        startDate = .now
        endDate = calendar.date(byAdding: .year, value: 1, to: .now) ?? .now
        isCustomRateActive = false
        let def = defaultAnnualRatePercent
        customRateText = VNFormat.decimal(def, fractionDigits: 2)
        rateSliderValue = min(15.0, max(0.0, def))
        hideKeyboard()
    }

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

    private var minEndDate: Date {
        calendar.date(byAdding: .day, value: 1, to: startDate) ?? startDate
    }

    private var calculatedDaysBetweenDates: Int {
        let s = calendar.startOfDay(for: startDate)
        let e = calendar.startOfDay(for: endDate)
        let diff = calendar.dateComponents([.day], from: s, to: e).day ?? 0
        return max(1, diff)
    }

    private var defaultAnnualRatePercent: Double {
        if calcMode == .customDates {
            if calculatedDaysBetweenDates < 30 {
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

    private var effectiveAnnualRatePercent: Double {
        if isCustomRateActive {
            let parsed = VNFormat.parse(customRateText)
            return max(0, min(50, parsed))
        }
        return defaultAnnualRatePercent
    }

    private var effectiveDurationYears: Double {
        if calcMode == .customDates {
            return Double(calculatedDaysBetweenDates) / 365.0
        } else if currentRateItem.isDemandDeposit {
            return Double(demandDays) / 365.0
        } else {
            return Double(currentRateItem.termMonths) / 12.0
        }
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
        let rateDecimal = effectiveAnnualRatePercent / 100.0
        let years = effectiveDurationYears
        guard principalAmount > 0, rateDecimal > 0, years > 0 else { return 0 }

        switch payoutType {
        case .endOfTerm:
            return principalAmount * rateDecimal * years
        case .monthly:
            let adjustedRate = max(0, rateDecimal - 0.0015)
            return principalAmount * adjustedRate * years
        case .compound:
            let months = years * 12.0
            let total = principalAmount * pow(1.0 + (rateDecimal / 12.0), months)
            return max(0, total - principalAmount)
        }
    }

    private var monthlyAverageInterest: Double {
        let totalMonths = max(1.0, effectiveDurationYears * 12.0)
        return interestEarned / totalMonths
    }

    private var totalMaturity: Double {
        principalAmount + interestEarned
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Label("Tính tiền lãi ngân hàng Việt Nam", systemImage: "percent.ar")
                            .font(.headline)
                        Spacer()
                        if isAnyFieldFocused {
                            Button {
                                hideKeyboard()
                            } label: {
                                Label("Ẩn bàn phím", systemImage: "keyboard.chevron.compact.down")
                                    .font(.caption.weight(.bold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.indigo)
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Button {
                            clearToBlank()
                        } label: {
                            Label("Xóa trắng", systemImage: "eraser")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(Color.red.opacity(0.12))
                                .foregroundStyle(.red)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }

                        Button {
                            resetToDefaults()
                        } label: {
                            Label("Mặc định", systemImage: "arrow.counterclockwise")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(Color.indigo.opacity(0.12))
                                .foregroundStyle(.indigo)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Số tiền gửi (VNĐ)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack(spacing: 8) {
                            TextField("Ví dụ: 100.000.000", text: $depositText)
                                .keyboardType(.numberPad)
                                .focused($isDepositFocused)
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

                            if isDepositFocused {
                                Button("Xong") {
                                    hideKeyboard()
                                }
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.indigo)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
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
                                    hideKeyboard()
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
                                        syncRateWithDefaultIfNeeded()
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

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Hình thức tính & nhận lãi")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Picker("Hình thức nhận lãi", selection: Binding(
                            get: { payoutType },
                            set: { payoutType = $0 }
                        )) {
                            ForEach(InterestPayoutType.allCases) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Cách tính thời gian gửi")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Picker("Cách tính thời gian gửi", selection: Binding(
                            get: { calcMode },
                            set: { newVal in
                                calcMode = newVal
                                syncRateWithDefaultIfNeeded()
                            }
                        )) {
                            ForEach(InterestCalculationMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    if calcMode == .customDates {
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
                                syncRateWithDefaultIfNeeded()
                            }

                            Divider()

                            DatePicker(
                                "Ngày đáo hạn / tính lãi",
                                selection: $endDate,
                                in: minEndDate...Date.distantFuture,
                                displayedComponents: .date
                            )
                            .environment(\.locale, Locale(identifier: "vi_VN"))
                            .font(.subheadline.weight(.medium))
                            .onChange(of: endDate) { _, _ in
                                syncRateWithDefaultIfNeeded()
                            }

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
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Chọn kỳ hạn gửi (bao gồm Không kỳ hạn)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(termsForSelectedBank) { termItem in
                                        Button {
                                            selectedTermMonths = termItem.termMonths
                                            syncRateWithDefaultIfNeeded()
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

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Lãi suất áp dụng (%/năm)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text(isCustomRateActive ? "Đang dùng lãi suất tự chỉnh" : "Mặc định theo ngân hàng/kỳ hạn: \(VNFormat.decimal(defaultAnnualRatePercent, fractionDigits: 2))%")
                                    .font(.caption2)
                                    .foregroundStyle(isCustomRateActive ? .orange : .secondary)
                            }
                            Spacer()
                            if isCustomRateActive {
                                Button {
                                    resetToDefaultRate()
                                    hideKeyboard()
                                } label: {
                                    Label("Mặc định", systemImage: "arrow.counterclockwise")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.orange.opacity(0.16))
                                        .foregroundStyle(.orange)
                                        .clipShape(Capsule())
                                }
                            }
                        }

                        HStack(spacing: 8) {
                            TextField("Ví dụ: 5,50", text: $customRateText)
                                .keyboardType(.decimalPad)
                                .focused($isRateFocused)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .onChange(of: customRateText) { _, newValue in
                                    let formatted = VNFormat.formatLiveDecimalInput(newValue)
                                    if formatted != newValue {
                                        customRateText = formatted
                                    }
                                    isCustomRateActive = true
                                    let parsed = max(0, min(20, VNFormat.parse(formatted)))
                                    rateSliderValue = parsed
                                }

                            if isRateFocused {
                                Button("Xong") {
                                    hideKeyboard()
                                }
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.indigo)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                            }

                            Text("% / năm")
                                .font(.subheadline.bold())
                                .foregroundStyle(.indigo)
                        }
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(spacing: 4) {
                            Slider(value: $rateSliderValue, in: 0.0...15.0, step: 0.05) { editing in
                                if editing {
                                    isCustomRateActive = true
                                    hideKeyboard()
                                }
                            }
                            .tint(.indigo)
                            .onChange(of: rateSliderValue) { _, newVal in
                                if isCustomRateActive {
                                    customRateText = VNFormat.decimal(newVal, fractionDigits: 2)
                                }
                            }

                            HStack {
                                Text("0,00%")
                                Spacer()
                                Text("Kéo thanh trượt để chỉnh nhanh")
                                Spacer()
                                Text("15,00%")
                            }
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach([0.5, 3.0, 4.5, 5.0, 5.5, 6.0, 7.0], id: \.self) { presetRate in
                                    Button {
                                        setCustomRate(presetRate)
                                        hideKeyboard()
                                    } label: {
                                        Text("\(VNFormat.decimal(presetRate, fractionDigits: 1))%")
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(abs(effectiveAnnualRatePercent - presetRate) < 0.01 ? Color.indigo : Color(.tertiarySystemGroupedBackground))
                                            .foregroundStyle(abs(effectiveAnnualRatePercent - presetRate) < 0.01 ? .white : .primary)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(Color(.tertiarySystemGroupedBackground).opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 14))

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
                            Text("Phương thức & Lãi suất")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(payoutType.rawValue) • \(VNFormat.percent(effectiveAnnualRatePercent))")
                                .font(.caption.bold())
                                .foregroundStyle(isCustomRateActive ? .orange : .indigo)
                        }
                        if payoutType == .monthly {
                            HStack {
                                Text("Lãi nhận mỗi tháng (ước tính)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("+\(VNFormat.vnd(monthlyAverageInterest))/tháng")
                                    .font(.caption.bold())
                                    .foregroundStyle(.teal)
                            }
                        }
                        Divider()
                        HStack {
                            Text("Tổng tiền lãi nhận được")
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

                VStack(alignment: .leading, spacing: 12) {
                    Text("Bảng lãi suất tham khảo \(selectedBank)")
                        .font(.headline)

                    ForEach(termsForSelectedBank) { item in
                        Button {
                            setCustomRate(item.ratePercent)
                            hideKeyboard()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.termLabel)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)
                                    Text("\(item.note ?? "Tham khảo") • Chạm để áp dụng lãi này")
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
                        }
                        .buttonStyle(.plain)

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
        .scrollDismissesKeyboard(.interactively)
        .contentShape(Rectangle())
        .onTapGesture {
            if isAnyFieldFocused {
                hideKeyboard()
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Xong") { hideKeyboard() }
            }
        }
        .onAppear {
            if let firstBank = banks.first, !banks.contains(selectedBank) {
                selectedBank = firstBank
            }
            if !isCustomRateActive {
                let def = defaultAnnualRatePercent
                customRateText = VNFormat.decimal(def, fractionDigits: 2)
                rateSliderValue = min(15.0, max(0.0, def))
            } else {
                let parsed = max(0, min(15.0, VNFormat.parse(customRateText)))
                rateSliderValue = parsed
            }
        }
    }

    private func setCustomRate(_ rate: Double) {
        let clamped = max(0, min(50, rate))
        isCustomRateActive = true
        customRateText = VNFormat.decimal(clamped, fractionDigits: 2)
        rateSliderValue = min(15.0, max(0.0, clamped))
    }

    private func resetToDefaultRate() {
        isCustomRateActive = false
        let def = defaultAnnualRatePercent
        customRateText = VNFormat.decimal(def, fractionDigits: 2)
        rateSliderValue = min(15.0, max(0.0, def))
    }

    private func syncRateWithDefaultIfNeeded() {
        if !isCustomRateActive {
            let def = defaultAnnualRatePercent
            customRateText = VNFormat.decimal(def, fractionDigits: 2)
            rateSliderValue = min(15.0, max(0.0, def))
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
