import Foundation

enum VNFormat {
    private static let viLocale = Locale(identifier: "vi_VN")

    /// Định dạng số nguyên kiểu Việt Nam dùng dấu chấm phân cách hàng nghìn (ví dụ: 1.000.000)
    static func integer(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = viLocale
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value.rounded())) ?? "\(Int(value.rounded()))"
    }

    /// Định dạng tiền VNĐ kèm đơn vị đ (ví dụ: 25.540 đ)
    static func vnd(_ value: Double) -> String {
        return "\(integer(value)) đ"
    }

    /// Định dạng số thập phân kiểu Việt Nam (dấu chấm hàng nghìn, dấu phẩy thập phân: 1.234,56)
    static func decimal(_ value: Double, fractionDigits: Int = 2) -> String {
        let formatter = NumberFormatter()
        formatter.locale = viLocale
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","
        formatter.minimumFractionDigits = fractionDigits
        formatter.maximumFractionDigits = fractionDigits
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.\(fractionDigits)f", value)
    }

    /// Định dạng lãi suất kiểu Việt Nam (ví dụ: 4,85%/năm)
    static func percent(_ value: Double) -> String {
        let str = decimal(value, fractionDigits: 2)
        return "\(str)%/năm"
    }

    /// Định dạng chênh lệch tăng/giảm (ví dụ: +30.000 đ hoặc -15.000 đ)
    static func deltaVND(_ delta: Double) -> String {
        if abs(delta) < 1 { return "Không đổi" }
        let sign = delta > 0 ? "+" : "-"
        return "\(sign)\(integer(abs(delta))) đ"
    }

    /// Tự động thêm dấu chấm ngăn cách hàng nghìn khi người dùng đang gõ số nguyên (ví dụ: 1000000 -> 1.000.000)
    static func formatLiveIntegerInput(_ raw: String) -> String {
        let digitsOnly = raw.filter { $0.isNumber }
        guard !digitsOnly.isEmpty else { return "" }
        // Loại bỏ số 0 đứng đầu dư thừa nếu có nhiều chữ số
        let trimmed = digitsOnly.drop(while: { $0 == "0" })
        let cleanDigits = trimmed.isEmpty ? "0" : String(trimmed)
        if let number = Double(cleanDigits) {
            return integer(number)
        }
        return cleanDigits
    }

    /// Tự động thêm dấu chấm hàng nghìn và cho phép dấu phẩy thập phân khi gõ ngoại tệ (ví dụ: 1250,5 -> 1.250,5)
    static func formatLiveDecimalInput(_ raw: String) -> String {
        // Chấp nhận cả dấu phẩy hoặc dấu chấm cuối chuỗi làm dấu thập phân nếu người dùng đang nhập lẻ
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

    /// Chuyển chuỗi đã định dạng dấu chấm hàng nghìn (và dấu phẩy thập phân) thành Double
    static func parse(_ formatted: String) -> Double {
        let cleaned = formatted
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(cleaned) ?? 0
    }
}
