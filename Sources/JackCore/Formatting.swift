import Foundation

public enum Formatting {
    /// "5:09" or "1:05:09".
    public static func countdown(seconds: Int) -> String {
        let s = max(0, seconds)
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        let two: (Int) -> String = { $0 < 10 ? "0\($0)" : "\($0)" }
        return h > 0 ? "\(h):\(two(m)):\(two(sec))" : "\(m):\(two(sec))"
    }

    /// "#RRGGBB" from components between 0 and 1.
    public static func hex(red: Double, green: Double, blue: Double) -> String {
        let byte: (Double) -> String = { value in
            let n = Int((min(1, max(0, value)) * 255).rounded())
            let digits = String(n, radix: 16, uppercase: true)
            return n < 16 ? "0" + digits : digits
        }
        return "#" + byte(red) + byte(green) + byte(blue)
    }
}
