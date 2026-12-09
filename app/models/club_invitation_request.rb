class ClubInvitationRequest < ApplicationRecord
  TOKEN_LIFETIME = 48.hours

  normalizes :email, with: ->(value) { value.strip.downcase }
  validates :email, :personal_data_consent_at, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :email, uniqueness: true

  scope :redeemable, -> { where(accepted_at: nil).where("expires_at > ?", Time.current) }

  def self.for_token(token)
    return if token.blank?

    redeemable.find_by(token_digest: Digest::SHA256.hexdigest(token))
  end

  def redeem(token)
    self.class.redeemable.where(id: id, token_digest: Digest::SHA256.hexdigest(token))
      .update_all(accepted_at: Time.current, updated_at: Time.current) == 1
  end

  def send_invitation!
    with_lock do
      if accepted_at? || User.exists?(email: email)
        errors.add(:base, "Для этого адреса уже есть аккаунт или использованное приглашение.")
        raise ActiveRecord::RecordInvalid, self
      end

      token = SecureRandom.urlsafe_base64(32)
      now = Time.current
      update!(token_digest: Digest::SHA256.hexdigest(token), sent_at: now, expires_at: now + TOKEN_LIFETIME)
      ClubInvitationMailer.invite(self, token).deliver_now
    end
  end
end
