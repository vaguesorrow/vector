class ArticlesController < ApplicationController
  before_action :authenticate_user!
  before_action -> { response.headers["Cache-Control"] = "no-store" }

  def index
    visible = Article.publicly_visible
    @topics = ActsAsTaggableOn::Tag.for_context("tags")
      .where(taggings: { taggable_type: "Article", taggable_id: visible.select(:id) }).order(:name)
    @articles = visible.order(published_at: :desc, id: :desc)
    @active_topic = params[:tag] if params[:tag].is_a?(String) && params[:tag].present?
    @articles = @articles.tagged_with([ @active_topic ]) if @active_topic
  end

  def show
    @article = Article.publicly_visible.find(params[:id])
    @save = current_user.saves.find_by(saveable: @article)
  end
end
