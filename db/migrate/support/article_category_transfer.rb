module ArticleCategoryTransfer
  private

  def prepare_category_issues
    create_table :article_category_transfer_issues, if_not_exists: true do |t|
      t.references :article, null: false
      t.references :category, null: false, foreign_key: true
      t.string :reason, null: false
      t.index %i[article_id category_id], unique: true, name: "idx_article_category_transfer_issues"
    end
  end

  def transfer_category(article_id, category_id, original_name)
    name = ActsAsTaggableOn::TagList.new(original_name).first
    reason = if name.blank?
      "blank_name"
    elsif name.length > 255
      "name_too_long"
    end

    if reason
      execute(<<~SQL)
        INSERT INTO article_category_transfer_issues (article_id, category_id, reason)
        VALUES (#{connection.quote(article_id)}, #{connection.quote(category_id)}, #{connection.quote(reason)})
        ON CONFLICT (article_id, category_id) DO NOTHING
      SQL
      say "Category #{category_id}, article #{article_id}: #{reason}"
      return
    end

    tag = ActsAsTaggableOn::Tag.find_or_create_by!(name: name)
    ActsAsTaggableOn::Tagging.find_or_create_by!(
      tag: tag, taggable_type: "Article", taggable_id: article_id, context: "tags", tagger_id: nil, tagger_type: nil
    )
  end
end
