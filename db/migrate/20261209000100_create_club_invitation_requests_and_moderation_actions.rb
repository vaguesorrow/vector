class CreateClubInvitationRequestsAndModerationActions < ActiveRecord::Migration[8.1]
  def change
    create_table :club_invitation_requests do |t|
      t.string :email, null: false
      t.datetime :personal_data_consent_at, null: false
      t.string :token_digest
      t.datetime :sent_at
      t.datetime :expires_at
      t.datetime :accepted_at
      t.timestamps
      t.index :email, unique: true
      t.index :token_digest, unique: true
    end

    create_table :moderation_actions do |t|
      t.references :post_report, null: false, foreign_key: true
      t.references :moderator, foreign_key: { to_table: :users, on_delete: :nullify }
      t.references :post_comment, foreign_key: { on_delete: :nullify }
      t.string :target_type, null: false
      t.string :moderator_name, null: false
      t.text :reason, null: false
      t.timestamps
    end
  end
end
