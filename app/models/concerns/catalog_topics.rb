module CatalogTopics
  extend ActiveSupport::Concern

  included do
    validate :tags_belong_to_catalog
  end

  private

  def tags_belong_to_catalog
    return if tag_list.empty?

    known_names = ActsAsTaggableOn::Tag.where(name: tag_list.to_a).pluck(:name)
    errors.add(:tag_list, "выберите темы из списка") if (tag_list - known_names).any?
  end
end
