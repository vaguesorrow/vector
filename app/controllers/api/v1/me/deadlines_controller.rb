module Api
  module V1
    module Me
      class DeadlinesController < BaseController
        def index
          @steps = AdmissionStep.joins(admission_option: :admission_routes)
            .merge(current_user.admission_routes)
            .where(due_on: Date.current..)
            .order(:due_on, :id)
            .select("admission_steps.*, admission_routes.id AS route_id")
            .preload(admission_option: { program: :university })
          render :index, formats: :json
        end
      end
    end
  end
end
