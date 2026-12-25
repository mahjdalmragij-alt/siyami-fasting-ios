import Foundation

// MARK: - Fasting Plan

enum FastingPlanID: String, Codable, CaseIterable, Identifiable {
    case p12_12 = "12:12"
    case p14_10 = "14:10"
    case p16_8 = "16:8"
    case p18_6 = "18:6"
    case p20_4 = "20:4"
    case p23_1 = "23:1"
    case custom = "custom"

    var id: String { rawValue }
}

struct FastingPlan: Codable, Equatable, Identifiable {
    let planID: FastingPlanID
    var fastingHours: Double
    var eatingHours: Double

    var id: String { planID.rawValue }

    var title: String {
        switch planID {
        case .custom:
            let fInt = Int(fastingHours)
            let fMin = Int((fastingHours - Double(fInt)) * 60)
            if fMin == 0 {
                return "مخصص (\(fInt) س)"
            }
            return "مخصص (\(fInt) س \(fMin) د)"
        default:
            return planID.rawValue
        }
    }

    var badge: String {
        switch planID {
        case .p12_12: return "خفيف"
        case .p14_10: return "مبتدئ"
        case .p16_8: return "الأشهر ⭐"
        case .p18_6: return "متقدم"
        case .p20_4: return "المحارب"
        case .p23_1: return "وجبة واحدة"
        case .custom: return "مرن"
        }
    }

    var subtitle: String {
        switch planID {
        case .p12_12: return "12 ساعة صيام • 12 ساعة أكل"
        case .p14_10: return "14 ساعة صيام • 10 ساعات أكل"
        case .p16_8: return "16 ساعة صيام • 8 ساعات أكل"
        case .p18_6: return "18 ساعة صيام • 6 ساعات أكل"
        case .p20_4: return "20 ساعة صيام • 4 ساعات أكل"
        case .p23_1: return "23 ساعة صيام • ساعة واحدة أكل"
        case .custom:
            let fText = FastingFormatters.shortHoursText(fastingHours)
            let eText = FastingFormatters.shortHoursText(eatingHours)
            return "\(fText) صيام • \(eText) أكل"
        }
    }

    var descriptionText: String {
        switch planID {
        case .p12_12: return "مناسب جداً كبداية لطيفة لتنظيم أوقات الأكل اليومية."
        case .p14_10: return "خطوة ممتازة للمبتدئين، مريح وسهل الالتزام به يومياً."
        case .p16_8: return "النظام الأكثر شيوعاً وتوازناً لحرق الدهون وتحسين الطاقة."
        case .p18_6: return "نافذة أكل أقصر لنتائج أسرع وتفعيل أعمق لحرق الدهون."
        case .p20_4: return "صيام طويل مخصص لمن تعوّد جسمه على الصيام المتقطع."
        case .p23_1: return "نظام الوجبة الواحدة في اليوم (OMAD) للمحترفين."
        case .custom: return "حدد عدد الساعات أو وقت البداية والنهاية بالضبط كما يناسبك."
        }
    }

    var fastingDuration: TimeInterval { fastingHours * 3600 }
    var eatingDuration: TimeInterval { max(1, eatingHours) * 3600 }

    static let presets: [FastingPlan] = [
        FastingPlan(planID: .p12_12, fastingHours: 12, eatingHours: 12),
        FastingPlan(planID: .p14_10, fastingHours: 14, eatingHours: 10),
        FastingPlan(planID: .p16_8, fastingHours: 16, eatingHours: 8),
        FastingPlan(planID: .p18_6, fastingHours: 18, eatingHours: 6),
        FastingPlan(planID: .p20_4, fastingHours: 20, eatingHours: 4),
        FastingPlan(planID: .p23_1, fastingHours: 23, eatingHours: 1)
    ]

    static func custom(fastingHours: Double) -> FastingPlan {
        let clamped = min(max(fastingHours, 1), 72)
        let eating = clamped < 24 ? max(1, 24 - clamped) : 8
        return FastingPlan(planID: .custom, fastingHours: clamped, eatingHours: eating)
    }
}

// MARK: - Fasting Phase State

enum TimerPhase: String, Codable {
    case idle
    case fasting
    case eating
}

// MARK: - Fasting Record (History)

