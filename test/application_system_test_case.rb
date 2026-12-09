require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 390, 844 ] do |options|
    options.binary = ENV.fetch("CHROME_BIN") if ENV["CHROME_BIN"].present?
  end

  private

  def sign_in_through_browser(user)
    visit new_user_session_path
    fill_in "электронная почта", with: user.email
    fill_in "пароль", with: "password123", exact: true
    click_button "войти", exact: true
  end
end
