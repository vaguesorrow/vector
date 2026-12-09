module Admin
  class UserBlocksController < BaseController
    before_action :load_user

    def create
      if @user.update(blocked_at: Time.current, block_reason: params.permit(:block_reason)[:block_reason].to_s.strip)
        redirect_to admin_users_path, notice: "аккаунт заблокирован.", status: :see_other
      else
        redirect_to admin_users_path, alert: @user.errors.full_messages.to_sentence, status: :see_other
      end
    end

    def destroy
      @user.update!(blocked_at: nil, block_reason: nil)
      redirect_to admin_users_path, notice: "аккаунт разблокирован.", status: :see_other
    end

    private

    def load_user
      @user = User.find(params[:user_id])
    end
  end
end
