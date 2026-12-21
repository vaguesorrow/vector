require "test_helper"

class CommunityTest < ActionDispatch::IntegrationTest
  test "public post paths cannot read or change legacy records" do
    author, session = user_session("legacy-author")
    post = author.posts.create!(body: "Публичный пост")
    comment = author.post_comments.create!(post: post, body: "Мой комментарий")
    like = author.post_likes.create!(post: post)
    save = author.saves.create!(saveable: post)
    path = "/posts/#{post.id}"

    [ path, "#{path}/edit", "#{path}/comments/#{comment.id}/edit" ].each do |url|
      session.get url
      session.assert_response :not_found
    end
    assert_no_difference [ "Post.count", "PostComment.count", "PostLike.count", "PostReport.count", "Save.count" ] do
      [ "/posts", "#{path}/comments", "#{path}/like", "#{path}/reports" ].each do |url|
        session.post url, params: { post: { body: "Новый пост" }, post_comment: { body: "Новый комментарий" } }
        session.assert_response :not_found
      end
      [ path, "#{path}/comments/#{comment.id}" ].each do |url|
        session.patch url, params: { post: { body: "Чужая правка" }, post_comment: { body: "Чужая правка" } }
        session.assert_response :not_found
        session.delete url
        session.assert_response :not_found
      end
      session.delete "#{path}/like"
      session.assert_response :not_found
      session.post saves_path, params: { save: { saveable_type: "Post", saveable_id: post.id } }
      session.assert_response :unprocessable_content
      session.delete save_path(save)
      session.assert_response :not_found
    end
    assert_equal "Публичный пост", post.reload.body
    assert post.visible?
    assert_equal "Мой комментарий", comment.reload.body
    assert comment.visible?
    assert PostLike.exists?(like.id)
    session.get saves_path
    session.assert_select "article", count: 0
  end

  test "administrators can moderate comments on existing reports" do
    author, = user_session("post-author")
    reader, reader_session = user_session("post-reader", role: :editor)
    moderator, admin_session = user_session("post-admin", role: :admin)
    post = author.posts.create!(body: "Публичный пост")
    report = reader.post_reports.create!(post: post, reason: "Спам")
    comment = reader.post_comments.create!(post: post, body: "Комментарий")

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
    admin_session.patch hide_comment_admin_post_report_path(report, comment_id: comment.id),
      params: { moderation_reason: "Нарушение в комментарии" }
    admin_session.assert_response :see_other
    assert comment.reload.hidden?
    assert_equal "Нарушение в комментарии", comment.moderation_reason
    assert_equal comment, report.moderation_actions.sole.post_comment
    assert_equal moderator, report.reload.moderator
    assert report.closed?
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

    assert post.reload.visible?
    session.get profile_path
    session.assert_response :success
    session.assert_select "h1", author.display_name
    admin.delete admin_user_block_path(author)
    admin.assert_response :see_other
    assert_not author.reload.blocked?
    assert author.editor?
  end

  test "article saves return to their article or the saved list and exclude drafts" do
    user, session = user_session("save-actions")
    article = user.articles.create!(title: "Статья", body: "Текст", published: true, published_at: Time.current)
    path = article_path(article)
    session.get path
    session.assert_select "form[action=?] input[name=return_to_article][value='1']", saves_path
    session.post saves_path, params: { save: { saveable_type: "Article", saveable_id: article.id }, return_to_article: "1" }
    session.assert_redirected_to path
    save = user.saves.sole
    session.get path
    session.assert_select "form[action=?] input[name=return_to_article][value='1']", save_path(save)
    session.delete save_path(save), params: { return_to_article: "1" }
    session.assert_redirected_to path

    save = user.saves.create!(saveable: article)
    session.delete save_path(save)
    session.assert_redirected_to saves_path

    save = user.saves.create!(saveable: article)
    article.update!(published: false)
    session.get saves_path
    session.assert_select "article", count: 0
    session.delete save_path(save)
    session.assert_response :not_found
    session.post saves_path, params: { save: { saveable_type: "Article", saveable_id: article.id } }
    session.assert_response :not_found
    assert_equal save, user.saves.sole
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
