module Users
  class RegistrationsController < Devise::RegistrationsController
    before_action :require_invitation, only: %i[new create]

    DELETION_BLOCKERS = {
      "articles" => "редакционные статьи", "posts" => "посты", "post_comments" => "комментарии к постам",
      "post_reports" => "жалобы", "legacy_category_subscriptions" => "подписки на старые категории"
    }.freeze

    def new
      build_resource(email: @invitation.email)
      set_minimum_password_length
      respond_with resource
    end

    def create
      build_resource(sign_up_params.merge(email: @invitation.email))
      redeemed = false

      User.transaction(requires_new: true) do
        redeemed = @invitation.redeem(@invitation_token)
        raise ActiveRecord::Rollback unless redeemed && resource.save
      end

      if resource.persisted?
        set_flash_message! :notice, :signed_up
        sign_up(resource_name, resource)
        redirect_to after_sign_up_path_for(resource), status: :see_other
      elsif redeemed
        clean_up_passwords resource
        set_minimum_password_length
        render :new, status: :unprocessable_content
      else
        invalid_invitation
      end
    end

    def destroy
      if resource.destroy
        Devise.sign_out_all_scopes ? sign_out : sign_out(resource_name)
        redirect_to after_sign_out_path_for(resource_name), notice: "аккаунт удалён.", status: :see_other
      else
        redirect_to edit_profile_path, alert: deletion_failure_message,
          status: :see_other
      end
    end

    private

    def deletion_failure_message
      blocked = DELETION_BLOCKERS.filter_map do |association, label|
        label if resource.public_send(association).exists?
      end
      return "аккаунт не удалён. Обратитесь к администратору." if blocked.empty?

      "аккаунт не удалён: с ним связаны #{blocked.join(', ')}. Обратитесь к администратору."
    end

    def require_invitation
      @invitation_token = params.permit(:invitation_token)[:invitation_token]
      @invitation = ClubInvitationRequest.for_token(@invitation_token)
      response.headers["Cache-Control"] = "no-store"
      response.headers["Referrer-Policy"] = "strict-origin"
      invalid_invitation unless @invitation
    end

    def invalid_invitation
      redirect_to root_path(anchor: "home-subscribe"), alert: "для регистрации нужна действующая ссылка-приглашение.",
        status: :see_other
    end
  end
end
