module SiteNavigationHelper
  def site_navigation_items
    items = [
      [ "главная", root_path, controller_path == "pages" && action_name == "index" ],
      [ "о проекте", about_path, current_page?(about_path) ],
      [ "статьи", user_signed_in? ? articles_path : new_user_session_path, controller_path == "articles" ],
      [ "посты", posts_path, %w[posts post_comments].include?(controller_path) ]
    ]

    if user_signed_in?
      items << [ "мой профиль", profile_path, %w[profiles admission_routes saves].include?(controller_path) ]
      items << [ "администрирование", admin_root_path, false ] if current_user.admin?
    else
      items << [ "войти", new_user_session_path, controller_name == "sessions" ]
    end
    items
  end
end
