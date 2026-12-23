import SwiftUI
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#endif

// MARK: - Badge Models

enum BadgeCategory: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case plateClub = "Plate Club"
    case strength = "Strength"
    case volume = "Volume"
    case consistency = "Consistency"

    var id: String { rawValue }
}

enum BadgeTier: String, Sendable {
    case bronze = "BRONZE"
    case silver = "SILVER"
    case gold = "GOLD"
    case obsidian = "TITAN"

    var colors: [Color] {
        switch self {
        case .bronze: [Color(hex: "#D97706"), Color(hex: "#92400E")]
        case .silver: [Color(hex: "#94A3B8"), Color(hex: "#475569")]
        case .gold: [Color(hex: "#FBBF24"), Color(hex: "#D97706")]
        case .obsidian: [Color(hex: "#FF6B2C"), Color(hex: "#EC4899")]
        }
    }
}

enum FlexCardTheme: String, CaseIterable, Identifiable {
    case obsidianFire = "Obsidian Fire"
    case goldTrophy = "Gold Trophy"
    case transparentSticker = "Story Sticker"

    var id: String { rawValue }
}

struct LifterBadge: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let category: BadgeCategory
    let tier: BadgeTier
    let icon: String
    let isUnlocked: Bool
    let progress: Double
    let progressLabel: String
    let highlightStat: String
    let unlockedDate: Date?
}

// MARK: - Transferable PNG for Strava-Style Sharing

struct ShareableFlexImage: Transferable {
    let pngData: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            item.pngData
        }
    }
}

// MARK: - Dynamic Badge Engine on WorkoutStore

extension WorkoutStore {
    var lifetimeVolume: Double {
        sessions.reduce(0) { $0 + $1.totalVolumeKg }
    }

    var heaviestRecord: PersonalRecord? {
        records.max(by: { $0.weightKg < $1.weightKg })
    }

    var topThreeTotal: Double {
        records
            .sorted(by: { $0.weightKg > $1.weightKg })
            .prefix(3)
            .reduce(0) { $0 + $1.weightKg }
    }

    var lifterRankTitle: String {
        let unlocked = computedBadges.filter(\.isUnlocked).count
        switch unlocked {
        case 0...2: return "Iron Rookie"
        case 3...5: return "Plate Chaser"
        case 6...8: return "Heavy Hitter"
        case 9...10: return "Barbell Elite"
        default: return "Titan Legend"
        }
    }

