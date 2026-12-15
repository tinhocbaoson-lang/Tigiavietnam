import SwiftUI

struct InterestCalculatorView: View {
    let items: [InterestRateItem]

    @State private var depositText: String = "100.000.000"
    @State private var selectedBank: String = "Vietcombank"
    @State private var selectedTermMonths: Int = 12
    @State private var demandDays: Int = 30
    @FocusState private var isFocused: Bool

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

    private var interestEarned: Double {
        if currentRateItem.isDemandDeposit {
            // Lãi không kỳ hạn tính theo số ngày gửi thực tế trên cơ sở 365 ngày/năm
            return principalAmount * (currentRateItem.ratePercent / 100.0) * (Double(demandDays) / 365.0)
        } else {
            // Lãi có kỳ hạn tính theo số tháng gửi: Tiền gửi * Lãi suất(%/năm) * Số tháng / 12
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

                    // Chọn kỳ hạn (Bao gồm Không kỳ hạn và các kỳ hạn có sẵn)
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

                    // Nếu chọn Không kỳ hạn -> cho chọn số ngày gửi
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

                    // Kết quả tiền lãi
                    VStack(spacing: 10) {
                        HStack {
                            Text("Ngân hàng & kỳ hạn")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(currentRateItem.bankName) • \(currentRateItem.termLabel)")
                                .font(.subheadline.bold())
                                .foregroundStyle(.indigo)
                        }
                        HStack {
                            Text("Lãi suất áp dụng")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(VNFormat.percent(currentRateItem.ratePercent))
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
}
