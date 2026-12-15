import Foundation

enum VNFormat: Sendable {
    static func integer(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value.rounded())) ?? "\(Int(value.rounded()))"
    }

    static func vnd(_ value: Double) -> String {
        return "\(integer(value)) đ"
    }

    static func decimal(_ value: Double, fractionDigits: Int = 2) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","
        formatter.minimumFractionDigits = fractionDigits
        formatter.maximumFractionDigits = fractionDigits
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.\(fractionDigits)f", value)
    }

    static func percent(_ value: Double) -> String {
        let str = decimal(value, fractionDigits: 2)
        return "\(str)%/năm"
    }

    static func deltaVND(_ delta: Double) -> String {
        if abs(delta) < 1 { return "Không đổi" }
        let sign = delta > 0 ? "+" : "-"
        return "\(sign)\(integer(abs(delta))) đ"
    }

    static func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateFormat = "dd/MM/yyyy"
        return formatter.string(from: date)
    }

    static func formatLiveIntegerInput(_ raw: String) -> String {
        let digitsOnly = raw.filter { $0.isNumber }
        guard !digitsOnly.isEmpty else { return "" }
        let trimmed = digitsOnly.drop(while: { $0 == "0" })
        let cleanDigits = trimmed.isEmpty ? "0" : String(trimmed)
        if let number = Double(cleanDigits) {
            return integer(number)
        }
        return cleanDigits
    }

    static func formatLiveDecimalInput(_ raw: String) -> String {
        let normalized = raw.replacingOccurrences(of: ".", with: "")
        let parts = normalized.split(separator: ",", maxSplits: 1, omittingEmptySubsequences: false)
        let intDigits = String(parts.first ?? "").filter { $0.isNumber }
        let formattedInt: String
        if intDigits.isEmpty {
            formattedInt = parts.count > 1 ? "0" : ""
        } else {
            let trimmed = intDigits.drop(while: { $0 == "0" })
            let cleanInt = trimmed.isEmpty ? "0" : String(trimmed)
            formattedInt = integer(Double(cleanInt) ?? 0)
        }

        if parts.count > 1 {
            let fracDigits = String(parts[1]).filter { $0.isNumber }.prefix(4)
            return "\(formattedInt),\(fracDigits)"
        }
        return formattedInt
    }

    static func parse(_ formatted: String) -> Double {
        let cleaned = formatted
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(cleaned) ?? 0
    }
}