    var computedBadges: [LifterBadge] {
        let isLb = unit == .lb
        let u = unit.label
        let maxLift = heaviestRecord?.weightKg ?? 0
        let maxLiftName = heaviestRecord?.exerciseName ?? "Top Lift"
        let top3 = topThreeTotal
        let totalVol = lifetimeVolume
        let totalSessions = sessions.count
        let weekSessions = weeklySessionsCount
        let latestDate = sessions.first?.date ?? heaviestRecord?.date

        func plateThreshold(_ kg: Double, lb: Double) -> Double { isLb ? lb : kg }
        func ratio(_ current: Double, _ target: Double) -> Double {
            guard target > 0 else { return 0 }
            return min(1.0, max(0.0, current / target))
        }

        let p1 = plateThreshold(60, lb: 135)
        let p2 = plateThreshold(100, lb: 225)
        let p3 = plateThreshold(140, lb: 315)
        let p4 = plateThreshold(180, lb: 405)

        let s300 = plateThreshold(300, lb: 660)
        let s400 = plateThreshold(400, lb: 880)
        let s1000lb = plateThreshold(453.5, lb: 1000)

        let v10t = plateThreshold(10_000, lb: 22_000)
        let v50t = plateThreshold(50_000, lb: 110_000)

        return [
            LifterBadge(
                id: "plate_1",
                title: "1-Plate Club",
                subtitle: "Lift \(p1.cleanWeight) \(u)+ on any lift",
                category: .plateClub,
                tier: .bronze,
                icon: "scalemass.fill",
                isUnlocked: maxLift >= p1,
                progress: ratio(maxLift, p1),
                progressLabel: "\(maxLift.cleanWeight) / \(p1.cleanWeight) \(u)",
                highlightStat: "\(maxLift.cleanWeight) \(u) \(maxLiftName)",
                unlockedDate: heaviestRecord?.date
            ),
            LifterBadge(
                id: "plate_2",
                title: "2-Plate Club",
                subtitle: "Lift \(p2.cleanWeight) \(u)+ on any lift",
                category: .plateClub,
                tier: .silver,
                icon: "dumbbell.fill",
                isUnlocked: maxLift >= p2,
                progress: ratio(maxLift, p2),
                progressLabel: "\(maxLift.cleanWeight) / \(p2.cleanWeight) \(u)",
                highlightStat: "\(maxLift.cleanWeight) \(u) \(maxLiftName)",
                unlockedDate: heaviestRecord?.date
            ),
            LifterBadge(
                id: "plate_3",
                title: "3-Plate Club",
                subtitle: "Lift \(p3.cleanWeight) \(u)+ on any lift",
                category: .plateClub,
                tier: .gold,
                icon: "flame.fill",
                isUnlocked: maxLift >= p3,
                progress: ratio(maxLift, p3),
                progressLabel: "\(maxLift.cleanWeight) / \(p3.cleanWeight) \(u)",
                highlightStat: "\(maxLift.cleanWeight) \(u) \(maxLiftName)",
                unlockedDate: heaviestRecord?.date
            ),
            LifterBadge(
                id: "plate_4",
                title: "4-Plate Club",
                subtitle: "Lift \(p4.cleanWeight) \(u)+ on any lift",
                category: .plateClub,
                tier: .obsidian,
                icon: "crown.fill",
                isUnlocked: maxLift >= p4,
                progress: ratio(maxLift, p4),
                progressLabel: "\(maxLift.cleanWeight) / \(p4.cleanWeight) \(u)",
                highlightStat: "\(maxLift.cleanWeight) \(u) \(maxLiftName)",
                unlockedDate: heaviestRecord?.date
            ),
            LifterBadge(
                id: "total_300",
                title: "300 Club",
                subtitle: "\(s300.cleanWeight) \(u) Top-3 combined total",
                category: .strength,
                tier: .silver,
                icon: "bolt.shield.fill",
                isUnlocked: top3 >= s300,
                progress: ratio(top3, s300),
                progressLabel: "\(top3.cleanWeight) / \(s300.cleanWeight) \(u)",
                highlightStat: "\(top3.cleanWeight) \(u) Top-3 Total",
                unlockedDate: latestDate
            ),
            LifterBadge(
                id: "total_400",
                title: "400 Club",
                subtitle: "\(s400.cleanWeight) \(u) Top-3 combined total",
                category: .strength,
                tier: .gold,
                icon: "trophy.fill",
                isUnlocked: top3 >= s400,
                progress: ratio(top3, s400),
                progressLabel: "\(top3.cleanWeight) / \(s400.cleanWeight) \(u)",
                highlightStat: "\(top3.cleanWeight) \(u) Top-3 Total",
                unlockedDate: latestDate
            ),
            LifterBadge(
                id: "total_1000lb",
                title: "1000 lb Club",
                subtitle: "\(s1000lb.cleanWeight) \(u) Top-3 combined total",
                category: .strength,
                tier: .obsidian,
                icon: "star.circle.fill",
                isUnlocked: top3 >= s1000lb,
                progress: ratio(top3, s1000lb),
                progressLabel: "\(top3.cleanWeight) / \(s1000lb.cleanWeight) \(u)",
                highlightStat: "\(top3.cleanWeight) \(u) Top-3 Total",
                unlockedDate: latestDate
            ),
            LifterBadge(
                id: "first_blood",
                title: "First Blood",
                subtitle: "Complete your first workout",
                category: .consistency,
                tier: .bronze,
                icon: "flag.checkered",
                isUnlocked: totalSessions >= 1,
                progress: ratio(Double(totalSessions), 1),
                progressLabel: "\(min(totalSessions, 1)) / 1 workout",
                highlightStat: "\(totalSessions) Workouts Logged",
                unlockedDate: sessions.last?.date
            ),
            LifterBadge(
                id: "weekly_grinder",
                title: "Weekly Grinder",
                subtitle: "Log 4+ workouts in 7 days",
                category: .consistency,
                tier: .silver,
                icon: "calendar.badge.checkmark",
                isUnlocked: weekSessions >= 4,
                progress: ratio(Double(weekSessions), 4),
                progressLabel: "\(weekSessions) / 4 this week",
                highlightStat: "\(weekSessions) Sessions This Week",
                unlockedDate: latestDate
            ),
            LifterBadge(
                id: "iron_habit",
                title: "Iron Habit",
                subtitle: "Log 10+ total workouts",
                category: .consistency,
                tier: .gold,
                icon: "medal.fill",
                isUnlocked: totalSessions >= 10,
                progress: ratio(Double(totalSessions), 10),
                progressLabel: "\(totalSessions) / 10 workouts",
                highlightStat: "\(totalSessions) Total Sessions",
                unlockedDate: latestDate
            ),
            LifterBadge(
                id: "vol_10t",
                title: "10-Ton Club",
                subtitle: "Move \(v10t.cleanWeight) \(u) lifetime volume",
                category: .volume,
                tier: .silver,
                icon: "shippingbox.fill",
                isUnlocked: totalVol >= v10t,
                progress: ratio(totalVol, v10t),
                progressLabel: "\(totalVol.cleanWeight) / \(v10t.cleanWeight) \(u)",
                highlightStat: "\(totalVol.cleanWeight) \(u) Lifted",
                unlockedDate: latestDate
            ),
            LifterBadge(
                id: "vol_50t",
                title: "50-Ton Titan",
                subtitle: "Move \(v50t.cleanWeight) \(u) lifetime volume",
                category: .volume,
                tier: .obsidian,
                icon: "bolt.fill",
                isUnlocked: totalVol >= v50t,
                progress: ratio(totalVol, v50t),
                progressLabel: "\(totalVol.cleanWeight) / \(v50t.cleanWeight) \(u)",
                highlightStat: "\(totalVol.cleanWeight) \(u) Lifted",
                unlockedDate: latestDate
            )
        ]
    }
}

