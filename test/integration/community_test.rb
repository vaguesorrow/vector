require "test_helper"

class CommunityTest < ActionDispatch::IntegrationTest
  test "users interact with a post and moderators preserve hidden content and decisions" do
    author, author_session = user_session("post-author")
    reader, reader_session = user_session("post-reader", role: :editor)
    moderator, admin_session = user_session("post-admin", role: :admin)

    author_session.get posts_path
    author_session.assert_response :success
    author_session.post posts_path, params: { post: { body: "Публичный пост", user_id: reader.id, visibility: "hidden" } }
    author_session.assert_response :see_other
    post = author.posts.sole
    assert post.visible?
    reader_session.get post_path(post)
    reader_session.assert_response :success

    reader_session.patch post_path(post), params: { post: { body: "Чужая правка" } }
    reader_session.assert_response :not_found
    reader_session.delete post_path(post)
    reader_session.assert_response :not_found
    2.times do
      reader_session.post post_like_path(post)
      reader_session.assert_response :see_other
      reader_session.post saves_path, params: { save: { saveable_type: "Post", saveable_id: post.id } }
      reader_session.assert_response :see_other
      reader_session.post post_reports_path(post), params: { post_report: { reason: "Спам" } }
      reader_session.assert_response :see_other
    end
    assert reader.post_likes.sole
    assert reader.saves.sole
    report = reader.post_reports.open.sole
    assert post.reload.visible?

    reader_session.post post_comments_path(post), params: { post_comment: { body: "Мой комментарий", user_id: author.id } }
    reader_session.assert_response :see_other
    comment = reader.post_comments.sole
    author_session.delete post_comment_path(post, comment)
    author_session.assert_response :not_found
    reader_session.patch post_comment_path(post, comment), params: { post_comment: { body: "Правка комментария" } }
    reader_session.assert_response :see_other

    reader_session.get saves_path
    reader_session.assert_response :success
    reader_session.assert_select "a", "Публичный пост"

    reader_session.patch hide_post_admin_post_report_path(report), params: { moderation_reason: "Причина" }
    reader_session.assert_response :forbidden
    reader_session.patch close_admin_post_report_path(report)
    reader_session.assert_response :forbidden
    reader_session.post admin_user_block_path(author), params: { block_reason: "Причина" }
    reader_session.assert_response :forbidden

    admin_session.get admin_post_reports_path
    admin_session.assert_response :success
    admin_session.get admin_post_report_path(report)
    admin_session.assert_response :success
    admin_session.patch close_admin_post_report_path(report)
    admin_session.assert_response :see_other
    assert report.reload.closed?
    assert post.reload.visible?
    reader_session.post post_reports_path(post), params: { post_report: { reason: "Повторная жалоба" } }
    reader_session.assert_response :see_other
    report = reader.post_reports.open.sole

    admin_session.patch hide_comment_admin_post_report_path(report, comment_id: comment.id),
      params: { moderation_reason: "Нарушение в комментарии" }
    admin_session.assert_response :see_other
    assert comment.reload.hidden?
    assert_equal "Нарушение в комментарии", comment.moderation_reason
    assert_equal comment, report.moderation_actions.sole.post_comment
    assert_equal moderator, report.reload.moderator
    assert report.closed?
    assert report.reviewed_at

    reader_session.get post_path(post)
    reader_session.assert_response :success
    reader_session.assert_select "##{ActionView::RecordIdentifier.dom_id(comment)}", count: 0

    admin_session.patch hide_post_admin_post_report_path(report), params: { moderation_reason: "Нарушение в посте" }
    admin_session.assert_response :see_other
    assert post.reload.hidden?
    assert_equal "Нарушение в посте", post.moderation_reason
    assert_equal post, reader.saves.sole.saveable
    admin_session.get admin_post_report_path(report)
    admin_session.assert_select "p", text: /Нарушение в посте/
    reader_session.get posts_path
    reader_session.assert_select "article", count: 0
    reader_session.get saves_path
    reader_session.assert_select "article", count: 0
    reader_session.get post_path(post)
    reader_session.assert_response :not_found
  end

  test "closing a report and later hiding its post record different moderators" do
    author, = user_session("audit-author")
    reporter, = user_session("audit-reporter")
    closer, first_session = user_session("audit-closer", role: :admin)
    hider, second_session = user_session("audit-hider", role: :admin)
    post = author.posts.create!(body: "Пост для жалобы")
    report = reporter.post_reports.create!(post: post, reason: "Жалоба")

    first_session.patch close_admin_post_report_path(report)
    first_session.assert_response :see_other
    closed_at = report.reload.reviewed_at
    travel 1.hour do
      second_session.patch hide_post_admin_post_report_path(report), params: { moderation_reason: "Решение модератора" }
      second_session.assert_response :see_other
    end

    assert_equal closer, report.reload.moderator
    assert_equal closed_at, report.reviewed_at
    action = report.moderation_actions.sole
    assert_equal hider, action.moderator
    assert_operator action.created_at, :>, closed_at
    assert_equal "Решение модератора", action.reason
    assert post.reload.hidden?

    second_session.get admin_post_report_path(report)
    second_session.assert_select "dd", text: /#{Regexp.escape(closer.email)}/
    second_session.assert_select "li", text: /#{Regexp.escape(hider.display_name)}.*Решение модератора/m
  end

  test "blocking applies to existing sessions and leaves previous content visible" do
    author, session = user_session("blocked-author", role: :editor)
    _, admin = user_session("blocking-admin", role: :admin)
    post = author.posts.create!(body: "Ранее опубликованный пост")

    admin.get admin_users_path
    admin.assert_response :success
    admin.post admin_user_block_path(author), params: { block_reason: "Спам" }
    admin.assert_response :see_other
    assert_equal "Спам", author.reload.block_reason
    assert author.blocked_at
    assert author.editor?

    {
      posts_path => { post: { body: "Новый пост" } },
      post_comments_path(post) => { post_comment: { body: "Новый комментарий" } },
      post_like_path(post) => {},
      post_reports_path(post) => { post_report: { reason: "Новая жалоба" } }
    }.each do |path, params|
      session.post path, params: params
      session.assert_response :forbidden
    end
    session.get post_path(post)
    session.assert_response :success

    admin.delete admin_user_block_path(author)
    admin.assert_response :see_other
    assert_not author.reload.blocked?
    assert author.editor?
    session.post posts_path, params: { post: { body: "После разблокировки" } }
    session.assert_response :see_other
  end

  test "owners edit and remove their content and can undo saves and likes" do
    user, session = user_session("content-owner")
    post = user.posts.create!(body: "Мой пост")
    comment = user.post_comments.create!(post: post, body: "Мой комментарий")
    like = user.post_likes.create!(post: post)
    article = user.articles.create!(title: "Публичная статья", body: "Текст",
      published: true, published_at: Time.current)
    session.post saves_path, params: { save: { saveable_type: "Article", saveable_id: article.id } }
    session.assert_response :see_other
    saved_article = user.saves.sole
    session.get saves_path
    session.assert_select "h2", "Публичная статья"

    article.update!(published: false)
    session.get saves_path
    session.assert_select "article", count: 0
    session.delete save_path(saved_article)
    session.assert_response :see_other
    assert_empty user.saves

    session.delete post_like_path(post)
    session.assert_response :see_other
    assert_not PostLike.exists?(like.id)
    session.patch post_path(post), params: { post: { body: "Исправленный пост" } }
    session.assert_response :see_other
    assert_equal "Исправленный пост", post.reload.body
    session.delete post_comment_path(post, comment)
    session.assert_response :see_other
    assert comment.reload.removed?
    session.delete post_path(post)
    session.assert_response :see_other
    assert post.reload.removed?
  end

  test "article and post save buttons return to their material and list removal stays on the list" do
    user, session = user_session("save-actions")
    article = user.articles.create!(title: "Статья", body: "Текст", published: true, published_at: Time.current)
    post = user.posts.create!(body: "Пост")

    [ [ article, article_path(article) ], [ post, post_path(post) ] ].each do |material, path|
      session.get path
      session.assert_select "form[action=?] input[name=return_to_material][value='1']", saves_path
      session.post saves_path, params: {
        save: { saveable_type: material.class.name, saveable_id: material.id }, return_to_material: "1"
      }
      session.assert_redirected_to path
      save = user.saves.find_by!(saveable: material)
      session.get path
      session.assert_select "form[action=?] input[name=return_to_material][value='1']", save_path(save)
      session.delete save_path(save), params: { return_to_material: "1" }
      session.assert_redirected_to path
    end

    session.post post_like_path(post)
    session.assert_redirected_to post_path(post)
    session.delete post_like_path(post)
    session.assert_redirected_to post_path(post)

    save = user.saves.create!(saveable: post)
    session.delete save_path(save)
    session.assert_redirected_to saves_path
  end

  private

  def user_session(name, role: :reader)
    user = User.create!(email: "#{name}@example.test", password: "password123", display_name: name, role: role)
    session = open_session
    session.post user_session_path, params: { user: { email: user.email, password: "password123" } }
    session.assert_response :redirect
    [ user, session ]
  end
end
