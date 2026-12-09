require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "admin@example.test", password: "password123", display_name: "Admin", role: "admin")
    @topic = ActsAsTaggableOn::Tag.create!(name: "Documents")
  end

  test "admin pages and mutations require admin role" do
    get admin_root_path
    assert_redirected_to new_user_session_path
    %w[reader editor].each do |role|
      user = User.create!(email: "#{role}@example.test", password: "password123", display_name: role, role: role)
      sign_in user
      get admin_root_path
      assert_response :forbidden
      %w[articles quizzes].each do |resource|
        get "/admin/#{resource}"
        assert_response :forbidden
        post "/admin/#{resource}", params: {}
        assert_response :forbidden
        delete "/admin/#{resource}/1"
        assert_response :forbidden
      end
      get admin_tags_path
      assert_response(role == "editor" ? :success : :forbidden)
      if role == "reader"
        post admin_tags_path, params: { tag: { name: "Запрещённая тема" } }
        assert_response :forbidden
      end
      patch admin_quiz_path(1), params: {}
      assert_response :forbidden
      sign_out user
    end
  end

  test "admin can open content lists and forms" do
    sign_in @admin
    %w[articles tags quizzes].each do |resource|
      get "/admin/#{resource}"
      assert_response :success
      get "/admin/#{resource}/new"
      assert_response :success
    end
    get new_admin_quiz_path
    assert_select "fieldset[data-question]", minimum: 1
    assert_select 'input[name*="answer_options_attributes"][name$="[body]"]', minimum: 4
  end

  test "article CRUD and protection of assigned topics" do
    sign_in @admin
    post admin_articles_path, params: { article: { title: "Article", body: "Body", tag_list: [ @topic.name ], user_id: @admin.id } }
    article = Article.last
    assert_redirected_to edit_admin_article_path(article)
    assert_equal [ @topic.name ], article.tag_list
    patch admin_article_path(article), params: { article: { title: "Updated" } }
    assert_equal "Updated", article.reload.title
    delete admin_tag_path(@topic)
    assert_redirected_to admin_tags_path
    follow_redirect!
    assert_select "[role=alert]"
    assert ActsAsTaggableOn::Tag.exists?(@topic.id)
    delete admin_article_path(article)
    assert_not Article.exists?(article.id)
    delete admin_tag_path(@topic)
    assert_not ActsAsTaggableOn::Tag.exists?(@topic.id)
    post admin_tags_path, params: { tag: { name: "New" } }
    assert_redirected_to admin_tags_path
    assert ActsAsTaggableOn::Tag.exists?(name: "New")
  end

  test "article form offers a visual editor and preserves formatted content" do
    sign_in @admin
    get new_admin_article_path
    assert_response :success
    assert_select "[data-controller='rich-text']"
    assert_select "select.ql-header option[selected]", "p"
    assert_select "select.ql-header option", count: 4
    assert_select "select.ql-header option[value='2']", "h2"
    assert_select "select.ql-size, select.ql-font", count: 0
    assert_select "button.ql-bold[type='button']"

    post admin_articles_path, params: { article: { title: "Formatted", user_id: @admin.id,
      body_format: "html",
      body: '<h2>Заголовок</h2><p><strong>Текст</strong> <span style="font-family: fyl; font-size: 28px; color: red">цвет</span></p><ul><li>Пункт</li></ul>' } }
    article = Article.last
    assert_redirected_to edit_admin_article_path(article)
    assert_equal "html", article.body_format
    assert_includes article.body, "<h2>Заголовок</h2>"
    assert_includes article.body, "<strong>Текст</strong>"
    assert_includes article.body, "color:red"
    assert_no_match(/font-size|font-family/, article.body)
    assert_includes article.body, "<li>Пункт</li>"

    get edit_admin_article_path(article)
    assert_response :success
    assert_select "input[name='article[body_format]'][value='html']"
  end

  test "formatted article bodies remove unsafe HTML and reject empty formatting" do
    sign_in @admin
    post admin_articles_path, params: { article: { title: "Safe", user_id: @admin.id,
      body_format: "html",
      body: '<p onclick="alert(1)">Текст <a href="javascript:alert(1)">ссылка</a><img src=x onerror="alert(1)"></p>' } }
    assert_response :redirect
    assert_equal '<p>Текст <a>ссылка</a><img src="x"></p>', Article.last.body

    assert_no_difference "Article.count" do
      post admin_articles_path, params: { article: { title: "Empty", user_id: @admin.id,
        body_format: "html", body: "<p><br></p>" } }
    end
    assert_response :unprocessable_content
  end

  test "metadata updates preserve an illustrated legacy HTML article byte for byte" do
    sign_in @admin
    article = @admin.articles.create!(title: "Иллюстрация", body: "Текст")
    topic = ActsAsTaggableOn::Tag.create!(name: "Иллюстрации")
    original = '<p><a href="#раздел">к разделу</a></p><h2 id="раздел" style="font-family: fyl; font-size: 28px; color: red">Раздел</h2>' \
      '<figure><img src="/icon.svg" alt="Иллюстрация"><figcaption style="font-family: Arial">Подпись</figcaption></figure>'
    article.update_columns(body: original, body_format: "html")

    get edit_admin_article_path(article)
    submitted = css_select("textarea[name='article[body]']").sole.text.delete_prefix("\n")
    assert_no_match(/fyl|font-size/, submitted)
    assert_includes submitted, "color:red"
    assert_includes submitted, "font-family:Arial"
    patch admin_article_path(article), params: { publication_action: "publish", article: {
      title: "Обновлённый заголовок", body: submitted, body_format: "html",
      tag_list: [ topic.name ], show_in_miniapp: "1"
    } }
    assert_redirected_to edit_admin_article_path(article)
    assert_equal original, article.reload.body
    assert_equal [ topic.name ], article.tag_list
    get article_path(article)
    assert_select ".article-page__body h2[id='раздел']", "Раздел"
    assert_select ".article-page__body a[href='#раздел']", "к разделу"
    assert_select ".article-page__body img[src='/icon.svg'][alt='Иллюстрация']"

    get api_v1_miniapp_article_path(article)
    assert_equal article_path(article), response.parsed_body.fetch("source_path")
    body = Nokogiri::HTML5.fragment(response.parsed_body.fetch("body"))
    assert_equal "раздел", body.at_css("h2")["id"]
    assert_equal "#раздел", body.at_css("a")["href"]
    assert_equal "/icon.svg", body.at_css("img")["src"]
  end

  test "editing legacy article metadata preserves its Markdown" do
    sign_in @admin
    article = Article.create!(title: "Legacy", user: @admin, body: "## Заголовок\n\n**Текст**")
    patch admin_article_path(article), params: { article: { title: "Updated", body: article.body, body_format: "markdown" } }
    assert_response :redirect
    assert_equal "markdown", article.reload.body_format
    assert_equal "## Заголовок\n\n**Текст**", article.body
  end

  test "quiz nested creation editing adding questions removing questions and deletion" do
    sign_in @admin
    post admin_quizzes_path, params: { quiz: quiz_params }
    quiz = Quiz.last
    assert_redirected_to edit_admin_quiz_path(quiz)
    assert_equal 1, quiz.quiz_questions.count
    question = quiz.quiz_questions.sole
    assert_equal 4, question.answer_options.count
    assert_equal 1, question.answer_options.where(correct: true).count
    get edit_admin_quiz_path(quiz)
    assert_response :success
    patch admin_quiz_path(quiz), params: { quiz: { title: "Updated", quiz_questions_attributes: {
      "0" => { id: question.id, body: "Edited", answer_options_attributes: question.answer_options.order(:position).each_with_index.to_h { |option, i| [ i.to_s, { id: option.id, body: "Edited #{i}", correct: i == 2 } ] } },
      "1" => question_params(1)
    } } }
    assert_response :see_other
    assert_equal "Edited", question.reload.body
    assert_equal 2, quiz.quiz_questions.count
    assert_equal 2, question.answer_options.find_by!(correct: true).position
    added = quiz.quiz_questions.order(:position).last
    patch admin_quiz_path(quiz), params: { quiz: { quiz_questions_attributes: { "0" => { id: added.id, _destroy: "1" } } } }
    assert_response :see_other
    assert_not QuizQuestion.exists?(added.id)
    delete admin_quiz_path(quiz)
    assert_not Quiz.exists?(quiz.id)
    assert_not QuizQuestion.exists?(question.id)
    assert_equal 0, AnswerOption.count
  end

  test "invalid question options roll back entire quiz" do
    sign_in @admin
    [ 3, 5 ].each do |count|
      attributes = quiz_params
      attributes[:quiz_questions_attributes]["0"][:answer_options_attributes] = count.times.to_h { |i| [ i.to_s, { body: "Answer", position: i, correct: i.zero? } ] }
      assert_no_difference [ "Quiz.count", "QuizQuestion.count", "AnswerOption.count" ] do
        post admin_quizzes_path, params: { quiz: attributes }
      end
      assert_response :unprocessable_content
    end
    attributes = quiz_params
    attributes[:quiz_questions_attributes]["0"][:answer_options_attributes]["1"][:correct] = true
    post admin_quizzes_path, params: { quiz: attributes }
    assert_response :unprocessable_content
    assert_equal 0, Quiz.count
  end

  test "attempts protect structure answers and quiz deletion" do
    sign_in @admin
    post admin_quizzes_path, params: { quiz: quiz_params }
    quiz = Quiz.last
    QuizProgress.start!(quiz: quiz, user: @admin)
    question = quiz.quiz_questions.sole
    option = question.answer_options.first
    patch admin_quiz_path(quiz), params: { quiz: { quiz_questions_attributes: { "0" => { id: question.id,
      answer_options_attributes: { "0" => { id: option.id, correct: false } } } } } }
    assert_response :unprocessable_content
    assert option.reload.correct?
    delete admin_quiz_path(quiz)
    assert Quiz.exists?(quiz.id)
    assert QuizQuestion.exists?(question.id)
  end

  private

  def question_params(position)
    { body: "Question #{position}", position: position, answer_options_attributes:
      4.times.to_h { |i| [ i.to_s, { body: "Answer #{i}", position: i, correct: i.zero? } ] } }
  end

  def quiz_params
    { title: "Quiz", published: "1", quiz_questions_attributes: { "0" => question_params(0) } }
  end
end
