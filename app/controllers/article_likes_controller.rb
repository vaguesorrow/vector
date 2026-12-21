class ArticleLikesController < ApplicationController
  before_action :authenticate_user!
  before_action :load_article

  def create
    return head :forbidden if current_user.blocked?

    ArticleLike.insert({ article_id: @article.id, user_id: current_user.id }, unique_by: %i[user_id article_id])
    redirect_to article_path(@article, anchor: "article-actions"), status: :see_other
  end

  def destroy
    current_user.article_likes.where(article: @article).delete_all
    redirect_to article_path(@article, anchor: "article-actions"), status: :see_other
  end

  private

  def load_article
    @article = Article.publicly_visible.find(params[:article_id])
  end
end
