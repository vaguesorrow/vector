require "test_helper"

class RegistrationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "sign in renders its form and directs guests to request an invitation" do
    get new_user_session_path
    assert_response :success
    assert_select "body.public-page--auth"
    assert_select "h1", "вход в аккаунт"
    assert_select "header.site-header a.site-header__logo[href=?]", root_path
    assert_select ".site-header__menu a[href=?]", new_user_session_path, text: "статьи"
    assert_select "button.auth-submit[type=submit]", "войти"
    assert_select "a[href=?]", new_user_password_path, "забыли пароль?"
    assert_select "form[action='#{user_session_path}'] input[autocomplete='current-password']"
    assert_select "a[href=?]", root_path(anchor: "home-subscribe"), text: "запросить приглашение"
  end

  test "invalid sign in displays feedback in the styled form" do
    post user_session_path, params: { user: { email: "unknown@example.test", password: "incorrect" } }
    assert_response :unprocessable_content
    assert_select ".auth-message[role=alert]"
  end

  test "registration requires an invitation" do
    get new_user_registration_path
    assert_redirected_to root_path(anchor: "home-subscribe")
    assert_no_difference "User.count" do
      post user_registration_path, params: { user: { email: "registration@example.test", password: "password123", display_name: "Имя" } }
    end
    assert_redirected_to root_path(anchor: "home-subscribe")
  end

  test "deleting an account without blockers signs the member out" do
    user = create_member
    sign_in user
    assert_difference "User.count", -1 do
      delete user_registration_path
    end
    assert_redirected_to root_path
    assert_equal "аккаунт удалён.", flash[:notice]
    get profile_path
    assert_redirected_to new_user_session_path
  end

  test "deletion blocked by a published post keeps the session and explains why" do
    user = create_member
    user.posts.create!(body: "Публичный пост")
    sign_in user

    assert_no_difference [ "User.count", "Post.count" ] do
      delete user_registration_path
    end

    assert_redirected_to edit_profile_path
    assert_nil flash[:notice]
    follow_redirect!
    assert_response :success
    assert_select "[role=alert]", text: /с ним связаны посты/
    get profile_path
    assert_response :success
  end

  private

  def create_member
    User.create!(email: "member@example.test", display_name: "Участник", password: "password123")
  end
end
