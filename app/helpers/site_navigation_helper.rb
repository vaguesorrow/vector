module SiteNavigationHelper
  def site_home_path
    user_signed_in? ? about_path : root_path
  end

  def site_navigation_items
    items = [ [ "о нас", about_path, current_page?(about_path) ] ]

    if user_signed_in?
      items << [ "статьи", articles_path, controller_path == "articles" ]
      items << [ "профиль", profile_path, %w[profiles admission_routes saves].include?(controller_path) ]
      items << [ "администрирование", admin_root_path, false ] if current_user.admin?
    else
      items << [ "войти", new_user_session_path, controller_name == "sessions" ]
    end
    items
  end
end
