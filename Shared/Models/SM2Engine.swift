import Foundation

enum ReviewRating: Int, CaseIterable, Identifiable, Sendable {
    case again = 1
    case hard = 3
    case good = 4
    case easy = 5

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .again: return "忘記"
        case .hard: return "有點難"
        case .good: return "記得"
        case .easy: return "超熟"
        }
    }

    var subtitle: String {
        switch self {
        case .again: return "今天重背"
        case .hard: return "1–2 天後"
        case .good: return "標準間隔"
        case .easy: return "拉長間隔"
        }
    }
}

/// Classic SM-2 spaced repetition scheduler tuned for daily mobile vocabulary review.
enum SM2Engine {
    static func apply(
        rating: ReviewRating,
        to current: WordProgress?,
        wordId: Int,
        now: Date = Date()
    ) -> WordProgress {
        var progress = current ?? WordProgress(wordId: wordId)
        let quality = Double(rating.rawValue)

        if rating == .again {
            progress.repetitions = 0
            progress.intervalDays = 0
            progress.lapseCount += 1
            progress.isMastered = false
            // Review again in 10 minutes
            progress.dueAt = now.addingTimeInterval(10 * 60)
        } else {
            progress.repetitions += 1
            let nextInterval: Int
            switch progress.repetitions {
            case 1:
                nextInterval = (rating == .easy) ? 3 : 1
            case 2:
                nextInterval = (rating == .hard) ? 3 : (rating == .easy ? 7 : 5)
            default:
                let multiplier = (rating == .hard) ? 1.2 : (rating == .easy ? progress.easeFactor * 1.3 : progress.easeFactor)
                nextInterval = max(1, Int(round(Double(max(1, progress.intervalDays)) * multiplier)))
            }
            progress.intervalDays = min(nextInterval, 180)
            progress.dueAt = Calendar.current.date(byAdding: .day, value: progress.intervalDays, to: now) ?? now.addingTimeInterval(86400)
            if progress.repetitions >= 3 && progress.intervalDays >= 14 {
                progress.isMastered = true
            }
        }

        // Update ease factor (minimum 1.3)
        let delta = 0.1 - (5.0 - quality) * (0.08 + (5.0 - quality) * 0.02)
        progress.easeFactor = max(1.3, progress.easeFactor + delta)
        progress.lastReviewedAt = now
        return progress
    }

    static func intervalPreviewText(for rating: ReviewRating, current: WordProgress?) -> String {
        let next = apply(rating: rating, to: current, wordId: current?.wordId ?? 0)
        if next.intervalDays == 0 {
            return "10 分鐘"
        } else if next.intervalDays == 1 {
            return "1 天"
        } else if next.intervalDays < 30 {
            return "\(next.intervalDays) 天"
        } else {
            let months = max(1, Int(round(Double(next.intervalDays) / 30.0)))
            return "\(months) 個月"
        }
    }
}
