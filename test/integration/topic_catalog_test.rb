require "test_helper"

class TopicCatalogTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "one editorial topic filters published articles and visible posts" do
    editor = User.create!(email: "topics-editor@example.test", display_name: "Editor", role: :editor, password: "password123")
    admin = User.create!(email: "topics-admin@example.test", display_name: "Admin", role: :admin, password: "password123")
    reader = User.create!(email: "topics-reader@example.test", display_name: "Reader", password: "password123")
    topic = "Сроки, документы"

    sign_in editor
    get new_admin_tag_path
    assert_response :success
    post admin_tags_path, params: { tag: { name: topic } }
    assert_response :see_other
    sign_out editor
    sign_in admin
    post admin_articles_path, params: { article: { title: "Приём документов", body: "Текст", user_id: admin.id,
      published: "1", published_at: Time.current, tag_list: [ "", topic ] } }
    assert_response :see_other
    article = Article.find_by!(title: "Приём документов")
    assert_equal [ topic ], article.tag_list
    get admin_articles_path, params: { tag: topic }
    assert_select "td", text: "Приём документов"
    sign_out admin

    sign_in reader
    get posts_path
    assert_select "select[name='post[tag_list][]'] option", text: topic
    assert_no_difference [ "Post.count", "ActsAsTaggableOn::Tag.count" ] do
      post posts_path, params: { post: { body: "Запрещённая тема", tag_list: [ "Новая тема" ] } }
      assert_response :unprocessable_content
    end
    post posts_path, params: { post: { body: "Вопрос о приёме", tag_list: [ "", topic ] } }
    assert_response :see_other
    discussion = reader.posts.sole
    assert_equal article.tags.sole.id, discussion.tags.sole.id
    Article.create!(title: "Черновик", user: admin, body: "Текст", tag_list: [ topic ])
    Post.create!(body: "Скрытый пост", user: reader, tag_list: [ topic ], visibility: :hidden, moderation_reason: "Причина")
    Post.create!(body: "Пост без темы", user: reader)

    get catalog_path, params: { tag: topic }
    assert_response :success
    assert_select "article", count: 2
    assert_select "article h3", "Приём документов"
    assert_select "article h3", "Вопрос о приёме"
    get posts_path, params: { tag: topic }
    assert_select "article", count: 1

    patch post_path(discussion), params: { post: { tag_list: [ "" ] } }
    assert_response :see_other
    assert_empty discussion.reload.tag_list
  end

  test "admin renames a topic in place and updates or clears the topics of an existing article" do
    admin = User.create!(email: "topic-maintainer@example.test", display_name: "Admin", role: :admin, password: "password123")
    tag = ActsAsTaggableOn::Tag.create!(name: "Старое название")
    other = ActsAsTaggableOn::Tag.create!(name: "Вторая тема")
    article = admin.articles.create!(title: "Правила приёма", body: "Текст", published: true,
      published_at: Time.current, tag_list: [ tag.name ])
    post = admin.posts.create!(body: "Обсуждение правил", tag_list: [ tag.name ])
    sign_in admin

    get admin_tags_path
    assert_select "a[href=?]", edit_admin_tag_path(tag), text: "редактировать"
    get edit_admin_tag_path(tag)
    assert_select "input[name='tag[name]'][value=?]", tag.name
    patch admin_tag_path(tag), params: { tag: { name: other.name } }
    assert_response :unprocessable_content
    assert_select "[role=alert]"
    assert_equal "Старое название", tag.reload.name

    renamed = "Правила, документы"
    patch admin_tag_path(tag), params: { tag: { name: renamed } }
    assert_redirected_to admin_tags_path
    assert_equal renamed, tag.reload.name
    assert_equal [ tag.id ], article.reload.tag_ids
    assert_equal [ tag.id ], post.reload.tag_ids

    get catalog_path, params: { tag: renamed }
    assert_select "article h3 a[href=?]", article_path(article), article.title
    assert_select "article h3", post.body
    get edit_admin_article_path(article)
    assert_select "input[type=hidden][name='article[tag_list][]'][value='']"
    assert_select "input[type=checkbox][name='article[tag_list][]'][value=?][checked]", renamed

    patch admin_article_path(article), params: { article: { tag_list: [ "", other.name ] } }
    assert_redirected_to edit_admin_article_path(article)
    follow_redirect!
    assert_select "input[type=checkbox][name='article[tag_list][]'][value=?][checked]", other.name
    assert_equal [ other.name ], article.reload.tag_list
    get catalog_path, params: { tag: renamed }
    assert_select "article h3", text: article.title, count: 0
    assert_select "article h3", post.body

    patch admin_article_path(article), params: { article: { tag_list: [ "" ] } }
    assert_redirected_to edit_admin_article_path(article)
    follow_redirect!
    assert_select "input[type=checkbox][name='article[tag_list][]'][checked]", count: 0
    assert_empty article.reload.tag_list
  end
end