struct FastingRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let startDate: Date
    let endDate: Date
    let targetDuration: TimeInterval
    let planTitle: String

    init(
        id: UUID = UUID(),
        startDate: Date,
        endDate: Date,
        targetDuration: TimeInterval,
        planTitle: String
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.targetDuration = targetDuration
        self.planTitle = planTitle
    }

    var actualDuration: TimeInterval {
        max(0, endDate.timeIntervalSince(startDate))
    }

    var reachedGoal: Bool {
        actualDuration >= targetDuration * 0.98
    }

    var completionRatio: Double {
        guard targetDuration > 0 else { return 1 }
        return min(actualDuration / targetDuration, 1.0)
    }
}

// MARK: - Metabolic Fasting Stage

struct FastingStage: Identifiable, Equatable {
    let id: Int
    let startHour: Double
    let endHour: Double?
    let title: String
    let shortTitle: String
    let icon: String
    let summary: String
    let colorHex: String

    var rangeText: String {
        if let endHour = endHour {
            return "\(Int(startHour)) – \(Int(endHour)) ساعة"
        }
        return "+\(Int(startHour)) ساعة"
    }

    static let allStages: [FastingStage] = [
        FastingStage(
            id: 0,
            startHour: 0,
            endHour: 4,
            title: "هضم الوجبة وارتفاع السكر",
            shortTitle: "هضم الوجبة",
            icon: "fork.knife",
            summary: "يبدأ الجسم بهضم آخر وجبة ويستخدم الجلوكوز كمصدر رئيسي للطاقة، ثم يبدأ مستوى الأنسولين بالانخفاض تدريجياً.",
            colorHex: "38BDF8"
        ),
        FastingStage(
            id: 1,
            startHour: 4,
            endHour: 12,
            title: "انخفاض الأنسولين واستقرار السكر",
            shortTitle: "استقرار الأنسولين",
            icon: "waveform.path.ecg",
            summary: "ينخفض الأنسولين بشكل ملحوظ ويبدأ الجسم بسحب الطاقة من مخزون الجلايكوجين في الكبد، وتهدأ عملية الهضم.",
            colorHex: "A78BFA"
        ),
        FastingStage(
            id: 2,
            startHour: 12,
            endHour: 16,
            title: "بداية حرق الدهون (الكيتوزية الخفيفة)",
            shortTitle: "حرق الدهون",
            icon: "flame.fill",
            summary: "ينفد معظم مخزون السكر السريع، فيتحوّل الجسم إلى تكسير الدهون المخزنة وإنتاج الكيتونات كمصدر طاقة نظيف.",
            colorHex: "F59E0B"
        ),
        FastingStage(
            id: 3,
            startHour: 16,
            endHour: 24,
            title: "تفعيل الالتهام الذاتي (Autophagy)",
            shortTitle: "الالتهام الذاتي",
            icon: "sparkles",
            summary: "ترتفع معدلات حرق الدهون وتبدأ الخلايا بتنظيف نفسها وإعادة تدوير المكونات التالفة لتجديد النشاط الخلوي.",
            colorHex: "10B981"
        ),
        FastingStage(
            id: 4,
            startHour: 24,
            endHour: nil,
            title: "تجديد خلوي عميق",
            shortTitle: "تجديد عميق",
            icon: "bolt.heart.fill",
            summary: "مستويات عالية من الكيتونات والالتهام الذاتي، مع راحة كاملة للجهاز الهضمي. احرص على شرب الماء والأملاح.",
            colorHex: "EC4899"
        )
    ]

    static func stage(forElapsedSeconds seconds: TimeInterval) -> FastingStage {
        let hours = max(0, seconds / 3600)
        for stage in allStages.reversed() {
            if hours >= stage.startHour {
                return stage
            }
        }
        return allStages[0]
    }
}

// MARK: - App Settings & Daily Schedule

enum AppThemeMode: String, Codable, CaseIterable, Identifiable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "تلقائي"
        case .dark: return "داكن"
        case .light: return "فاتح"
        }
    }
}

struct NotificationSettings: Codable, Equatable {
    var notifyFastComplete: Bool = true
    var notifyBeforeFastEnds: Bool = true
    var minutesBeforeFastEnds: Int = 30
    var notifyEatingComplete: Bool = true
    var notifyHydration: Bool = false
    var hydrationIntervalHours: Int = 2

    // Daily recurring schedule
    var dailyScheduleEnabled: Bool = false
    var dailyStartHour: Int = 20 // 8:00 PM
    var dailyStartMinute: Int = 0
    var dailyNotifyStart: Bool = true
    var dailyNotifyEnd: Bool = true
}

struct WaterLog: Codable, Equatable {
    var dayKey: String
    var cups: Int
    var goal: Int
}
