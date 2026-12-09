class AddShowInMiniappToArticles < ActiveRecord::Migration[8.1]
  def change
    add_column :articles, :show_in_miniapp, :boolean, default: false, null: false
  end
end
