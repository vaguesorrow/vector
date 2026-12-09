class Post < ApplicationRecord
  include PostVisibility
  include CatalogTopics

  acts_as_taggable_on :tags

  belongs_to :user
  has_many :post_comments, dependent: :destroy
  has_many :post_likes, dependent: :destroy
  has_many :saves, as: :saveable, dependent: :destroy
  has_many :post_reports, dependent: :restrict_with_error
end
