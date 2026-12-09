require_relative "support/article_category_transfer"

class BackfillArticleCategoryTags < ActiveRecord::Migration[8.1]
  include ArticleCategoryTransfer

  def up
    prepare_category_issues
    select_all(<<~SQL).each do |row|
      SELECT articles.id, categories.id AS category_id, categories.name
      FROM articles INNER JOIN categories ON categories.id = articles.category_id
    SQL
      transfer_category(row.fetch("id"), row.fetch("category_id"), row.fetch("name"))
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Category tags may have already been assigned before the backfill"
  end
end
