module Api
  module V1
    module Me
      class BaseController < ApplicationController
        before_action :require_user

        private

        def require_user
          response.headers["Cache-Control"] = "no-store"
          render json: { error: "unauthenticated" }, status: :unauthorized unless current_user
        end
      end
    end
  end
end
