class RemoveCategoryFromArticles < ActiveRecord::Migration[8.1]
  def up
    remove_reference :articles, :category, foreign_key: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Articles can have multiple tags after removing categories"
  end
end
