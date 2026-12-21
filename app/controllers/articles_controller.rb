class ArticlesController < ApplicationController
  before_action :authenticate_user!
  before_action -> { response.headers["Cache-Control"] = "no-store" }
  before_action :load_article, only: %i[show create_comment]

  def index
    visible = Article.publicly_visible
    @topics = ActsAsTaggableOn::Tag.for_context("tags")
      .where(taggings: { taggable_type: "Article", taggable_id: visible.select(:id) }).order(:name)
    @articles = visible.includes(:tags).order(published_at: :desc, id: :desc)
    @active_topic = params[:tag] if params[:tag].is_a?(String) && params[:tag].present?
    @articles = @articles.tagged_with([ @active_topic ]) if @active_topic
  end

  def show
    @comment = Comment.new
    load_article_page
  end

  def create_comment
    return head :forbidden if current_user.blocked?

    @comment = @article.comments.build(params.expect(comment: [ :body ]).merge(user: current_user))
    if @comment.save
      redirect_to article_path(@article, anchor: helpers.dom_id(@comment)), status: :see_other
    else
      load_article_page
      render :show, status: :unprocessable_content
    end
  end

  private

  def load_article
    @article = Article.publicly_visible.find(params[:id])
  end

  def load_article_page
    @save = current_user.saves.find_by(saveable: @article)
    @article_likes = @article.article_likes.count
    @article_liked = current_user.article_likes.exists?(article: @article)
    @comments = @article.comments.includes(user: :profile).order(:id)
    reactions = CommentReaction.where(comment_id: @article.comments.select(:id))
    @reaction_counts = reactions.group(:comment_id, :kind).count
    @my_reactions = reactions.where(user: current_user).pluck(:comment_id, :kind).to_h
    @related_articles = if @article.tag_list.any?
      Article.publicly_visible.where.not(id: @article.id).tagged_with(@article.tag_list, any: true)
        .includes(:tags).order(published_at: :desc, id: :desc).limit(3)
    else
      Article.none
    end
  end
end
