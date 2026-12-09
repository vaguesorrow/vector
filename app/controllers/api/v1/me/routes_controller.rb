module Api
  module V1
    module Me
      class RoutesController < BaseController
        def create
          option = AdmissionOption.find(params.require(:admission_option_id))
          route = option.save_route_for(current_user)
          if route.persisted?
            render json: { id: route.id }, status: route.previously_new_record? ? :created : :ok
          else
            render json: { errors: route.errors.full_messages }, status: :unprocessable_content
          end
        end

        def index
          @routes = current_user.admission_routes.order(:id).includes(
            :admission_checklist_completions,
            admission_option: [ :admission_method, { program: :university, admission_steps: :admission_checklist_items } ]
          )
          render :index, formats: :json
        end
      end
    end
  end
end
