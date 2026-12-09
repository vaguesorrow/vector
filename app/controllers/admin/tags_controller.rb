module Admin
  class TagsController < BaseController
    before_action :load_tag, only: %i[edit update destroy]

    def index
      @tags = ActsAsTaggableOn::Tag.order(:name)
    end

    def new
      @tag = ActsAsTaggableOn::Tag.new
      render :form
    end

    def create
      @tag = ActsAsTaggableOn::Tag.new
      save_tag
    end

    def edit
      render :form
    end

    def update
      save_tag
    end

    def destroy
      @tag.with_lock do
        @tag.delete unless @tag.taggings.exists?
      end
      if @tag.destroyed?
        redirect_to admin_tags_path, notice: "тема удалена.", status: :see_other
      else
        topic_in_use
      end
    rescue ActiveRecord::InvalidForeignKey
      topic_in_use
    end

    private

    def require_admin!
      head :forbidden unless current_user.admin? || current_user.editor?
    end

    def load_tag
      @tag = ActsAsTaggableOn::Tag.find(params[:id])
    end

    def save_tag
      name = params.require(:tag).permit(:name)[:name].to_s.strip
      if @tag.update(name: name)
        redirect_to admin_tags_path, notice: "тема сохранена.", status: :see_other
      else
        render :form, status: :unprocessable_content
      end
    rescue ActiveRecord::RecordNotUnique
      @tag.errors.add(:name, :taken)
      render :form, status: :unprocessable_content
    end

    def topic_in_use
      redirect_to admin_tags_path, alert: "тема назначена материалам.", status: :see_other
    end
  end
end
