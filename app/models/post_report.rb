class PostReport < ApplicationRecord
  belongs_to :post
  belongs_to :reporter, class_name: "User"
  belongs_to :moderator, class_name: "User", optional: true

  has_many :moderation_actions, dependent: :destroy

  enum :status, { open: "open", closed: "closed" }, validate: true
  validates :reason, presence: true

  def review!(moderator:, material: nil, reason: nil)
    with_lock do
      if material&.hide_by_moderation!(reason: reason)
        moderation_actions.create!(moderator: moderator, moderator_name: moderator.display_name,
          target_type: material.class.name, post_comment: material.is_a?(PostComment) ? material : nil, reason: reason)
      end
      update!(status: :closed, reviewed_at: Time.current, moderator: moderator) if open?
    end
  end
end
