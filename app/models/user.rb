class User < ApplicationRecord
  has_one :profile, dependent: :destroy
  has_many :articles, dependent: :restrict_with_error
  has_many :comments, dependent: :destroy
  has_many :comment_reactions, dependent: :destroy
  has_many :article_likes, dependent: :destroy
  has_many :liked_articles, through: :article_likes, source: :article
  has_many :legacy_category_subscriptions, dependent: :restrict_with_error, foreign_key: :user_id
  has_many :quiz_attempts, dependent: :nullify
  has_many :admission_routes, dependent: :destroy
  has_many :posts, dependent: :restrict_with_error
  has_many :post_comments, dependent: :restrict_with_error
  has_many :post_likes, dependent: :destroy
  has_many :saves, dependent: :destroy
  has_many :post_reports, foreign_key: :reporter_id, inverse_of: :reporter, dependent: :restrict_with_error

  validates :block_reason, presence: true, if: :blocked?
  validates :email, :role, presence: true
  validates :email, uniqueness: true
  enum :role, { "reader" => "reader", "editor" => "editor", "admin" => "admin" }, validate: true
  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable
  accepts_nested_attributes_for :profile
  validates :profile, presence: true
  validates_associated :profile
  normalizes :email, with: ->(value) { value.strip.downcase }

  def blocked?
    blocked_at.present?
  end

  def display_name=(value)
    (profile || build_profile).display_name = value
  end

  def display_name
    profile&.display_name
  end
end
