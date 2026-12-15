import SwiftUI
import UIKit

struct CurrencyConverterView: View {
    let rates: [ExchangeRateItem]

    @AppStorage("fx_saved_amount") private var amountText: String = "100"
    @AppStorage("fx_saved_currency") private var selectedCurrencyCode: String = "USD"
    @AppStorage("fx_saved_direction") private var isVndToForeign: Bool = false
    @FocusState private var isInputFocused: Bool

    private func hideKeyboard() {
        isInputFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func clearToBlank() {
        amountText = ""
        hideKeyboard()
    }

    private func resetToDefaults() {
        selectedCurrencyCode = "USD"
        isVndToForeign = false
        amountText = "100"
        hideKeyboard()
    }

    private var supportedRates: [ExchangeRateItem] {
        let preferred = ["USD", "GBP", "EUR", "JPY", "AUD", "SGD"]
        let sorted = rates.sorted { a, b in
            let idxA = preferred.firstIndex(of: a.currencyCode) ?? 99
            let idxB = preferred.firstIndex(of: b.currencyCode) ?? 99
            return idxA < idxB
        }
        return sorted.isEmpty ? SampleMarketData.placeholder.exchangeRates : sorted
    }

    private var selectedRate: ExchangeRateItem {
        supportedRates.first(where: { $0.currencyCode == selectedCurrencyCode }) ?? supportedRates[0]
    }

    private var bankBuyRate: Double {
        selectedRate.buyTransfer > 0 ? selectedRate.buyTransfer : selectedRate.buyCash
    }

    private var bankSellRate: Double {
        selectedRate.sell
    }

    private var numericAmount: Double {
        return VNFormat.parse(amountText)
    }

    private var convertedByBankBuy: Double {
        guard bankBuyRate > 0 else { return 0 }
        if isVndToForeign {
            return numericAmount / bankBuyRate
        } else {
            return numericAmount * bankBuyRate
        }
    }

    private var convertedByBankSell: Double {
        guard bankSellRate > 0 else { return 0 }
        if isVndToForeign {
            return numericAmount / bankSellRate
        } else {
            return numericAmount * bankSellRate
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Đổi tiền hai chiều", systemImage: "arrow.left.arrow.right.circle.fill")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                if isInputFocused {
                    Button {
                        hideKeyboard()
                    } label: {
                        Label("Ẩn bàn phím", systemImage: "keyboard.chevron.compact.down")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.blue)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                } else {
                    Text(isVndToForeign ? "VNĐ → \(selectedRate.currencyCode)" : "\(selectedRate.currencyCode) → VNĐ")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.12))
                        .foregroundStyle(.blue)
                        .clipShape(Capsule())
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
                    Label("Mặc định (100 USD)", systemImage: "arrow.counterclockwise")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.12))
                        .foregroundStyle(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(supportedRates) { item in
                        Button {
                            selectedCurrencyCode = item.currencyCode
                        } label: {
                            HStack(spacing: 6) {
                                Text(flagEmoji(for: item.currencyCode))
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(item.currencyCode)
                                        .font(.subheadline.weight(.bold))
                                    Text(item.currencyName)
                                        .font(.caption2)
                                        .opacity(0.85)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(selectedCurrencyCode == item.currencyCode ? Color.blue : Color(.tertiarySystemGroupedBackground))
                            .foregroundStyle(selectedCurrencyCode == item.currencyCode ? .white : .primary)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(isVndToForeign ? "Số tiền Việt Nam cần đổi (VNĐ)" : "Số tiền \(selectedRate.currencyName) cần đổi sang Tiền Việt")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    TextField("Nhập số tiền", text: $amountText)
                        .keyboardType(isVndToForeign ? .numberPad : .decimalPad)
                        .focused($isInputFocused)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .onChange(of: amountText) { _, newValue in
                            let formatted = isVndToForeign
                                ? VNFormat.formatLiveIntegerInput(newValue)
                                : VNFormat.formatLiveDecimalInput(newValue)
                            if formatted != newValue {
                                amountText = formatted
                            }
                        }

                    if !amountText.isEmpty {
                        Button {
                            amountText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }

                    if isInputFocused {
                        Button("Xong") {
                            hideKeyboard()
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                    }

                    Text(isVndToForeign ? "VNĐ" : selectedRate.currencyCode)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                if isVndToForeign {
                    HStack(spacing: 8) {
                        ForEach([1_000_000, 10_000_000, 50_000_000], id: \.self) { preset in
                            Button {
                                amountText = VNFormat.integer(Double(preset))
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
                } else {
                    HStack(spacing: 8) {
                        ForEach([100, 500, 1_000], id: \.self) { preset in
                            Button {
                                amountText = VNFormat.integer(Double(preset))
                                hideKeyboard()
                            } label: {
                                Text("\(VNFormat.integer(Double(preset))) \(selectedRate.currencyCode)")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.tertiarySystemGroupedBackground))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("NH thu vào: \(VNFormat.vnd(bankBuyRate))")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text("NH bán ra: \(VNFormat.vnd(bankSellRate))")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        isVndToForeign.toggle()
                        amountText = isVndToForeign ? "10.000.000" : "100"
                    }
                } label: {
                    Label("Đảo chiều", systemImage: "arrow.up.arrow.down")
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.orange.opacity(0.15))
                        .foregroundStyle(.orange)
                        .clipShape(Capsule())
                }
            }

            VStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Theo giá ngân hàng thu vào")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                        Spacer()
                        Text("Tỷ giá \(VNFormat.vnd(bankBuyRate))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    HStack(alignment: .firstTextBaseline) {
                        Text(isVndToForeign ? VNFormat.decimal(convertedByBankBuy, fractionDigits: 2) : VNFormat.vnd(convertedByBankBuy))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(.green)
                        if isVndToForeign {
                            Text(selectedRate.currencyCode)
                                .font(.subheadline.bold())
                                .foregroundStyle(.green)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Theo giá ngân hàng bán ra")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.blue)
                        Spacer()
                        Text("Tỷ giá \(VNFormat.vnd(bankSellRate))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    HStack(alignment: .firstTextBaseline) {
                        Text(isVndToForeign ? VNFormat.decimal(convertedByBankSell, fractionDigits: 2) : VNFormat.vnd(convertedByBankSell))
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(.blue)
                        if isVndToForeign {
                            Text(selectedRate.currencyCode)
                                .font(.subheadline.bold())
                                .foregroundStyle(.blue)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.blue.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
        .contentShape(Rectangle())
        .onTapGesture {
            if isInputFocused {
                hideKeyboard()
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Xong") { hideKeyboard() }
            }
        }
    }

    private func flagEmoji(for code: String) -> String {
        switch code {
        case "USD": return "🇺🇸"
        case "GBP": return "🇬🇧"
        case "EUR": return "🇪🇺"
        case "JPY": return "🇯🇵"
        case "AUD": return "🇦🇺"
        case "SGD": return "🇸🇬"
        case "KRW": return "🇰🇷"
        case "CNY": return "🇨🇳"
        default: return "💱"
        }
    }
}
