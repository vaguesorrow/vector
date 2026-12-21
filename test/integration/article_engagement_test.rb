require "test_helper"

class ArticleEngagementTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @author = User.create!(email: "comment-author@example.test", password: "password123", display_name: "Автор")
    @reader = User.create!(email: "comment-reader@example.test", password: "password123", display_name: "Читатель")
    @article = @author.articles.create!(title: "Статья", body: "Текст", published: true, published_at: Time.current)
  end

  test "a reader writes comments and likes an article once" do
    sign_in @reader

    assert_no_difference "Comment.count" do
      post comments_article_path(@article), params: { comment: { body: " " } }
      assert_response :unprocessable_content
      assert_select ".article-comment-form [role=alert]"
    end
    assert_difference "Comment.count", 1 do
      post comments_article_path(@article), params: { comment: { body: "<b>Спасибо!</b>", user_id: @author.id } }
      assert_redirected_to article_path(@article, anchor: "comment_#{Comment.last.id}")
    end
    assert_equal @reader, @article.comments.sole.user
    follow_redirect!
    assert_select ".article-comment p", "<b>Спасибо!</b>"
    assert_select ".article-comment p b", count: 0

    assert_difference "ArticleLike.count", 1 do
      2.times do
        post article_like_path(@article)
        assert_redirected_to article_path(@article, anchor: "article-actions")
      end
    end
    follow_redirect!
    assert_select '#article-actions button[aria-pressed="true"][aria-label="нравится статья, 1"]'
    delete article_like_path(@article)
    assert_redirected_to article_path(@article, anchor: "article-actions")
    assert_empty @article.article_likes
  end

  test "comment reactions switch or clear per reader and stay within their article" do
    comment = @article.comments.create!(user: @author, body: "Комментарий")
    reaction_path = article_comment_reaction_path(@article, comment)
    comment.reactions.create!(user: @author, kind: :like)
    sign_in @reader

    assert_difference "CommentReaction.count", 1 do
      2.times do
        patch reaction_path, params: { kind: "like" }
        assert_redirected_to article_path(@article, anchor: "comment_#{comment.id}")
      end
    end
    assert_no_difference "CommentReaction.count" do
      patch reaction_path, params: { kind: "dislike" }
      assert_response :see_other
      patch reaction_path, params: { kind: "other" }
      assert_response :unprocessable_content
    end
    assert @reader.comment_reactions.sole.dislike?
    get article_path(@article)
    assert_select '.article-comment button[aria-pressed="true"][aria-label="не нравится комментарий, 1"]'
    assert_select '.article-comment button[aria-pressed="false"][aria-label="нравится комментарий, 1"]'

    other = @author.articles.create!(title: "Другая статья", body: "Текст", published: true, published_at: Time.current)
    delete article_comment_reaction_path(other, comment)
    assert_response :not_found
    delete reaction_path
    assert_response :see_other
    assert_empty @reader.comment_reactions
    assert_equal @author, comment.reactions.sole.user
  end

  test "guests and unpublished articles cannot receive public interactions" do
    comment = @article.comments.create!(user: @author, body: "Комментарий")
    actions = {
      comments_article_path(@article) => [ :post, { comment: { body: "Текст" } } ],
      article_like_path(@article) => [ :post, {} ],
      article_comment_reaction_path(@article, comment) => [ :patch, { kind: "like" } ]
    }
    guest = open_session
    assert_no_difference [ "Comment.count", "ArticleLike.count", "CommentReaction.count" ] do
      actions.each do |path, (method, parameters)|
        guest.public_send(method, path, params: parameters)
        guest.assert_redirected_to new_user_session_path
      end
      post user_session_path, params: { user: { email: @reader.email, password: "password123" } }
      assert_response :redirect
      @article.update!(published: false)
      actions.each do |path, (method, parameters)|
        public_send(method, path, params: parameters)
        assert_response :not_found
      end
    end
  end
end
