class CreateCommentReactions < ActiveRecord::Migration[8.1]
  def change
    create_table :comment_reactions do |t|
      t.references :comment, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.string :kind, null: false
      t.timestamps

      t.index [ :comment_id, :user_id ], unique: true
      t.check_constraint "kind IN ('like', 'dislike')", name: "valid_comment_reaction_kind"
    end
  end
end
