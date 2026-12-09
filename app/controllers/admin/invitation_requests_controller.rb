module Admin
  class InvitationRequestsController < BaseController
    def index
      @invitation_requests = ClubInvitationRequest.order(created_at: :desc)
    end

    def deliver
      ClubInvitationRequest.find(params[:id]).send_invitation!
      redirect_to admin_invitation_requests_path, notice: "приглашение отправлено.", status: :see_other
    rescue ActiveRecord::RecordInvalid => error
      redirect_to admin_invitation_requests_path, alert: error.record.errors.full_messages.to_sentence, status: :see_other
    rescue ClubInvitationMailer::ConfigurationError, Net::SMTPError, IOError, SystemCallError, SocketError, Timeout::Error
      redirect_to admin_invitation_requests_path, alert: "не удалось отправить письмо. Проверьте почтовые настройки.",
        status: :see_other
    end
  end
end
