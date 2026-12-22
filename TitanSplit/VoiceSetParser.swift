import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

struct ParsedVoiceSet: Hashable, Sendable {
    let weight: Double
    let reps: Int
    let exerciseName: String?
    let usedAppleFoundationModels: Bool
}

#if canImport(FoundationModels)
@available(iOS 26.0, macOS 26.0, visionOS 26.0, *)
@Generable
private struct AFMParsedSet {
    @Guide(description: "Weight lifted as a positive number, e.g. 80 or 140.5")
    var weight: Double

    @Guide(description: "Number of repetitions completed as a positive integer, e.g. 6")
    var reps: Int

    @Guide(description: "Exact exercise name from today's workout if the user mentioned one, otherwise an empty string")
    var exerciseName: String
}
#endif

enum VoiceSetParser {
    static var isAppleFoundationModelsAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, visionOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability {
                return true
            }
        }
        #endif
        return false
    }

    static func parse(
        utterance: String,
        todaysExercises: [String],
        unit: WeightUnit
    ) async -> ParsedVoiceSet? {
        let trimmed = utterance.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // 1. Try on-device Apple Foundation Models first when available
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, visionOS 26.0, *),
           case .available = SystemLanguageModel.default.availability {
            let exerciseList = todaysExercises.isEmpty ? "None" : todaysExercises.joined(separator: ", ")
            let instructions = """
            You parse short spoken gym workout logs into weight, reps, and optional exercise name.
            User's weight unit is \(unit.label).
            Today's exercises: \(exerciseList).
            Examples:
            - "80 for 6" -> weight: 80, reps: 6, exerciseName: ""
            - "140 by 3 deadlift" -> weight: 140, reps: 3, exerciseName: "Deadlift"
            - "bench 60 for 8" -> weight: 60, reps: 8, exerciseName: "Flat Bench Press"
            Only set exerciseName if the user explicitly mentioned an exercise; otherwise return "".
            """

            let session = LanguageModelSession(instructions: instructions)
            if let response = try? await session.respond(to: trimmed, generating: AFMParsedSet.self) {
                let parsed = response.content
                if parsed.weight > 0 && parsed.reps > 0 {
                    let rawName = parsed.exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
                    return ParsedVoiceSet(
                        weight: parsed.weight,
                        reps: parsed.reps,
                        exerciseName: rawName.isEmpty ? nil : rawName,
                        usedAppleFoundationModels: true
                    )
                }
            }
        }
        #endif

        // 2. Deterministic offline fallback parser (handles "80 for 6", "140x3 deadlift", "60 kg 8 reps", etc.)
        return parseDeterministically(utterance: trimmed, todaysExercises: todaysExercises)
    }

    static func parseDeterministically(utterance: String, todaysExercises: [String]) -> ParsedVoiceSet? {
        let lower = utterance.lowercased()

        // Extract all numbers (integers or decimals)
        let pattern = #"\d+(?:\.\d+)?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let nsRange = NSRange(lower.startIndex..<lower.endIndex, in: lower)
        let numbers: [Double] = regex.matches(in: lower, range: nsRange).compactMap { match in
            guard let range = Range(match.range, in: lower) else { return nil }
            return Double(lower[range])
        }

        guard numbers.count >= 2 else { return nil }
        let weight = numbers[0]
        let reps = max(1, Int(numbers[1].rounded()))
        guard weight > 0 else { return nil }

        // Check if any of today's exercises were mentioned in the utterance
        let matchedExercise = matchExerciseName(in: lower, candidates: todaysExercises)
        return ParsedVoiceSet(
            weight: weight,
            reps: reps,
            exerciseName: matchedExercise,
            usedAppleFoundationModels: false
        )
    }

    static func matchExerciseName(in text: String, candidates: [String]) -> String? {
        let lower = text.lowercased()
        // Exact substring match first
        if let exact = candidates.first(where: { lower.contains($0.lowercased()) }) {
            return exact
        }
        // Significant keyword match (e.g. "bench" -> "Flat Bench Press", "squat" -> "Squats", "deadlift" -> "Deadlift")
        let stopWords: Set<String> = ["for", "by", "at", "on", "of", "the", "set", "reps", "rep", "kg", "kgs", "lb", "lbs", "log", "tell", "titan", "titansplit"]
        let spokenTokens = lower
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 3 && !stopWords.contains($0) }

        for candidate in candidates {
            let candidateTokens = candidate.lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count >= 3 }
            for token in spokenTokens {
                if candidateTokens.contains(where: { $0.hasPrefix(token) || token.hasPrefix($0) }) {
                    return candidate
                }
            }
        }
        return nil
    }
}
