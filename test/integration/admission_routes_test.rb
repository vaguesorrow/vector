require "test_helper"

class AdmissionRoutesTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.zone.local(2027, 7, 10, 12)
    @account = User.create!(email: "admission-reader@example.test", display_name: "Абитуриент",
      password: "admission-test-password")
    university = University.create!(name: "Институт", admissions_url: "https://example.test")
    program = university.programs.create!(name: "Информатика")
    ege = create_route(program, "По ЕГЭ", "Бюджет")
    application = create_step(ege, "Подать заявление", 0, Date.new(2027, 7, 25))
    create_step(ege, "Проверить статус заявления", 1, nil)
    item = application.admission_checklist_items.create!(body: "Подготовить аттестат", position: 0)
    application.admission_checklist_items.create!(body: "Проверить результаты ЕГЭ", position: 1)
    ege.admission_checklist_completions.create!(admission_checklist_item: item)
    exam = create_route(program, "По вступительным испытаниям вуза", "Платное")
    create_step(exam, "Записаться на испытания", 0, Date.new(2027, 7, 10))
  end

  test "guests receive JSON 401 and another account receives empty lists" do
    urls = [ api_v1_me_routes_path, api_v1_me_deadlines_path ]
    urls.each do |url|
      get url, headers: { "Accept" => "text/html" }
      assert_response :unauthorized
      assert_equal "application/json", response.media_type
      assert_equal({ "error" => "unauthenticated" }, response.parsed_body)
    end

    other = User.create!(email: "admission-other@example.test", display_name: "Другой абитуриент",
      password: "admission-other-password")
    log_in(other, "admission-other-password")
    urls.each do |url|
      get url
      assert_response :success
      assert_equal [], response.parsed_body
    end
  end

  test "demo account receives ordered steps and upcoming deadlines and keeps progress on date updates" do
    log_in(@account, "admission-test-password")
    route = @account.admission_routes.joins(admission_option: :admission_method)
      .find_by!(admission_methods: { name: "По ЕГЭ" })

    get api_v1_me_routes_path
    assert_response :success
    assert_equal 2, response.parsed_body.size
    payload = response.parsed_body.find { |entry| entry.fetch("id") == route.id }
    assert_equal "По ЕГЭ", payload.dig("admission_method", "name")
    assert_equal 2027, payload.fetch("admission_year")
    assert_equal "Бюджет", payload.fetch("conditions")
    assert_equal [ 0, 1 ], payload.fetch("steps").pluck("position")
    assert_nil payload.fetch("steps").last.fetch("due_on")
    first_step = payload.fetch("steps").first
    assert_equal [ 0, 1 ], first_step.fetch("checklist_items").pluck("position")
    assert_equal [ true, false ], first_step.fetch("checklist_items").pluck("completed")

    get api_v1_me_deadlines_path
    assert_response :success
    assert_equal %w[2027-07-10 2027-07-25], response.parsed_body.pluck("due_on")
    assert_equal route.id, response.parsed_body.last.fetch("route_id")

    other = User.create!(email: "admission-shared@example.test", display_name: "Другой абитуриент",
      password: "admission-shared-password")
    other_route = other.admission_routes.create!(admission_option: route.admission_option)
    other_session = open_session
    other_session.post user_session_path, params: { user: { email: other.email, password: "admission-shared-password" } }
    other_session.assert_response :redirect

    route.admission_option.admission_steps.first.update!(due_on: Date.new(2027, 7, 9))
    get api_v1_me_deadlines_path
    assert_response :success
    assert_equal %w[2027-07-10], response.parsed_body.pluck("due_on")

    get api_v1_me_routes_path
    assert_response :success
    updated_step = response.parsed_body.find { |entry| entry.fetch("id") == route.id }.fetch("steps").first
    assert_equal "2027-07-09", updated_step.fetch("due_on")
    assert_equal first_step.fetch("checklist_items"), updated_step.fetch("checklist_items")

    other_session.get api_v1_me_routes_path
    other_session.assert_response :success
    assert_equal [ other_route.id ], other_session.response.parsed_body.pluck("id")
    other_step = other_session.response.parsed_body.first.fetch("steps").first
    assert_equal "2027-07-09", other_step.fetch("due_on")
    assert_equal [ false, false ], other_step.fetch("checklist_items").pluck("completed")

    other_session.get api_v1_me_deadlines_path
    other_session.assert_response :success
    assert_equal [], other_session.response.parsed_body
  end

  test "models reject duplicates, unrelated checklist items and inverted dates" do
    route, other_route = @account.admission_routes.order(:id).to_a
    duplicate = @account.admission_routes.build(admission_option: route.admission_option)
    assert_not duplicate.valid?
    assert duplicate.errors.added?(:admission_option_id, :taken, value: route.admission_option_id)

    item = route.admission_option.admission_steps.first.admission_checklist_items.first
    assert_not route.admission_checklist_completions.build(admission_checklist_item: item).valid?
    assert_not other_route.admission_checklist_completions.build(admission_checklist_item: item).valid?

    step = route.admission_option.admission_steps.first
    step.due_on = step.opens_on - 1.day
    assert_not step.valid?
    assert step.errors[:due_on].any?
  end

  private

  def create_route(program, method_name, conditions)
    method = AdmissionMethod.create!(name: method_name)
    option = program.admission_options.create!(admission_method: method, admission_year: 2027, conditions: conditions)
    @account.admission_routes.create!(admission_option: option)
  end

  def create_step(route, name, position, due_on)
    route.admission_option.admission_steps.create!(name: name, instruction: "Проверьте условия", position: position,
      opens_on: Date.new(2027, 6, 20), due_on: due_on, source_url: "https://example.test", verified_on: Date.current)
  end

  def log_in(account, password)
    post user_session_path, params: { user: { email: account.email, password: password } }
    assert_response :redirect
  end
end
