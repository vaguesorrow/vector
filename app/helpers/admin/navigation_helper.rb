module Admin::NavigationHelper
  def admin_sections
    [
      [ "статьи", admin_articles_path, "articles", "тексты, обложки и публикация материалов" ],
      [ "темы", admin_tags_path, "tags", "общие теги для статей и постов" ],
      [ "тесты", admin_quizzes_path, "quizzes", "вопросы и варианты ответов" ],
      [ "варианты поступления", admin_admission_options_path, "admission_options", "программы, этапы, сроки и чек-листы" ],
      [ "жалобы", admin_post_reports_path, "post_reports", "рассмотрение жалоб на посты и комментарии" ],
      [ "пользователи", admin_users_path, "users", "аккаунты, роли и блокировки" ],
      [ "приглашения", admin_invitation_requests_path, "invitation_requests", "заявки на вступление в клуб" ],
      [ "подписчики", admin_subscribers_path, "subscribers", "заявки на рассылку" ]
    ]
  end
end
