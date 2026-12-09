require "application_system_test_case"

class SavedAdmissionRouteSystemTest < ApplicationSystemTestCase
  test "a saved route can be opened from the profile and a checked item survives reload" do
    user = User.create!(email: "saved-route-system@example.test", display_name: "Читатель", password: "password123")
    university = University.create!(name: "Университет", admissions_url: "https://example.test")
    program = university.programs.create!(name: "Информатика")
    method = AdmissionMethod.create!(name: "Вступительные")
    option = program.admission_options.create!(admission_method: method, admission_year: 2027)
    step = option.admission_steps.create!(name: "Подача документов", instruction: "Соберите документы",
      source_url: "https://example.test/admissions", verified_on: Date.current, due_on: 1.week.from_now.to_date, position: 0)
    item = step.admission_checklist_items.create!(body: "Подготовить документы", position: 0)
    route = user.admission_routes.create!(admission_option: option)

    sign_in_through_browser(user)
    visit profile_path
    within "#saved-routes" do
      click_link "Университет · Информатика", href: admission_route_path(route)
    end

    assert_unchecked_field item.body
    check item.body
    assert_current_path admission_route_path(route, step_id: step.id)
    refresh
    assert_checked_field item.body
  end
end
