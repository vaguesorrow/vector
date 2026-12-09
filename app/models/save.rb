class Save < ApplicationRecord
  belongs_to :user
  belongs_to :saveable, polymorphic: true, optional: true

  validates :saveable_type, inclusion: { in: %w[Article Post] }
  validates :saveable, presence: true, if: -> { %w[Article Post].include?(saveable_type) }

  scope :publicly_visible, -> {
    where(saveable_type: "Article", saveable_id: Article.publicly_visible.select(:id))
      .or(where(saveable_type: "Post", saveable_id: Post.visible.select(:id)))
  }
end
