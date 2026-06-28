import SwiftUI

struct CommentCardView: View {
    let comment: TrackComment
    let currentUserID: String?
    @Binding var replyText: String
    let onLike: () -> Void
    let onReply: () -> Void

    private var isLiked: Bool {
        guard let currentUserID else { return false }
        return comment.likedUserIDs.contains(currentUserID)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(comment.userName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(comment.timestamp.minuteSecondText)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer()

                Label(comment.category.rawValue, systemImage: comment.category.symbolName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(comment.category.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(comment.category.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
            }

            Text(comment.text)
                .font(.body)
                .foregroundStyle(AppTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Button(action: onLike) {
                    Label("\(comment.likeCount)", systemImage: isLiked ? "heart.fill" : "heart")
                        .foregroundStyle(isLiked ? AppTheme.accentPink : AppTheme.textSecondary)
                }

                Spacer()
            }

            if comment.replies.isEmpty == false {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(comment.replies) { reply in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(reply.userName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(reply.text)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.background.opacity(0.55), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("返信を書く", text: $replyText)
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(10)
                    .background(AppTheme.background.opacity(0.55), in: RoundedRectangle(cornerRadius: 8))

                Button(action: onReply) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(comment.category.color)
                }
                .accessibilityLabel("返信する")
            }
        }
        .padding(14)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 8))
    }
}
