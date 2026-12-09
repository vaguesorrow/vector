class AddAdmissionArchivingAndCommunity < ActiveRecord::Migration[8.1]
  def change
    add_column :admission_options, :archived_at, :datetime
    add_column :users, :blocked_at, :datetime
    add_column :users, :block_reason, :text

    create_table :posts do |t|
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false
      t.string :visibility, default: "visible", null: false
      t.text :moderation_reason
      t.timestamps
    end

    create_table :post_comments do |t|
      t.references :post, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :body, null: false
      t.string :visibility, default: "visible", null: false
      t.text :moderation_reason
      t.timestamps
    end

    create_table :post_likes do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :post, null: false, foreign_key: true
      t.index %i[user_id post_id], unique: true
      t.timestamps
    end

    create_table :saves do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :saveable, polymorphic: true, null: false
      t.index %i[user_id saveable_type saveable_id], unique: true
      t.check_constraint "saveable_type IN ('Article', 'Post')", name: "saves_saveable_types"
      t.timestamps
    end

    create_table :post_reports do |t|
      t.references :post, null: false, foreign_key: true
      t.references :reporter, null: false, foreign_key: { to_table: :users }
      t.text :reason, null: false
      t.string :status, null: false, default: "open"
      t.datetime :reviewed_at
      t.references :moderator, foreign_key: { to_table: :users, on_delete: :nullify }
      t.index %i[post_id reporter_id], unique: true, where: "status = 'open'",
        name: "index_post_reports_on_open_post_and_reporter"
      t.timestamps
    end
  end
end
