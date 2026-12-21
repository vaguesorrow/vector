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
    assert_select "a[href=?]", root_path(anchor: "home-subscribe"), text: "запросить приглашение"
    assert_select "a[href=?]", new_admission_route_path, text: "собери маршрут"
    assert_select "button[type=button][disabled]", text: "почитай отзывы"
    assert_select "button[type=button][disabled]", text: "найди друзей в чате"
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
    assert_select ".article-topics a[aria-current=page]", topic.name.downcase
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
    [ root_path, index_path ].each do |path|
      get path
      assert_redirected_to about_path
    end
    follow_redirect!
    assert_select "a[href=?]", admin_root_path, text: "администрирование"
    assert_select "a[href=?]", new_admission_route_path, text: "создать маршрут поступления"
    get admin_root_path
    assert_response :success
  end

  test "the desktop and mobile menus show the same ordered links throughout the site" do
    guest_menu = [
      [ "о нас", about_path ], [ "войти", new_user_session_path ]
    ]
    [ root_path, about_path, new_user_session_path, new_user_password_path ].each do |path|
      get path
      assert_response :success
      assert_site_menu guest_menu
    end

    %i[reader admin].each do |role|
      user = User.create!(email: "navigation-#{role}@example.test", password: "password123", display_name: "Member", role: role)
      article = user.articles.create!(title: "Статья", body: "Текст", published: true, published_at: Time.current)
      sign_in user
      menu = [
        [ "о нас", about_path ], [ "статьи", articles_path ]
      ]
      menu << [ "администрирование", admin_root_path ] if role == :admin
      menu << [ "профиль", profile_path ]
      [ about_path, article_path(article), saves_path, profile_path,
        edit_profile_path, new_admission_route_path ].each do |path|
        get path
        assert_response :success
        assert_site_menu menu
      end
      sign_out user
    end
  end

  private

  def assert_site_menu(expected)
    assert_select "header.site-header", count: 1
    [ ".site-header__nav--desktop", ".site-header__menu nav" ].each do |selector|
      links = css_select("#{selector} a")
      assert_equal expected, links.map { |link| [ link.text.strip, link["href"] ] }
      assert_operator links.count { |link| link["aria-current"] == "page" }, :<=, 1
    end
  end

  def assert_public_navigation(article_destination = nil)
    assert_select "header.site-header a.site-header__logo[href=?]", article_destination ? about_path : root_path
    [ ".site-header__nav--desktop", ".site-header__menu nav", ".vector-footer nav" ].each do |nav|
      assert_select "#{nav} a", text: "статьи", count: article_destination ? 1 : 0
      assert_select "#{nav} a[href=?]", about_path, text: "о нас"
    end
    assert_select ".vector-footer a[href=?]", "https://t.me/vector_alma", text: "присоединяйся в телеграм"
  end
end
