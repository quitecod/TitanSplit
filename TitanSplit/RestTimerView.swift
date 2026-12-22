import SwiftUI

struct RestTimerBar: View {
    @Environment(WorkoutStore.self) private var store

    private var progress: Double {
        guard store.restTotalSeconds > 0 else { return 0 }
        return Double(store.restRemainingSeconds) / Double(store.restTotalSeconds)
    }

    private var formattedTime: String {
        let mins = store.restRemainingSeconds / 60
        let secs = store.restRemainingSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.25), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.4), value: progress)
                Image(systemName: "timer")
                    .font(.caption.bold())
                    .foregroundStyle(.orange)
            }
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text("Rest Timer")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formattedTime)
                    .font(.title3.monospacedDigit().bold())
            }

            Spacer()

            HStack(spacing: 6) {
                Button("+30s") {
                    store.startRestTimer(seconds: store.restRemainingSeconds + 30)
                }
                .font(.caption.bold())
                .buttonStyle(.bordered)
                .tint(.orange)

                Button {
                    store.stopRestTimer()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.bold())
                }
                .buttonStyle(.bordered)
                .tint(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.orange.opacity(0.3), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
    }
}
