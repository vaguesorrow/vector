class SavesController < ApplicationController
  before_action :authenticate_user!
  before_action -> { response.headers["Cache-Control"] = "no-store" }

  def index
    @saves = current_user.saves.publicly_visible.preload(:saveable).order(id: :desc)
  end

  def create
    attributes = params.require(:save).permit(:saveable_type, :saveable_id)
    scope = case attributes[:saveable_type]
    when "Article" then Article.publicly_visible
    when "Post" then Post.visible
    else return head :unprocessable_content
    end

    material = scope.find(attributes[:saveable_id])
    current_user.saves.create_or_find_by!(saveable: material)
    redirect_to after_change_path(material), status: :see_other
  end

  def destroy
    save = current_user.saves.find(params[:id])
    material = save.saveable
    save.destroy!
    redirect_to after_change_path(material), status: :see_other
  end

  private

  def after_change_path(material)
    if params[:return_to_material] == "1" || (params[:return_to_article] == "1" && material.is_a?(Article))
      return article_path(material) if material.is_a?(Article) && Article.publicly_visible.exists?(material.id)
      return post_path(material) if material.is_a?(Post) && material.visible?
    end

    saves_path
  end
end
