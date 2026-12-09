module PostVisibility
  extend ActiveSupport::Concern

  included do
    enum :visibility, { visible: "visible", hidden: "hidden", removed: "removed" }, validate: true
    validates :body, presence: true
    validates :moderation_reason, presence: true, if: :hidden?
  end

  def remove_by_author!
    with_lock { update!(visibility: :removed) if visible? }
  end

  def hide_by_moderation!(reason:)
    with_lock { update!(visibility: :hidden, moderation_reason: reason) unless hidden? }
  end
end
