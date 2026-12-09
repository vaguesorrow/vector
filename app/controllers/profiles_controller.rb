class ProfilesController < ApplicationController
  before_action :authenticate_user!
  before_action :load_profile

  def show
    @routes = current_user.admission_routes.order(:id).includes(
      :admission_checklist_completions,
      admission_option: [ :admission_method, { program: :university, admission_steps: :admission_checklist_items } ]
    )
    @saved_materials = current_user.saves.publicly_visible.order(id: :desc).limit(3).preload(:saveable).map(&:saveable).compact
    @posts = current_user.posts.visible.order(id: :desc)
  end

  def edit
  end

  def update
    if @profile.update(params.require(:profile).permit(:display_name, :audience_stage, :bio, :avatar_url))
      redirect_to profile_path, flash: { profile_notice: "настройки профиля сохранены." }, status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def load_profile
    response.headers["Cache-Control"] = "no-store"
    @profile = current_user.profile
  end
end
