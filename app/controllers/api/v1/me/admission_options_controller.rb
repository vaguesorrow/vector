module Api
  module V1
    module Me
      class AdmissionOptionsController < BaseController
        def index
          @options = AdmissionOption.available.order(:id).includes(:admission_method, program: :university)
          render :index, formats: :json
        end
      end
    end
  end
end
