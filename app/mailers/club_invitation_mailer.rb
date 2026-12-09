class ClubInvitationMailer < ActionMailer::Base
  class ConfigurationError < StandardError; end

  default from: -> { ENV.fetch("CLUB_MAIL_FROM", "club@vector.example") }

  def invite(invitation, token)
    if Rails.env.production? && (ENV["CLUB_MAIL_HOST"].blank? || ENV["CLUB_MAIL_FROM"].blank?)
      raise ConfigurationError
    end

    @registration_url = new_user_registration_url(invitation_token: token)
    mail(to: invitation.email, subject: "Приглашение в клуб «Вектор»")
  end
end
