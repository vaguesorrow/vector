require "test_helper"

class ProfilesTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "admin and reader reach their own routes and saved materials from the same profile" do
    admin = create_user("profile-admin", :admin)
    reader = create_user("profile-reader", :reader)
    option = create_option

    [ admin, reader ].each do |user|
      route = user.admission_routes.create!(admission_option: option)
      article = user.articles.create!(title: "Статья #{user.display_name}", body: "Текст", published: true, published_at: Time.current)
      post = user.posts.create!(body: "Публикация #{user.display_name}")
      user.saves.create!(saveable: article)
      user.saves.create!(saveable: post)
      sign_in user

      get profile_path
      assert_response :success
      assert_select "h1", user.display_name
      assert_select "a.profile-route[href=?]", admission_route_path(route)
      assert_select "section[aria-labelledby=profile-saves-heading] a[href=?]", article_path(article)
      assert_select "section[aria-labelledby=profile-posts-heading]", count: 0
      assert_not_includes response.body, post.body
      assert_select ".profile-heading__actions a[href=?]", admin_root_path, count: 0
      assert_select ".site-header__nav--desktop a[href=?]", admin_root_path, count: user.admin? ? 1 : 0
      assert_select "a[href=?]", edit_profile_path

      get admission_route_path(route)
      assert_response :success
      get saves_path
      assert_response :success
      assert_select "a[href=?] h2", article_path(article), article.title
      get admin_root_path
      assert_response(user.admin? ? :success : :forbidden)
      sign_out user
    end

    get profile_path
    assert_redirected_to new_user_session_path
  end

  test "reader can edit their profile and add a route through the selector" do
    reader = create_user("profile-editor", :reader)
    another = create_user("other-profile", :reader)
    option = create_option
    sign_in reader

    get edit_profile_path
    assert_response :success
    patch profile_path, params: { profile: { display_name: "Новое имя", audience_stage: "first_year_student",
      bio: "О себе", user_id: another.id } }
    assert_redirected_to profile_path
    assert_equal "Новое имя", reader.profile.reload.display_name
    assert_equal "other-profile", another.profile.reload.display_name

    get profile_path
    assert_select "a[href=?]", new_admission_route_path
    get new_admission_route_path
    assert_response :success
    assert_select "select[name=university_id] option[value=?]", option.program.university_id.to_s
    assert_select "select[name=program_id][disabled] option", count: 1

    selection = { university_id: option.program.university_id, program_id: option.program_id,
      admission_method_id: option.admission_method_id, admission_option_id: option.id }
    assert_difference "AdmissionRoute.count", 1 do
      post admission_routes_path, params: selection
      assert_redirected_to admission_route_path(reader.admission_routes.sole)
    end
    follow_redirect!
    assert_select "a[href=?]", profile_path(anchor: "saved-routes")
    get profile_path
    assert_select "a.profile-route[href=?]", admission_route_path(reader.admission_routes.sole)

    assert_no_difference "AdmissionRoute.count" do
      post admission_routes_path, params: selection
      assert_redirected_to admission_route_path(reader.admission_routes.sole)
    end
  end

  test "profile categories preserve old options and do not grant staff access" do
    reader = create_user("profile-category", :reader)
    sign_in reader
    get edit_profile_path
    assert_select "#profile_audience_stage option", count: 6
    assert_select "#profile_audience_stage option[selected][value=applicant]", "абитуриент"

    { parent: "родитель", employee: "сотрудник", uncategorized: "без категории" }.each do |value, label|
      patch profile_path, params: { profile: { audience_stage: value, role: "admin" } }
      assert_redirected_to profile_path
      assert_equal value.to_s, reader.profile.reload.audience_stage
      follow_redirect!
      assert_select ".profile-heading__details > p", label
    end

    patch profile_path, params: { profile: { audience_stage: "employee" } }
    assert reader.reload.reader?
    get admin_root_path
    assert_response :forbidden
    get admin_tags_path
    assert_response :forbidden
  end

  test "two routes can be opened from the same profile and keep their own checklist" do
    reader = create_user("two-routes", :reader)
    first = create_option
    second = first.program.admission_options.create!(admission_method: first.admission_method, admission_year: 2028)
    sign_in reader

    saved = [ first, second ].map do |option|
      step = option.admission_steps.create!(name: "Подать заявление", instruction: "Проверьте документы",
        position: 0, source_url: "https://example.test/rules", verified_on: Date.current)
      item = step.admission_checklist_items.create!(body: "Подготовить аттестат", position: 0)
      selection = { university_id: option.program.university_id, program_id: option.program_id,
        admission_method_id: option.admission_method_id, admission_option_id: option.id }
      assert_difference "reader.admission_routes.count", 1 do
        post admission_routes_path, params: selection
      end
      route = reader.admission_routes.find_by!(admission_option: option)
      assert_redirected_to admission_route_path(route)
      assert_no_difference "reader.admission_routes.count" do
        post admission_routes_path, params: selection
        assert_redirected_to admission_route_path(route)
      end
      get profile_path
      assert_select "#saved-routes a[href=?]", new_admission_route_path, "добавить маршрут"
      [ route, step, item ]
    end
    first_route, first_step, first_item = saved.first
    patch checklist_admission_route_path(first_route, step_id: first_step.id, item_id: first_item.id), params: { completed: "1" }

    get profile_path
    links = css_select("#saved-routes a.profile-route").map { |link| link["href"] }
    assert_equal saved.map { |route,| admission_route_path(route) }, links
    links.each_with_index do |link, index|
      get link
      assert_select "input[type=checkbox][checked]", count: index.zero? ? 1 : 0
      assert_select "a.vector-back-link[href=?] > img + span", profile_path(anchor: "saved-routes"), "к моим маршрутам"
    end
  end

  test "selector scopes choices and returns the nearest upcoming deadline for each active option" do
    sign_in create_user("route-selector", :reader)
    option = create_option
    university = option.program.university
    empty_program = university.programs.create!(name: "Направление без вариантов")
    archived_method = AdmissionMethod.create!(name: "Архивный способ")
    option.program.admission_options.create!(admission_method: archived_method, admission_year: 2027, archived_at: Time.current)
    another = option.program.admission_options.create!(admission_method: option.admission_method, admission_year: 2028, conditions: "Платное")
    [ Date.current + 8, Date.current - 1, nil, Date.current + 3 ].each_with_index do |deadline, index|
      option.admission_steps.create!(name: "Этап #{index}", instruction: "Инструкция", due_on: deadline,
        source_url: "https://example.test", verified_on: Date.current, position: index)
    end

    get choices_admission_routes_path, params: { university_id: university.id }, as: :json
    assert_equal [ option.program_id, empty_program.id ], response.parsed_body.fetch("programs").pluck("id")
    get choices_admission_routes_path, params: { university_id: university.id, program_id: empty_program.id }, as: :json
    assert_empty response.parsed_body.fetch("methods")
    get choices_admission_routes_path, params: { university_id: university.id, program_id: option.program_id }, as: :json
    assert_equal [ option.admission_method_id ], response.parsed_body.fetch("methods").pluck("id")

    selection = { university_id: university.id, program_id: option.program_id, admission_method_id: option.admission_method_id }
    get choices_admission_routes_path, params: selection, as: :json
    assert_equal [ option.id, another.id ], response.parsed_body.fetch("options").pluck("id")
    assert_equal [ (Date.current + 3).iso8601, nil ], response.parsed_body.fetch("options").pluck("deadline")

    other_university = University.create!(name: "Другой вуз", admissions_url: "https://example.test/other")
    assert_no_difference "AdmissionRoute.count" do
      post admission_routes_path, params: selection.merge(university_id: other_university.id, admission_option_id: option.id)
      assert_response :not_found
      post admission_routes_path, params: selection.merge(admission_method_id: archived_method.id, admission_option_id: option.id)
      assert_response :not_found
      option.update!(archived_at: Time.current)
      post admission_routes_path, params: selection.merge(admission_option_id: option.id)
      assert_response :not_found
    end
  end

  private

  def create_user(name, role)
    User.create!(email: "#{name}@example.test", display_name: name, role: role, password: "local-test-pass")
  end

  def create_option
    university = University.create!(name: "Университет", admissions_url: "https://example.test")
    program = university.programs.create!(name: "Дизайн")
    method = AdmissionMethod.create!(name: "Вступительные")
    program.admission_options.create!(admission_method: method, admission_year: 2027)
  end
end
