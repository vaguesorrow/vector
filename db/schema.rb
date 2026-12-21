# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_21_000000) do
  create_table "admission_checklist_completions", force: :cascade do |t|
    t.integer "admission_route_id", null: false
    t.integer "admission_checklist_item_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admission_checklist_item_id"], name: "idx_on_admission_checklist_item_id_6a261a2d9d"
    t.index ["admission_route_id", "admission_checklist_item_id"], name: "idx_on_admission_route_id_admission_checklist_item__a9c80e2976", unique: true
  end

  create_table "admission_checklist_items", force: :cascade do |t|
    t.integer "admission_step_id", null: false
    t.text "body", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admission_step_id"], name: "index_admission_checklist_items_on_admission_step_id"
  end

  create_table "admission_methods", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_admission_methods_on_name", unique: true
  end

  create_table "admission_options", force: :cascade do |t|
    t.integer "program_id", null: false
    t.integer "admission_method_id", null: false
    t.integer "admission_year", null: false
    t.text "conditions"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "archived_at"
    t.index ["admission_method_id"], name: "index_admission_options_on_admission_method_id"
    t.index ["program_id"], name: "index_admission_options_on_program_id"
  end

  create_table "admission_routes", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "admission_option_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admission_option_id"], name: "index_admission_routes_on_admission_option_id"
    t.index ["user_id", "admission_option_id"], name: "index_admission_routes_on_user_id_and_admission_option_id", unique: true
  end

  create_table "admission_steps", force: :cascade do |t|
    t.integer "admission_option_id", null: false
    t.string "name", null: false
    t.text "instruction", null: false
    t.integer "position", null: false
    t.date "opens_on"
    t.date "due_on"
    t.string "source_url", null: false
    t.date "verified_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admission_option_id"], name: "index_admission_steps_on_admission_option_id"
    t.check_constraint "opens_on IS NULL OR due_on IS NULL OR due_on >= opens_on", name: "admission_steps_date_order"
  end

  create_table "answer_options", force: :cascade do |t|
    t.bigint "quiz_question_id", null: false
    t.text "body", null: false
    t.integer "position", null: false
    t.boolean "correct", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["quiz_question_id", "position"], name: "index_answer_options_on_quiz_question_id_and_position", unique: true
    t.index ["quiz_question_id"], name: "index_answer_options_on_quiz_question_id"
  end

  create_table "article_category_transfer_issues", force: :cascade do |t|
    t.integer "article_id", null: false
    t.integer "category_id", null: false
    t.string "reason", null: false
    t.index ["article_id", "category_id"], name: "idx_article_category_transfer_issues", unique: true
    t.index ["article_id"], name: "index_article_category_transfer_issues_on_article_id"
    t.index ["category_id"], name: "index_article_category_transfer_issues_on_category_id"
  end

  create_table "article_likes", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "article_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["article_id"], name: "index_article_likes_on_article_id"
    t.index ["user_id", "article_id"], name: "index_article_likes_on_user_id_and_article_id", unique: true
    t.index ["user_id"], name: "index_article_likes_on_user_id"
  end

  create_table "articles", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "body", null: false
    t.text "excerpt"
    t.string "cover_url"
    t.boolean "published", default: false, null: false
    t.datetime "published_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "body_format", default: "markdown", null: false
    t.boolean "show_in_miniapp", default: false, null: false
    t.index ["user_id"], name: "index_articles_on_user_id"
    t.check_constraint "published = 0 OR published_at IS NOT NULL", name: "published_articles_have_date"
  end

  create_table "categories", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_categories_on_name", unique: true
    t.index ["slug"], name: "index_categories_on_slug", unique: true
  end

  create_table "category_subscriptions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_category_subscriptions_on_category_id"
    t.index ["user_id", "category_id"], name: "index_category_subscriptions_on_user_id_and_category_id", unique: true
    t.index ["user_id"], name: "index_category_subscriptions_on_user_id"
  end

  create_table "club_invitation_requests", force: :cascade do |t|
    t.string "email", null: false
    t.datetime "personal_data_consent_at", null: false
    t.string "token_digest"
    t.datetime "sent_at"
    t.datetime "expires_at"
    t.datetime "accepted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_club_invitation_requests_on_email", unique: true
    t.index ["token_digest"], name: "index_club_invitation_requests_on_token_digest", unique: true
  end

  create_table "comment_reactions", force: :cascade do |t|
    t.integer "comment_id", null: false
    t.integer "user_id", null: false
    t.string "kind", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["comment_id", "user_id"], name: "index_comment_reactions_on_comment_id_and_user_id", unique: true
    t.index ["user_id"], name: "index_comment_reactions_on_user_id"
    t.check_constraint "kind IN ('like', 'dislike')", name: "valid_comment_reaction_kind"
  end

  create_table "comments", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "article_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["article_id"], name: "index_comments_on_article_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "moderation_actions", force: :cascade do |t|
    t.integer "post_report_id", null: false
    t.integer "moderator_id"
    t.integer "post_comment_id"
    t.string "target_type", null: false
    t.string "moderator_name", null: false
    t.text "reason", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["moderator_id"], name: "index_moderation_actions_on_moderator_id"
    t.index ["post_comment_id"], name: "index_moderation_actions_on_post_comment_id"
    t.index ["post_report_id"], name: "index_moderation_actions_on_post_report_id"
  end

  create_table "newsletter_subscribers", force: :cascade do |t|
    t.string "email", null: false
    t.datetime "personal_data_consent_at"
    t.datetime "marketing_consent_at"
    t.datetime "unsubscribed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_newsletter_subscribers_on_email", unique: true
  end

  create_table "post_comments", force: :cascade do |t|
    t.integer "post_id", null: false
    t.integer "user_id", null: false
    t.text "body", null: false
    t.string "visibility", default: "visible", null: false
    t.text "moderation_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id"], name: "index_post_comments_on_post_id"
    t.index ["user_id"], name: "index_post_comments_on_user_id"
  end

  create_table "post_likes", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "post_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id"], name: "index_post_likes_on_post_id"
    t.index ["user_id", "post_id"], name: "index_post_likes_on_user_id_and_post_id", unique: true
  end

  create_table "post_reports", force: :cascade do |t|
    t.integer "post_id", null: false
    t.integer "reporter_id", null: false
    t.text "reason", null: false
    t.string "status", default: "open", null: false
    t.datetime "reviewed_at"
    t.integer "moderator_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["moderator_id"], name: "index_post_reports_on_moderator_id"
    t.index ["post_id", "reporter_id"], name: "index_post_reports_on_open_post_and_reporter", unique: true, where: "status = 'open'"
    t.index ["post_id"], name: "index_post_reports_on_post_id"
    t.index ["reporter_id"], name: "index_post_reports_on_reporter_id"
  end

  create_table "posts", force: :cascade do |t|
    t.integer "user_id", null: false
    t.text "body", null: false
    t.string "visibility", default: "visible", null: false
    t.text "moderation_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_posts_on_user_id"
  end

  create_table "profiles", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "display_name", null: false
    t.string "avatar_url"
    t.text "bio"
    t.string "audience_stage", default: "applicant", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_profiles_on_user_id", unique: true
    t.check_constraint "audience_stage IN ('school_student', 'applicant', 'first_year_student', 'parent', 'employee', 'uncategorized')", name: "profiles_audience_stage_values"
  end

  create_table "programs", force: :cascade do |t|
    t.integer "university_id", null: false
    t.string "name", null: false
    t.string "code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["university_id"], name: "index_programs_on_university_id"
  end

  create_table "quiz_answers", force: :cascade do |t|
    t.bigint "quiz_attempt_id", null: false
    t.bigint "quiz_question_id", null: false
    t.bigint "answer_option_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["answer_option_id"], name: "index_quiz_answers_on_answer_option_id"
    t.index ["quiz_attempt_id", "quiz_question_id"], name: "index_quiz_answers_on_quiz_attempt_id_and_quiz_question_id", unique: true
    t.index ["quiz_attempt_id"], name: "index_quiz_answers_on_quiz_attempt_id"
    t.index ["quiz_question_id"], name: "index_quiz_answers_on_quiz_question_id"
  end

  create_table "quiz_attempts", force: :cascade do |t|
    t.bigint "quiz_id", null: false
    t.bigint "user_id"
    t.string "guest_token_digest"
    t.datetime "started_at", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["guest_token_digest"], name: "index_quiz_attempts_on_guest_token_digest", unique: true, where: "guest_token_digest IS NOT NULL"
    t.index ["quiz_id"], name: "index_quiz_attempts_on_quiz_id"
    t.index ["user_id"], name: "index_quiz_attempts_on_user_id"
  end

  create_table "quiz_questions", force: :cascade do |t|
    t.bigint "quiz_id", null: false
    t.text "body", null: false
    t.integer "position", null: false
    t.text "explanation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["quiz_id", "position"], name: "index_quiz_questions_on_quiz_id_and_position", unique: true
    t.index ["quiz_id"], name: "index_quiz_questions_on_quiz_id"
  end

  create_table "quizzes", force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.string "cover_url"
    t.bigint "article_id"
    t.boolean "published", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["article_id"], name: "index_quizzes_on_article_id"
  end

  create_table "saves", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "saveable_type", null: false
    t.integer "saveable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["saveable_type", "saveable_id"], name: "index_saves_on_saveable"
    t.index ["user_id", "saveable_type", "saveable_id"], name: "index_saves_on_user_id_and_saveable_type_and_saveable_id", unique: true
    t.check_constraint "saveable_type IN ('Article', 'Post')", name: "saves_saveable_types"
  end

  create_table "taggings", force: :cascade do |t|
    t.integer "tag_id"
    t.string "taggable_type"
    t.integer "taggable_id"
    t.string "tagger_type"
    t.integer "tagger_id"
    t.string "context", limit: 128
    t.datetime "created_at", precision: nil
    t.string "tenant", limit: 128
    t.index ["context"], name: "index_taggings_on_context"
    t.index ["tag_id", "taggable_id", "taggable_type", "context", "tagger_id", "tagger_type"], name: "taggings_idx", unique: true
    t.index ["tag_id"], name: "index_taggings_on_tag_id"
    t.index ["taggable_id", "taggable_type", "context"], name: "taggings_taggable_context_idx"
    t.index ["taggable_id", "taggable_type", "tagger_id", "context"], name: "taggings_idy"
    t.index ["taggable_id"], name: "index_taggings_on_taggable_id"
    t.index ["taggable_type", "taggable_id"], name: "index_taggings_on_taggable_type_and_taggable_id"
    t.index ["taggable_type"], name: "index_taggings_on_taggable_type"
    t.index ["tagger_id", "tagger_type"], name: "index_taggings_on_tagger_id_and_tagger_type"
    t.index ["tagger_id"], name: "index_taggings_on_tagger_id"
    t.index ["tagger_type", "tagger_id"], name: "index_taggings_on_tagger_type_and_tagger_id"
    t.index ["tenant"], name: "index_taggings_on_tenant"
  end

  create_table "tags", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "taggings_count", default: 0
    t.index ["name"], name: "index_tags_on_name", unique: true
  end

  create_table "universities", force: :cascade do |t|
    t.string "name", null: false
    t.string "admissions_url", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "role", default: "reader", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "blocked_at"
    t.text "block_reason"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.check_constraint "role IN ('reader', 'editor', 'admin')", name: "users_role_values"
  end

  add_foreign_key "admission_checklist_completions", "admission_checklist_items"
  add_foreign_key "admission_checklist_completions", "admission_routes"
  add_foreign_key "admission_checklist_items", "admission_steps"
  add_foreign_key "admission_options", "admission_methods"
  add_foreign_key "admission_options", "programs"
  add_foreign_key "admission_routes", "admission_options"
  add_foreign_key "admission_routes", "users"
  add_foreign_key "admission_steps", "admission_options"
  add_foreign_key "answer_options", "quiz_questions"
  add_foreign_key "article_category_transfer_issues", "articles", on_delete: :cascade
  add_foreign_key "article_category_transfer_issues", "categories"
  add_foreign_key "article_likes", "articles"
  add_foreign_key "article_likes", "users"
  add_foreign_key "articles", "users"
  add_foreign_key "category_subscriptions", "categories"
  add_foreign_key "category_subscriptions", "users"
  add_foreign_key "comment_reactions", "comments"
  add_foreign_key "comment_reactions", "users"
  add_foreign_key "comments", "articles"
  add_foreign_key "comments", "users"
  add_foreign_key "moderation_actions", "post_comments", on_delete: :nullify
  add_foreign_key "moderation_actions", "post_reports"
  add_foreign_key "moderation_actions", "users", column: "moderator_id", on_delete: :nullify
  add_foreign_key "post_comments", "posts"
  add_foreign_key "post_comments", "users"
  add_foreign_key "post_likes", "posts"
  add_foreign_key "post_likes", "users"
  add_foreign_key "post_reports", "posts"
  add_foreign_key "post_reports", "users", column: "moderator_id", on_delete: :nullify
  add_foreign_key "post_reports", "users", column: "reporter_id"
  add_foreign_key "posts", "users"
  add_foreign_key "profiles", "users"
  add_foreign_key "programs", "universities"
  add_foreign_key "quiz_answers", "answer_options"
  add_foreign_key "quiz_answers", "quiz_attempts"
  add_foreign_key "quiz_answers", "quiz_questions"
  add_foreign_key "quiz_attempts", "quizzes"
  add_foreign_key "quiz_attempts", "users"
  add_foreign_key "quiz_questions", "quizzes"
  add_foreign_key "quizzes", "articles"
  add_foreign_key "saves", "users"
  add_foreign_key "taggings", "tags"
end
