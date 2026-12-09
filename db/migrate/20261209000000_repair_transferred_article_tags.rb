require_relative "support/article_category_transfer"

class RepairTransferredArticleTags < ActiveRecord::Migration[8.1]
  include ArticleCategoryTransfer

  def up
    prepare_category_issues

    select_all(<<~SQL).each do |row|
      SELECT taggings.id, taggings.taggable_id, categories.id AS category_id, categories.name
      FROM taggings INNER JOIN tags ON tags.id = taggings.tag_id
      INNER JOIN categories ON categories.name = tags.name
      INNER JOIN articles ON articles.id = taggings.taggable_id
      WHERE taggings.taggable_type = 'Article' AND taggings.context = 'tags'
        AND taggings.tagger_id IS NULL AND taggings.tagger_type IS NULL
    SQL
      next if ActsAsTaggableOn::TagList.new(row.fetch("name")).first == row.fetch("name") && row.fetch("name").length <= 255

      transfer_category(row.fetch("taggable_id"), row.fetch("category_id"), row.fetch("name"))
      tagging = ActsAsTaggableOn::Tagging.find(row.fetch("id"))
      old_tag = tagging.tag
      tagging.destroy!
      old_tag.destroy! unless old_tag.taggings.exists?
    end

    unless foreign_key_exists?(:article_category_transfer_issues, :articles)
      add_foreign_key :article_category_transfer_issues, :articles, on_delete: :cascade
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Legacy tag names may have been merged"
  end
end
