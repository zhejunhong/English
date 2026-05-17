import Foundation

enum PronunciationGuide {
    static func approximatePinyin(from phonetic: String) -> String {
        var ipa = phonetic
            .replacingOccurrences(of: "/", with: "")
            .replacingOccurrences(of: "[", with: "")
            .replacingOccurrences(of: "]", with: "")
            .replacingOccurrences(of: "ˈ", with: "-")
            .replacingOccurrences(of: "ˌ", with: "-")
            .replacingOccurrences(of: "ː", with: "")
            .lowercased()

        let replacements: [(String, String)] = [
            ("tʃ", "qi"), ("dʒ", "ji"), ("ʃ", "xi"), ("ʒ", "ri"),
            ("θ", "si"), ("ð", "zi"), ("ŋ", "ng"),
            ("eɪ", "ei"), ("oʊ", "ou"), ("aɪ", "ai"), ("aʊ", "ao"), ("ɔɪ", "oi"),
            ("ɪə", "yi-e"), ("eə", "ei-e"), ("ʊə", "wu-e"),
            ("i", "yi"), ("ɪ", "i"), ("e", "e"), ("æ", "ai"), ("ɑ", "a"),
            ("ɒ", "ao"), ("ɔ", "ao"), ("ʌ", "a"), ("ə", "e"), ("ɜ", "er"),
            ("u", "wu"), ("ʊ", "u"),
            ("j", "y"), ("r", "r")
        ]

        for (source, target) in replacements {
            ipa = ipa.replacingOccurrences(of: source, with: target)
        }

        ipa = ipa.replacingOccurrences(of: #"[^a-z-]+"#, with: "-", options: .regularExpression)
            .replacingOccurrences(of: #"-+"#, with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))

        return ipa
    }
}