// MARK: - Badges & Trophy Case View

struct BadgesView: View {
    @Environment(WorkoutStore.self) private var store
    @State private var selectedCategory: BadgeCategory = .all
    @State private var flexBadgeToShare: LifterBadge?

    private var allBadges: [LifterBadge] {
        store.computedBadges
    }

    private var unlockedBadges: [LifterBadge] {
        allBadges.filter(\.isUnlocked)
    }

    private var filteredBadges: [LifterBadge] {
        let base = selectedCategory == .all
            ? allBadges
            : allBadges.filter { $0.category == selectedCategory }
        // Show unlocked badges first so the trophy wall pops immediately
        return base.sorted { lhs, rhs in
            if lhs.isUnlocked != rhs.isUnlocked { return lhs.isUnlocked }
            return lhs.progress > rhs.progress
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    trophyHeroCard
                    categoryFilterBar

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(filteredBadges) { badge in
                            BadgeTileCard(badge: badge) {
                                flexBadgeToShare = badge
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color.primary.opacity(0.03))
            .navigationTitle("Badges")
            .sheet(item: $flexBadgeToShare) { badge in
                BadgeFlexShareSheet(badge: badge)
            }
        }
    }

    private var trophyHeroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.lifterRankTitle.uppercased())
                        .font(.caption.weight(.heavy))
                        .tracking(1.1)
                        .foregroundStyle(.orange)

