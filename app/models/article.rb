class Article < ApplicationRecord
  include CatalogTopics

  HTML_TAGS = %w[p br h1 h2 h3 h4 h5 h6 strong b em i u s blockquote pre code ol ul li a span sub sup img figure figcaption].freeze
  HTML_ATTRIBUTES = %w[href title class style id src alt width height].freeze

  acts_as_taggable_on :tags

  belongs_to :user
  has_many :comments, dependent: :destroy
  has_many :saves, as: :saveable, dependent: :destroy
  has_many :article_likes, dependent: :destroy
  has_many :liking_users, through: :article_likes, source: :user
  validates :title, :body, presence: true
  validates :body_format, inclusion: { in: %w[markdown html] }
  before_validation :sanitize_formatted_body
  has_many :quizzes, dependent: :nullify
  validates :published, inclusion: { in: [ true, false ] }
  validates :published_at, presence: true, if: :published?
  scope :publicly_visible, -> { where(published: true).where("published_at <= ?", Time.current) }

  scope :visible_in_miniapp, -> { publicly_visible.where(show_in_miniapp: true) }

  def body_for_display
    return body unless body_format == "html"

    sanitized = Rails::HTML5::SafeListSanitizer.new.sanitize(body.to_s,
      tags: HTML_TAGS, attributes: HTML_ATTRIBUTES)
    fragment = Nokogiri::HTML5.fragment(sanitized)
    clean_legacy_typography(fragment)
    fragment.to_html
  end

  private

  def clean_legacy_typography(fragment)
    fragment.css("[style]").each do |node|
      declarations = Crass.parse_properties(node["style"]).select { |part| part[:node] == :property }
      declarations.reject! do |part|
        property = part[:name].downcase
        legacy_family = %w[font font-family].include?(property) && part[:value].match?(/\bfyl\b/i)
        explicit_size = property == "font" && part[:children].any? { |token| %i[dimension percentage].include?(token[:node]) }
        property == "font-size" || legacy_family || explicit_size
      end
      if declarations.empty?
        node.remove_attribute("style")
      else
        node["style"] = declarations.map { |part| Crass::Parser.stringify(part[:tokens]) }.join("; ")
      end
    end
    fragment.css("[class]").each do |node|
      classes = node["class"].split.reject { |name| name.casecmp?("ql-font-fyl") || name.start_with?("ql-size-") }
      if classes.empty?
        node.remove_attribute("class")
      else
        node["class"] = classes.join(" ")
      end
    end
  end

  def sanitize_formatted_body
    return unless body_format == "html" && (will_save_change_to_body? || will_save_change_to_body_format?)

    self.body = body_for_display
    fragment = Nokogiri::HTML5.fragment(body)
    self.body = "" if fragment.text.gsub(/\u00a0|\u200b/, " ").strip.empty? && fragment.css("img[src]").empty?
  end
end
