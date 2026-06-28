import SwiftUI

struct HeatmapView: View {
    let segments: [HeatmapSegment]
    let onSelect: (HeatmapSegment) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Heatmap", systemImage: "waveform.path")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("コメント密度")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            HStack(alignment: .bottom, spacing: 3) {
                ForEach(segments) { segment in
                    Button {
                        onSelect(segment)
                    } label: {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(segment.dominantCategory?.color.opacity(0.28 + segment.intensity * 0.72) ?? AppTheme.surfaceElevated)
                            .frame(height: 18 + CGFloat(segment.intensity) * 58)
                            .overlay(alignment: .bottom) {
                                if segment.count > 0 {
                                    Circle()
                                        .fill(.white.opacity(0.7))
                                        .frame(width: 3, height: 3)
                                        .padding(.bottom, 4)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(segment.start.minuteSecondText)から\(segment.end.minuteSecondText)、\(segment.count)件")
                }
            }
            .frame(height: 82)
        }
        .padding(16)
        .background(AppTheme.surface.opacity(0.76), in: RoundedRectangle(cornerRadius: 8))
    }
}
