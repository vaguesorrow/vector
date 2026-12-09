class CatalogController < ApplicationController
  before_action :authenticate_user!
  before_action -> { response.headers["Cache-Control"] = "no-store" }

  def index
    @articles = Article.publicly_visible.includes(:tags).order(published_at: :desc, id: :desc)
    @posts = Post.visible.includes(:tags).order(id: :desc)
    return unless params[:tag].is_a?(String) && params[:tag].present?

    @articles = @articles.tagged_with([ params[:tag] ])
    @posts = @posts.tagged_with([ params[:tag] ])
  end
end
