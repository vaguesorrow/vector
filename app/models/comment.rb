class Comment < ApplicationRecord
  belongs_to :user
  belongs_to :article
  has_many :reactions, class_name: "CommentReaction", dependent: :destroy

  validates :body, presence: true
end
