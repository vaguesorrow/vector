class ModerationAction < ApplicationRecord
  belongs_to :post_report
  belongs_to :moderator, class_name: "User", optional: true
  belongs_to :post_comment, optional: true

  validates :target_type, inclusion: { in: %w[Post PostComment] }
  validates :reason, :moderator_name, presence: true
end
