class SavesController < ApplicationController
  before_action :authenticate_user!
  before_action -> { response.headers["Cache-Control"] = "no-store" }

  def index
    @saves = current_user.saves.visible_articles.preload(:saveable).order(id: :desc)
  end

  def create
    attributes = params.require(:save).permit(:saveable_type, :saveable_id)
    return head :unprocessable_content unless attributes[:saveable_type] == "Article"

    article = Article.publicly_visible.find(attributes[:saveable_id])
    current_user.saves.create_or_find_by!(saveable: article)
    redirect_to after_change_path(article.id), status: :see_other
  end

  def destroy
    save = current_user.saves.visible_articles.find(params[:id])
    save.destroy!
    redirect_to after_change_path(save.saveable_id), status: :see_other
  end

  private

  def after_change_path(article_id)
    return article_path(article_id) if params[:return_to_article] == "1" || params[:return_to_material] == "1"

    saves_path
  end
end
