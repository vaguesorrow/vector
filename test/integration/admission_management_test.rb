require "test_helper"

class AdmissionManagementTest < ActionDispatch::IntegrationTest
  test "admin creates a variant and changes its deadline without losing saved progress" do
    travel_to Time.zone.local(2027, 6, 15, 12)
    admin = user_session("admission-admin", role: :admin)
    reader = user_session("admission-reader")
    another = user_session("admission-another")

    admin.get admin_admission_options_path
    admin.assert_response :success
    [ new_admin_university_path, new_admin_program_path, new_admin_admission_method_path ].each do |path|
      admin.get path
      admin.assert_response :success
      admin.assert_select "form"
    end

    admin.post admin_universities_path, params: { university: { name: "Университет", admissions_url: "https://example.test" } }
    admin.assert_response :see_other
    university = University.find_by!(name: "Университет")
    admin.post admin_programs_path, params: { program: { university_id: university.id, name: "Информатика", code: "09.03.03" } }
    admin.assert_response :see_other
    program = university.programs.sole
    admin.post admin_admission_methods_path, params: { admission_method: { name: "Олимпиада" } }
    admin.assert_response :see_other
    method = AdmissionMethod.find_by!(name: "Олимпиада")

    admin.get new_admin_admission_option_path
    admin.assert_response :success
    admin.assert_select "option[data-university-id='#{university.id}'][value='#{program.id}']"

    attributes = { university_id: university.id, program_id: program.id, admission_method_id: method.id, admission_year: 2027,
      conditions: "Бюджет", admission_steps_attributes: { "12345678901" => {
        name: "Подача заявления", instruction: "Подать заявление", position: 0, opens_on: "2027-06-01", due_on: "2027-07-01",
        source_url: "https://example.test", verified_on: "2027-06-01",
        admission_checklist_items_attributes: { "12345678902" => { body: "Подготовить документы", position: 0 } }
      } } }
    assert_no_difference "AdmissionOption.count" do
      admin.post admin_admission_options_path, params: { admission_option: attributes.merge(university_id: university.id + 100) }
      admin.assert_response :unprocessable_content
    end
    admin.post admin_admission_options_path, params: { admission_option: attributes }
    admin.assert_response :see_other
    option = program.admission_options.sole
    step = option.admission_steps.sole

    admin.get edit_admin_admission_option_path(option)
    admin.assert_response :success
    admin.assert_select "input[value='2027-07-01']"
    reader.get api_v1_me_admission_options_path
    assert_includes reader.response.parsed_body.pluck("id"), option.id
    reader.post api_v1_me_routes_path, params: { admission_option_id: option.id }
    reader.assert_response :created
    route = AdmissionRoute.find(reader.response.parsed_body.fetch("id"))
    route.admission_checklist_completions.create!(admission_checklist_item: step.admission_checklist_items.sole)

    other_university = University.create!(name: "Другой вуз", admissions_url: "https://example.test")
    other_program = other_university.programs.create!(name: "Дизайн")
    other_method = AdmissionMethod.create!(name: "Экзамен")
    identity_changes = [
      { university_id: other_university.id, program_id: other_program.id },
      { admission_method_id: other_method.id }, { admission_year: 2028 }, { conditions: "Платное" }
    ]
    identity_changes.each do |changes|
      admin.patch admin_admission_option_path(option), params: { admission_option: changes }
      admin.assert_response :unprocessable_content
      admin.assert_select "[role=alert]", text: /вариант уже сохранён/
    end
    assert_not program.update(university: other_university)
    assert_equal [ program.id, method.id, 2027, "Бюджет" ],
      option.reload.attributes.values_at("program_id", "admission_method_id", "admission_year", "conditions")
    assert_difference "AdmissionOption.count", 1 do
      admin.post admin_admission_options_path, params: { admission_option: attributes.merge(
        university_id: other_university.id, program_id: other_program.id, admission_method_id: other_method.id,
        admission_year: 2028, conditions: "Платное") }
      admin.assert_response :see_other
    end

    admin.patch admin_admission_option_path(option), params: { admission_option: {
      admission_steps_attributes: { "0" => { id: step.id, due_on: "2027-07-15" } }
    } }
    admin.assert_response :see_other
    reader.get api_v1_me_deadlines_path
    reader.assert_response :success
    assert_equal [ "2027-07-15" ], reader.response.parsed_body.pluck("due_on")
    reader.get api_v1_me_routes_path
    assert_equal true, reader.response.parsed_body.dig(0, "steps", 0, "checklist_items", 0, "completed")

    admin.patch admin_admission_option_path(option), params: { admission_option: {
      admission_steps_attributes: { "0" => { id: step.id, _destroy: "1" } }
    } }
    admin.assert_response :unprocessable_content
    assert AdmissionStep.exists?(step.id)

    reader.patch archive_admin_admission_option_path(option)
    reader.assert_response :forbidden
    admin.patch archive_admin_admission_option_path(option)
    admin.assert_response :see_other
    reader.get api_v1_me_admission_options_path
    assert_not_includes reader.response.parsed_body.pluck("id"), option.id
    another.post api_v1_me_routes_path, params: { admission_option_id: option.id }
    another.assert_response :unprocessable_content
    reader.get api_v1_me_deadlines_path
    assert_equal [ "2027-07-15" ], reader.response.parsed_body.pluck("due_on")
    assert_equal 1, route.admission_checklist_completions.count
  end

  private

  def user_session(name, role: :reader)
    user = User.create!(email: "#{name}@example.test", password: "password123", display_name: name, role: role)
    open_session.tap do |session|
      session.post user_session_path, params: { user: { email: user.email, password: "password123" } }
      session.assert_response :redirect
    end
  end
end