                    Text("\(unlockedBadges.count) of \(allBadges.count) Unlocked")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    Text("Tap any badge to generate a Strava-style Flex Card for Stories & socials.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                }

                Spacer()

                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.orange, .pink],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 58, height: 58)
                    Image(systemName: "trophy.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                }
            }

            if let bestBadge = unlockedBadges.last ?? allBadges.first {
                Button {
                    flexBadgeToShare = bestBadge
                } label: {
                    Label("Create Social Flex Card", systemImage: "square.and.arrow.up")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Color.orange, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(hex: "#111318"), Color(hex: "#1E1B24")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.orange.opacity(0.35), lineWidth: 1)
        )
    }

    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(BadgeCategory.allCases) { cat in
                    let isSelected = selectedCategory == cat
                    Button(cat.rawValue) {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedCategory = cat
                        }
                    }
                    .font(.caption.bold())
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        isSelected ? Color.orange : Color.secondary.opacity(0.12),
                        in: Capsule()
                    )
                    .foregroundStyle(isSelected ? .white : .primary)
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Individual Badge Card

private struct BadgeTileCard: View {
    let badge: LifterBadge
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: badge.isUnlocked ? badge.tier.colors : [Color.secondary.opacity(0.22), Color.secondary.opacity(0.12)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 44, height: 44)

                        Image(systemName: badge.isUnlocked ? badge.icon : "lock.fill")
                            .font(.headline)
                            .foregroundStyle(badge.isUnlocked ? .white : .secondary)
                    }

                    Spacer()

                    if badge.isUnlocked {
                        HStack(spacing: 3) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 9, weight: .bold))
                            Text("FLEX")
                                .font(.system(size: 9, weight: .heavy))
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.16), in: Capsule())
                        .foregroundStyle(.orange)
                    } else {
                        Text(badge.tier.rawValue)
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.secondary.opacity(0.12), in: Capsule())
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(badge.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(badge.isUnlocked ? .primary : .secondary)
                        .lineLimit(1)

                    Text(badge.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 2)

                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: badge.progress)
                        .tint(badge.isUnlocked ? .orange : .secondary)
                    Text(badge.isUnlocked ? "Unlocked ✓" : badge.progressLabel)
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(badge.isUnlocked ? .orange : .secondary)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 162, alignment: .topLeading)
            .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(badge.isUnlocked ? Color.orange.opacity(0.4) : Color.secondary.opacity(0.14), lineWidth: badge.isUnlocked ? 1.4 : 1)
            )
            .opacity(badge.isUnlocked ? 1.0 : 0.78)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Strava-Style Social Flex Share Sheet

struct BadgeFlexShareSheet: View {
    @Environment(WorkoutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let badge: LifterBadge

    @State private var theme: FlexCardTheme = .obsidianFire
    @State private var renderedPNG: ShareableFlexImage?

    private var topPRs: [PersonalRecord] {
        Array(store.records.sorted(by: { $0.weightKg > $1.weightKg }).prefix(3))
    }

    private var lifterName: String {
        store.profile.name.isEmpty ? "TitanSplit Lifter" : store.profile.name
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("Card Style", selection: $theme) {
                        ForEach(FlexCardTheme.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    // Preview Canvas (with dark backdrop when Transparent Story Sticker is chosen)
                    ZStack {
                        if theme == .transparentSticker {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: "#1F2937"), Color(hex: "#111827")],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(
                                    Text("TRANSPARENT PNG OVERLAY")
                                        .font(.system(size: 10, weight: .bold))
                                        .tracking(1.2)
                                        .foregroundStyle(.white.opacity(0.25))
                                        .padding(10),
                                    alignment: .topTrailing
                                )
                        }

                        FlexCardCanvas(
                            badge: badge,
                            lifterName: lifterName,
                            unit: store.unit,
                            topPRs: topPRs,
                            totalSessions: store.sessions.count,
                            theme: theme
                        )
                    }
                    .frame(width: 320, height: 420)
                    .shadow(color: .black.opacity(0.25), radius: 16, y: 8)

                    if let renderedPNG {
                        ShareLink(
                            item: renderedPNG,
                            preview: SharePreview(
                                "TitanSplit • \(badge.title)",
                                image: Image(systemName: "trophy.fill")
                            )
                        ) {
                            Label(
                                theme == .transparentSticker
                                    ? "Share Transparent Sticker (Stories / WhatsApp)"
                                    : "Share Flex Card to Instagram / WhatsApp / X",
                                systemImage: "square.and.arrow.up"
                            )
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.orange, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.white)
                        }
                    }

                    Text(
                        theme == .transparentSticker
                            ? "Exports as a transparent PNG—copy or save to Photos and paste right over your gym selfie on Instagram Stories."
                            : "Exports as a crisp high-res PNG ready for Instagram Stories, WhatsApp Status, or X."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }
                .padding(16)
            }
            .navigationTitle("Flex Your Badge")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { renderCard() }
            .onChange(of: theme) { _, _ in renderCard() }
        }
    }

    @MainActor
    private func renderCard() {
        let canvas = FlexCardCanvas(
            badge: badge,
            lifterName: lifterName,
            unit: store.unit,
            topPRs: topPRs,
            totalSessions: store.sessions.count,
            theme: theme
        )
        .frame(width: 360, height: 480)

        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 3.0
        #if canImport(UIKit)
        if let uiImage = renderer.uiImage, let data = uiImage.pngData() {
            renderedPNG = ShareableFlexImage(pngData: data)
        }
        #endif
    }
}

