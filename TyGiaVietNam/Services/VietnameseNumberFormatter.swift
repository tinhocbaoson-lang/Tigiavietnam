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

    /// Hỗ trợ gõ mượt cả dấu phẩy (vi_VN) và dấu chấm (bàn phím số EN/US), giữ nguyên dấu phẩy khi người dùng đang gõ dở phần lẻ
    static func formatLiveDecimalInput(_ raw: String) -> String {
        if raw.isEmpty { return "" }

        // Nếu chuỗi không chứa dấu phẩy nhưng có đúng 1 dấu chấm ở cuối hoặc sau 1-4 chữ số lẻ (người dùng bấm dấu . làm dấu thập phân)
        var working = raw
        if !working.contains(",") && working.contains(".") {
            let dotParts = working.split(separator: ".", omittingEmptySubsequences: false)
            if dotParts.count == 2 {
                let suffix = dotParts[1]
                // Nếu vừa bấm dấu "." ở cuối hoặc gõ 1-2 số thập phân (không phải nhóm 3 số hàng nghìn)
                if suffix.isEmpty || suffix.count != 3 {
                    working = "\(dotParts[0]),\(suffix)"
                }
            }
        }

        let normalized = working.replacingOccurrences(of: ".", with: "")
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
        let trimmed = formatted.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return 0 }

        // Trường hợp có cả dấu chấm và dấu phẩy -> chuẩn VN (chấm phân nghìn, phẩy thập phân)
        if trimmed.contains(",") {
            let cleaned = trimmed
                .replacingOccurrences(of: ".", with: "")
                .replacingOccurrences(of: ",", with: ".")
            return Double(cleaned) ?? 0
        }

        // Trường hợp chỉ có dấu chấm: kiểm tra xem là dấu phân cách hàng nghìn hay dấu thập phân
        let dotParts = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        if dotParts.count == 2, dotParts[1].count != 3 {
            return Double(trimmed) ?? 0
        }

        let cleaned = trimmed.replacingOccurrences(of: ".", with: "")
        return Double(cleaned) ?? 0
    }
}
