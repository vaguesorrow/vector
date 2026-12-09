require "test_helper"

class MiniappArticlesTest < ActionDispatch::IntegrationTest
  test "guests see only articles that are published and enabled for the mini app" do
    author = User.create!(email: "miniapp-author@example.test", display_name: "Author", password: "password123")
    visible = author.articles.create!(title: "Видимая статья", body: "Текст", published: true,
      published_at: 1.day.ago, show_in_miniapp: true, cover_url: "/icon.png")
    unlisted = author.articles.create!(title: "Только для клуба", body: "Текст", published: true,
      published_at: 1.day.ago)
    draft = author.articles.create!(title: "Черновик", body: "Текст", show_in_miniapp: true)
    scheduled = author.articles.create!(title: "Запланированная статья", body: "Текст", published: true,
      published_at: 1.day.from_now, show_in_miniapp: true)

    get api_v1_miniapp_articles_path
    assert_response :success
    assert_equal [ { "id" => visible.id, "title" => visible.title, "excerpt" => "Текст",
      "cover_url" => "/icon.png" } ], response.parsed_body

    get api_v1_miniapp_article_path(visible)
    assert_response :success
    assert_equal visible.body, response.parsed_body["body"]
    assert_equal visible.body_format, response.parsed_body["body_format"]

    [ unlisted, draft, scheduled ].each do |article|
      get api_v1_miniapp_article_path(article)
      assert_response :not_found
    end

    get article_path(visible)
    assert_redirected_to new_user_session_path
  end
end
