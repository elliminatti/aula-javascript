import SwiftUI

/// Cores, rostinhos e rótulos da nota de 0 a 10.
enum MoodPalette {

    static func color(for score: Int) -> Color {
        switch score {
        case ...2: return .red
        case 3...4: return .orange
        case 5...6: return .yellow
        case 7...8: return .mint
        default: return .green
        }
    }

    static func emoji(for score: Int) -> String {
        switch score {
        case ...1: return "😞"
        case 2...3: return "🙁"
        case 4...5: return "😐"
        case 6...7: return "🙂"
        case 8...9: return "😄"
        default: return "🤩"
        }
    }

    static func label(for score: Int) -> String {
        switch score {
        case ...2: return "Dia muito difícil"
        case 3...4: return "Dia difícil"
        case 5...6: return "Dia mediano"
        case 7...8: return "Dia bom"
        default: return "Dia ótimo"
        }
    }

    static func gradient(for score: Int) -> LinearGradient {
        LinearGradient(
            colors: [color(for: score).opacity(0.85), color(for: score).opacity(0.45)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
