module Admin
  class AdmissionOptionsController < BaseController
    before_action :load_option, only: %i[edit update archive]
    before_action :load_catalog, only: %i[new create edit update]

    def index
      @options = AdmissionOption.includes(:admission_method, program: :university).order(id: :desc)
    end

    def new
      @option = AdmissionOption.new
      @option.admission_steps.build(position: 0).admission_checklist_items.build(position: 0)
      render :form
    end

    def create
      @option = AdmissionOption.new
      persist_option
    end

    def edit
      @university_id = @option.program.university_id
      render :form
    end

    def update
      persist_option
    end

    def archive
      @option.with_lock { @option.update!(archived_at: Time.current) unless @option.archived_at? }
      redirect_to admin_admission_options_path, notice: "вариант архивирован.", status: :see_other
    end

    private

    def load_option
      @option = AdmissionOption.find(params[:id])
    end

    def load_catalog
      @universities = University.order(:name).includes(:programs)
      @methods = AdmissionMethod.order(:name)
    end

    def persist_option
      attributes = params.require(:admission_option).permit(:university_id, :program_id, :admission_method_id,
        :admission_year, :conditions, admission_steps_attributes: [ :id, :name, :instruction, :position,
          :opens_on, :due_on, :source_url, :verified_on, :_destroy,
          admission_checklist_items_attributes: [ :id, :body, :position, :_destroy ] ])
      @university_id = attributes.delete(:university_id) || @option.program&.university_id
      @option.assign_attributes(attributes)
      if @option.program && @option.program.university_id.to_s != @university_id.to_s
        @option.errors.add(:program, "должна относиться к выбранному вузу")
      elsif @option.save
        return redirect_to edit_admin_admission_option_path(@option), notice: "вариант сохранён.", status: :see_other
      end

      render :form, status: :unprocessable_content
    rescue ActiveRecord::RecordNotDestroyed => error
      @option.errors.add(:base, error.record.errors.full_messages.to_sentence)
      render :form, status: :unprocessable_content
    end
  end
end
