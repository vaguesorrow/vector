class CommentReaction < ApplicationRecord
  belongs_to :comment
  belongs_to :user

  enum :kind, { like: "like", dislike: "dislike" }, validate: true
end
