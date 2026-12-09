require "test_helper"

class PublicPagesTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "public pages open without signing in" do
    [ root_path, index_path ].each do |path|
      get path
      assert_response :success
      assert_public_navigation
      assert_select "a[href=?]", admin_root_path, count: 0
      assert_select "a[href=?]", profile_path, count: 0
      assert_select "a[href=?]", catalog_path, count: 0
    end
    get about_path
    assert_response :success
    assert_select "h1", "я(мы) команда вектор"
    assert_public_navigation
    assert_select ".about-step", count: 3
    assert_select "a.about-button--start[href=?]", root_path
    assert_select "a.about-button--apply[href=?]", "https://t.me/vaguesorrow", text: /подать заявку/i
    get admin_root_path
    assert_redirected_to new_user_session_path
  end

  test "members can browse published articles and guests cannot read them" do
    editor = User.create!(email: "articles-editor@example.test", password: "password123", display_name: "Editor", role: :editor)
    earlier = editor.articles.create!(title: "Порядок подачи", body: "Соберите документы.", published: true, published_at: 3.days.ago)
    latest = editor.articles.create!(title: "Правила приёма", body: "<p><strong>Сроки приёма</strong></p>", body_format: "html",
      excerpt: "Проверьте правила.", cover_url: "https://example.test/cover.jpg", published: true, published_at: 1.day.ago)
    draft = editor.articles.create!(title: "Черновик", body: "В работе.")
    future = editor.articles.create!(title: "Будущая статья", body: "Появится позже.", published: true, published_at: 1.day.from_now)
    editor.posts.create!(body: "Пост пользователя")

    get root_path
    assert_select ".home-material-card", count: 0
    assert_select "form[action=?]", invitation_requests_path
    [ articles_path, article_path(latest), catalog_path ].each do |path|
      get path
      assert_redirected_to new_user_session_path
      assert_not_includes response.body, latest.title
    end

    sign_in editor
    get articles_path
    assert_select ".home-material-card", count: 2
    assert_select ".home-material-card a[href=?] p", article_path(latest), text: "Проверьте правила."
    assert_select ".home-material-card a[href=?] img[src=?]", article_path(latest), latest.cover_url
    assert_select ".home-material-card a[href=?] p", article_path(earlier), text: "Соберите документы."
    assert_select ".home-material-card a[href=?] img", article_path(earlier), count: 0

    older = editor.articles.create!(title: "Ранний материал", body: "Текст.", published: true, published_at: 4.days.ago)
    third = editor.articles.create!(title: "Документы", body: "Текст.", published: true, published_at: 2.days.ago)
    get articles_path
    assert_select ".site-header__nav a[href=?]", articles_path, text: "статьи"
    assert_response :success
    assert_select "h1", "статьи"
    assert_public_navigation(articles_path)
    assert_equal [ latest, third, earlier, older ].map { |article| article_path(article) },
      css_select(".home-material-card a").map { |link| link["href"] }

    topic = ActsAsTaggableOn::Tag.create!(name: "Учёба")
    post_topic = ActsAsTaggableOn::Tag.create!(name: "Только посты")
    latest.update!(tag_list: [ topic.name ])
    editor.posts.sole.update!(tag_list: [ post_topic.name ])
    get articles_path, params: { tag: topic.name }
    assert_equal [ article_path(latest) ], css_select(".home-material-card a").map { |link| link["href"] }
    assert_select ".article-topics a[aria-current=page]", topic.name
    assert_select ".article-topics a", text: post_topic.name, count: 0

    get article_path(latest)
    assert_response :success
    assert_select "h1", latest.title
    assert_public_navigation(articles_path)
    assert_select ".article-page__body strong", "Сроки приёма"
    get article_path(older)
    assert_response :success
    [ draft, future ].each do |article|
      get article_path(article)
      assert_response :not_found
    end
  end

  test "admin sees the administration link on the public home page" do
    admin = User.create!(email: "public-admin@example.test", password: "password123", display_name: "Admin", role: "admin")
    sign_in admin
    get root_path
    assert_response :success
    assert_select "a[href=?]", admin_root_path, text: "администрирование"
    get admin_root_path
    assert_response :success
  end

  private

  def assert_public_navigation(article_destination = new_user_session_path)
    assert_select "header.site-header a.site-header__logo[href=?]", root_path
    [ ".site-header__nav--desktop", ".site-header__menu nav" ].each do |nav|
      assert_select "#{nav} a[href=?]", article_destination, text: "статьи"
      assert_select "#{nav} a[href=?]", about_path, text: "о проекте"
    end
  end
end
