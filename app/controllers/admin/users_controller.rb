module Admin
  class UsersController < BaseController
    def index
      @users = User.includes(:profile).order(:id)
    end
  end
end
