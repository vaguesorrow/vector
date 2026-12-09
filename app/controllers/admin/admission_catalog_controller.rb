module Admin
  class AdmissionCatalogController < BaseController
    CATALOG = {
      "universities" => [ University, "добавить вуз", { name: "название", admissions_url: "ссылка на приёмную комиссию" } ],
      "programs" => [ Program, "добавить программу", { name: "название", code: "код направления" } ],
      "admission_methods" => [ AdmissionMethod, "добавить способ поступления", { name: "название" } ]
    }.freeze

    before_action :load_catalog

    def new
      @record = @model.new
      render :form
    end

    def create
      fields = @fields.keys
      fields += [ :university_id ] if @model == Program
      @record = @model.new(params.require(@model.model_name.param_key).permit(*fields))
      if @record.save
        redirect_to new_admin_admission_option_path, notice: "запись добавлена.", status: :see_other
      else
        render :form, status: :unprocessable_content
      end
    end

    private

    def load_catalog
      @model, @title, @fields = CATALOG.fetch(request.path_parameters.fetch(:catalog))
      @universities = University.order(:name) if @model == Program
    end
  end
end
