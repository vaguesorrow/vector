require "test_helper"

class ClubInvitationsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "invitation request, admin delivery, registration and saving an article" do
    article = create_article
    admin = article.user
    assert_no_difference "NewsletterSubscriber.count" do
      assert_difference "ClubInvitationRequest.count", 1 do
        post invitation_requests_path, params: { email: " NewMember@example.test ", consent: "1" }
      end
    end

    invitation = ClubInvitationRequest.find_by!(email: "newmember@example.test")
    post deliver_admin_invitation_request_path(invitation)
    assert_redirected_to new_user_session_path

    sign_in admin
    get admin_invitation_requests_path
    assert_select "td", "newmember@example.test"
    assert_difference -> { ActionMailer::Base.deliveries.size }, 1 do
      post deliver_admin_invitation_request_path(invitation)
    end
    mail = ActionMailer::Base.deliveries.last
    url = URI.parse(mail.body.decoded.lines.find { |line| line.start_with?("http") }.strip)
    token = URI.decode_www_form(url.query).to_h.fetch("invitation_token")
    assert_equal [ invitation.email ], mail.to
    assert_not_equal token, invitation.reload.token_digest
    sign_out admin

    get url.request_uri
    assert_response :success
    assert_select "input[name='user[email]'][readonly][value=?]", invitation.email
    assert_select "input[name='user[display_name]'][required]"
    details = { email: "different@example.test", role: "admin", password: "password123", password_confirmation: "password123" }
    assert_no_difference "User.count" do
      post user_registration_path, params: { invitation_token: token, user: details }
    end
    assert_response :unprocessable_content
    assert_nil invitation.reload.accepted_at

    assert_difference "User.count", 1 do
      post user_registration_path, params: { invitation_token: token, user: details.merge(display_name: "Читатель") }
    end
    member = User.find_by!(email: invitation.email)
    assert member.reader?
    assert_equal "Читатель", member.profile.display_name
    assert invitation.reload.accepted_at?

    get article_path(article)
    assert_response :success
    assert_select "meta[name=turbo-cache-control][content=no-cache]"
    assert_select "button", "сохранить"
    post saves_path, params: { save: { saveable_type: "Article", saveable_id: article.id }, return_to_article: "1" }
    assert_redirected_to article_path(article)
    get article_path(article)
    assert_select "button", "убрать из сохранённого"
    get saves_path
    assert_select "a[href=?] h2", article_path(article), text: article.title
    delete save_path(member.saves.sole), params: { return_to_article: "1" }
    assert_redirected_to article_path(article)
    get article_path(article)
    assert_select "button", "сохранить"
    get saves_path
    assert_select "a[href=?]", article_path(article), count: 0

    sign_out member
    assert_no_difference "User.count" do
      post user_registration_path, params: { invitation_token: token, user: details.merge(display_name: "Повтор") }
    end
    assert_redirected_to root_path(anchor: "home-subscribe")
  end

  test "mailing consent, invitation expiry and admin access are separate" do
    assert_difference "NewsletterSubscriber.count", 1 do
      post invitation_requests_path, params: { email: "invite@example.test", consent: "1", marketing_consent: "1" }
    end
    request = ClubInvitationRequest.find_by!(email: "invite@example.test")
    assert NewsletterSubscriber.active.exists?(email: request.email)
    post invitation_requests_path, params: { email: request.email, consent: "1" }
    assert NewsletterSubscriber.active.exists?(email: request.email)
    reader = User.create!(email: "reader@example.test", display_name: "Читатель", password: "password123")
    sign_in reader
    post deliver_admin_invitation_request_path(request)
    assert_response :forbidden
    sign_out reader
    request.update!(token_digest: Digest::SHA256.hexdigest("expired"), expires_at: 1.minute.ago)
    get new_user_registration_path(invitation_token: "expired")
    assert_redirected_to root_path(anchor: "home-subscribe")
  end

  private

  def create_article
    admin = User.create!(email: "club-admin@example.test", display_name: "Админ", password: "password123", role: :admin)
    admin.articles.create!(title: "Статья клуба", body: "Текст статьи", published: true, published_at: Time.current)
  end
end