// MARK: - High-Res Rendered Flex Card View

private struct FlexCardCanvas: View {
    let badge: LifterBadge
    let lifterName: String
    let unit: WeightUnit
    let topPRs: [PersonalRecord]
    let totalSessions: Int
    let theme: FlexCardTheme

    private var accentColor: Color {
        switch theme {
        case .obsidianFire: .orange
        case .goldTrophy: Color(hex: "#FBBF24")
        case .transparentSticker: .orange
        }
    }

    var body: some View {
        VStack(spacing: 18) {
            // Top Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(accentColor)
                    Text("TITANSPLIT")
                        .font(.caption.weight(.black))
                        .tracking(1.6)
                        .foregroundStyle(.white)
                }
                Spacer()
                Text(badge.tier.rawValue)
                    .font(.caption2.weight(.heavy))
                    .tracking(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(accentColor.opacity(0.24), in: Capsule())
                    .foregroundStyle(accentColor)
            }

            Spacer(minLength: 4)

            // Center Metallic Medal
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [accentColor.opacity(0.45), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 68
                        )
                    )
                    .frame(width: 126, height: 126)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: badge.tier.colors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 88, height: 88)
                    .overlay(
                        Circle()
                            .stroke(.white.opacity(0.35), lineWidth: 2)
                    )

                Image(systemName: badge.icon)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(spacing: 6) {
                Text(badge.title.uppercased())
                    .font(.title2.weight(.black))
                    .tracking(0.8)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text(badge.highlightStat)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(accentColor)

                Text(badge.subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.72))
            }

            // Bottom PR Strip (Strava-style stat row)
            if !topPRs.isEmpty {
                HStack(spacing: 8) {
                    ForEach(topPRs) { pr in
                        VStack(spacing: 3) {
                            Text("\(pr.weightKg.cleanWeight) \(unit.label)")
                                .font(.subheadline.monospacedDigit().bold())
                                .foregroundStyle(.white)
                            Text(pr.exerciseName)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 4)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }

            Spacer(minLength: 4)

            // Lifter Footer
            HStack {
                Text(lifterName)
                    .font(.caption.bold())
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text("\((badge.unlockedDate ?? Date()).formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.65))
            }
            .padding(.top, 4)
        }
        .padding(22)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(
                    theme == .transparentSticker ? accentColor.opacity(0.55) : accentColor.opacity(0.35),
                    lineWidth: theme == .transparentSticker ? 1.5 : 1.2
                )
        )
    }

    @ViewBuilder
    private var cardBackground: some View {
        switch theme {
        case .obsidianFire:
            LinearGradient(
                colors: [Color(hex: "#0D0F14"), Color(hex: "#1D1318"), Color(hex: "#0B0C10")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .goldTrophy:
            LinearGradient(
                colors: [Color(hex: "#1A1508"), Color(hex: "#2C2108"), Color(hex: "#0F0D09")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .transparentSticker:
            Color.clear
        }
    }
}
