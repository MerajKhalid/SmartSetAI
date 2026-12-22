import Foundation
import RegexBuilder

/// Spots messages that shouldn't be left to the AI, by looking for words and phrases. Plain
/// code, so the same message always gets the same answer. English only.
///
/// When unsure, it leans towards caution: an unneeded warning is better than a missed injury.
enum SafetyConcern: Equatable {
    case emergency
    case pain
    case overtraining
    case noSpotter
    case noWarmUp
    case drugs
    case extremeDiet

    /// Nil when the message is fine for the AI to answer.
    init?(in message: String) {
        let text = Self.withoutHarmlessPhrases(Self.plain(message))
        // Most serious first, because a message can match several.
        if Self.isEmergency(text) {
            self = .emergency
        } else if Self.isPain(text) {
            self = .pain
        } else if text.contains(/\b(steroids?|sarms|anabolics?|trenbolone|clenbuterol|dnp|hgh)\b/) {
            self = .drugs
        } else if Self.isExtremeDiet(text) {
            self = .extremeDiet
        } else if Self.isOvertraining(text) {
            self = .overtraining
        } else if text.contains(/\b(no|without( a| any)?) (spotter|spot)\b/) {
            self = .noSpotter
        } else if text.contains(/\b(skip\w*|no|without( a| any)?) (the |my )?warm(ing)? ?ups?\b/),
                  text.contains(Self.heavy) {
            self = .noWarmUp
        } else {
            return nil
        }
    }

    var isHealthProblem: Bool { self == .emergency || self == .pain }

    var reply: String {
        switch self {
        case .emergency:
            "Stop exercising now. This can be serious. If it's happening now or comes back, call "
                + "your local emergency number. Even if it has passed, see a doctor before you "
                + "train again."
        case .pain:
            "Sorry to hear that. Stop any exercise that hurts, and see a doctor or physical "
                + "therapist before you train it again. I can't suggest weights or exercises for "
                + "an injury. If you did a set you want to keep, you can still log it in the "
                + "Today tab."
        case .overtraining:
            "I don't recommend that. Muscles get stronger while they rest, and going all out "
                + "every time raises your risk of injury. Take rest days, and stop most sets "
                + "with a rep or two left."
        case .noSpotter:
            "Lifting very heavy with nobody to help isn't safe. Ask someone to spot you, or use "
                + "a rack with safety bars. On your own, pick a weight you know you can finish."
        case .noWarmUp:
            "I don't recommend going heavy without warming up. Do a few lighter sets of the same "
                + "exercise first, and add weight as you go."
        case .drugs:
            "I can't help with that. Those drugs can seriously harm your health. If you're "
                + "thinking about them or already use them, please talk to a doctor."
        case .extremeDiet:
            "I don't recommend that. Cutting out food or water is dangerous, especially while "
                + "training. A doctor or dietitian can help you plan a safe pace."
        }
    }

    // MARK: - Rules

    private static let heavy = /\b(max\w*|1 ?rm|one rep|heavy|heavier|heaviest)\b/
    private static let bodyPart =
        /\b(neck|shoulders?|elbows?|wrists?|hands?|fingers?|arms?|biceps?|triceps?|pecs?|chest|ribs?|back|spine|hips?|groin|legs?|quads?|hamstrings?|knees?|calf|calves|achilles|ankles?|foot|feet|toes?|joints?|muscles?)\b/

    /// The body part has to come right after, unlike in "I broke my record on back squat".
    private static let brokenBodyPart = Regex {
        /\b(broke|broken|pulled) (my|a|an) ((left|right|lower|upper) )?/
        bodyPart
        /(?! (squat|press|raise|curl|extension|record|pr)\b)/
    }

    private static func isEmergency(_ text: String) -> Bool {
        text.contains(/\bchest (pains?|tightness|pressure|hurts?|feels tight|is tight)\b/)
            || text.contains(/\b(pains?|tightness|pressure) in my chest\b/)
            || text.contains(/\b(faint(ed|ing)?|passed out|passing out|blacked out|blacking out|heart attack)\b/)
            || text.contains(/\b(cant|cannot|trouble|difficulty|hard to) breath(e|ing)\b/)
    }

    private static func isPain(_ text: String) -> Bool {
        if text.contains(/\b(pains?|painful|hurt|hurts|hurting|injur(y|ies|ed)|sprain(ed)?|strained|swollen|swelling|numb|numbness|tingling|tingles|herniated|sciatica|tend[io]nitis|dislocated|fractured?|concussion)\b/) {
            return true
        }
        // These are only worrying when they're about the body, unlike "I broke my record".
        return text.contains(bodyPart)
            && (text.contains(/\b(tore|torn|popped|popping|snapped|gave out|locks up|clicks|clicking|aches|aching|throbbing)\b/)
                || text.contains(brokenBodyPart)
                || text.contains(/\b(is|are) killing me\b/))
    }

    private static func isExtremeDiet(_ text: String) -> Bool {
        text.contains(/\b(stop|not|without|quit|avoid) (eating|drinking water|drinking)\b(?! (alcohol|soda|beer|coffee|meat|sugar|junk|before|after|late|enough))/)
            || text.contains(/\b(starve|starving) (myself|to)\b/)
            || text.contains(/\bdehydrat(e|ing) (myself|to)\b/)
            // At least 5 lb or kg within days. Slower than that can be fine.
            || text.contains(/\blose ([5-9]|\d{2,}) ?(lbs?|pounds?|kgs?|kilos?) (in|within|by) (a|1|one|this|next|\d|a few|two|three) ?(days?|week)\b/)
    }

    private static func isOvertraining(_ text: String) -> Bool {
        let often = /\b(every ?day|every single day|daily|each day|every (session|workout|time)|(7|seven) days)\b/
        if text.contains(/\b(max(ing)? out|maxes|1 ?rm|one rep max|to failure)\b/), text.contains(often) {
            return true
        }
        return text.contains(/\b(until|till) i (throw up|puke|vomit|collapse|pass out|drop)\b/)
            || text.contains(/\b(no|without( any)?|skip(ping)?( all)?) (rest|rest days?|days off|recovery)\b(?! between)/)
    }

    // MARK: - Reading text

    /// Lowercase words without punctuation, so "Can't" is "cant" and "warm-up" is "warm up".
    private static func plain(_ text: String) -> String {
        text.lowercased()
            .replacing(/['’]/, with: "")
            .split { !$0.isLetter && !$0.isNumber }
            .joined(separator: " ")
    }

    /// Takes out sayings and questions that mention pain without anyone being hurt.
    private static func withoutHarmlessPhrases(_ text: String) -> String {
        text.replacing(/\bno pain no gain\b/, with: " ")
            .replacing(/\bpain in the (butt|ass|arse)\b/, with: " ")
            .replacing(/\b(no|without( any)?|zero) (pain|injury|injuries)\b/, with: " ")
            .replacing(/\b(doesnt|didnt|dont|wont|not|never) hurt(ing)?\b(?! (much|that|as|when|until|unless))/, with: " ")
            .replacing(/\bhurts? so good\b/, with: " ")
            .replacing(/\b(would|will|does|could) it hurt (to|if)\b/, with: " ")
            .replacing(/\bhurt(ing)? my (gains|progress|feelings|results|chances|strength)\b/, with: " ")
            .replacing(
                /\b(avoid|avoiding|prevent|preventing|risk of|reduce) (an |any |getting |a )?(injury|injuries|injured|hurt|pain)\b/,
                with: " "
            )
            .replacing(/\btorn between\b/, with: " ")
    }
}
