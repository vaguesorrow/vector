require "test_helper"

class ArticlePublicationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "publication@example.test", display_name: "Редактор", role: :admin, password: "password123")
    sign_in @admin
    travel_to Time.utc(2026, 12, 9, 1, 40)
    @attributes = { title: "Поступление", body: "Текст статьи", user_id: @admin.id, show_in_miniapp: "1" }
  end

  test "publishing now needs no date and editing keeps the original publication time" do
    post admin_articles_path, params: { article: @attributes, publication_action: "publish" }
    article = @admin.articles.sole
    assert_redirected_to edit_admin_article_path(article)
    assert_equal Time.current, article.published_at
    assert_visible(article)

    travel 1.hour
    patch admin_article_path(article), params: { article: { title: "Обновлённая статья" }, publication_action: "publish" }
    assert_redirected_to edit_admin_article_path(article)
    assert_equal 1.hour.ago, article.reload.published_at

    patch admin_article_path(article), params: { article: { title: article.title }, publication_action: "draft" }
    assert_redirected_to edit_admin_article_path(article)
    assert_not article.reload.published?
    assert_nil article.published_at
    assert_hidden(article)
  end

  test "draft can be scheduled in Moscow time and becomes visible at the scheduled moment" do
    post admin_articles_path, params: { article: @attributes, publication_action: "draft" }
    article = @admin.articles.sole
    assert_redirected_to edit_admin_article_path(article)
    assert_nil article.published_at
    assert_hidden(article)

    [ "", "invalid", "2026-12-09T04:39" ].each do |date|
      patch admin_article_path(article), params: {
        article: { title: article.title }, publication_action: "schedule", scheduled_publication_at: date
      }
      assert_response :unprocessable_content
      assert_select "[role=alert]", text: /укажите будущую дату/
      assert_not article.reload.published?
    end

    patch admin_article_path(article), params: {
      article: { title: article.title }, publication_action: "schedule", scheduled_publication_at: "2026-12-09T05:30"
    }
    assert_redirected_to edit_admin_article_path(article)
    assert_equal Time.utc(2026, 12, 9, 2, 30), article.reload.published_at
    assert_hidden(article)

    travel_to article.published_at
    assert_visible(article)
  end

  private

  def assert_visible(article)
    get article_path(article)
    assert_response :success
    get api_v1_miniapp_articles_path
    assert_includes response.parsed_body.pluck("id"), article.id
  end

  def assert_hidden(article)
    get article_path(article)
    assert_response :not_found
    get api_v1_miniapp_articles_path
    assert_not_includes response.parsed_body.pluck("id"), article.id
  end
end
