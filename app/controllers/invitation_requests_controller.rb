class InvitationRequestsController < ApplicationController
  def create
    unless params[:consent] == "1"
      return redirect_to root_path(anchor: "home-subscribe"), alert: "нужно согласие на обработку данных.", status: :see_other
    end

    values = params.permit(:email, :marketing_consent)
    ClubInvitationRequest.transaction do
      invitation = ClubInvitationRequest.find_or_initialize_by(email: values[:email])
      invitation.personal_data_consent_at ||= Time.current
      invitation.save!
      if values[:marketing_consent] == "1"
        NewsletterSubscriber.subscribe!(email: invitation.email, personal_data_consent: true, marketing_consent: true)
      end
    end

    redirect_to root_path(anchor: "home-subscribe"), notice: "заявка на приглашение отправлена.", status: :see_other
  rescue ActiveRecord::RecordInvalid
    redirect_to root_path(anchor: "home-subscribe"), alert: "не удалось отправить заявку. Проверьте адрес.", status: :see_other
  end
end
