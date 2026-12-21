require "test_helper"

class ProfileCredentialsTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "before@example.test", password: "password123", display_name: "Имя Фамилия")
    @taken = User.create!(email: "taken@example.test", password: "password123", display_name: "Другой пользователь")
    post user_session_path, params: { user: { email: @user.email, password: "password123" } }
    assert_response :redirect
  end

  test "email updates validate the current password and preserve the existing session" do
    get edit_profile_path
    assert_select "#profile-email-heading + form input[autocomplete=current-password]"
    assert_select "#profile-password-heading + form input[autocomplete=new-password]", count: 2

    [ nil, "wrong" ].each do |password|
      patch user_registration_path, params: { user: { email: "new@example.test", current_password: password } }
      assert_response :unprocessable_content
      assert_select "section[aria-labelledby=profile-email-heading] [role=alert]"
      assert_equal "before@example.test", @user.reload.email
    end
    put user_registration_path, params: { user: { email: @taken.email, current_password: "password123" } }
    assert_response :unprocessable_content
    assert_equal "before@example.test", @user.reload.email

    patch profile_path, params: { profile: { display_name: "Новое имя", email: "ignored@example.test", password: "ignored" } }
    assert_redirected_to profile_path
    assert_equal "Новое имя", @user.reload.display_name
    assert_equal "before@example.test", @user.email

    patch user_registration_path, params: { user: { email: "  AFTER@EXAMPLE.TEST ", current_password: "password123",
      id: @taken.id, role: "admin" } }
    assert_redirected_to edit_profile_path
    assert_equal "after@example.test", @user.reload.email
    assert @user.reader?
    assert_equal "taken@example.test", @taken.reload.email
    follow_redirect!
    assert_response :success
  end

  test "password updates require the current password and matching confirmation" do
    old_digest = @user.encrypted_password
    [
      { current_password: nil },
      { current_password: "wrong" },
      { password_confirmation: "different" },
      { password_confirmation: "" },
      { email: "mixed@example.test" }
    ].each do |changes|
      attributes = { current_password: "password123", password: "new-password", password_confirmation: "new-password" }
      patch user_registration_path, params: { user: attributes.merge(changes) }
      assert_response :unprocessable_content
      assert_select "input[type=password][value]", count: 0
      assert_equal old_digest, @user.reload.encrypted_password
      assert_equal "before@example.test", @user.email
    end

    patch user_registration_path, params: { user: { current_password: "password123",
      password: "new-password", password_confirmation: "new-password" } }
    assert_redirected_to edit_profile_path
    follow_redirect!
    assert_response :success
    delete destroy_user_session_path
    post user_session_path, params: { user: { email: @user.email, password: "new-password" } }
    assert_response :redirect
    get profile_path
    assert_response :success
    assert_not @user.reload.valid_password?("password123")
  end
end
