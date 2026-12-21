require "test_helper"

class SavedAdmissionRoutesTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @reader = User.create!(email: "route-owner@example.test", password: "password123", display_name: "Абитуриент")
    university = University.create!(name: "Институт Северной долины", admissions_url: "https://example.test")
    program = university.programs.create!(name: "Информатика")
    method = AdmissionMethod.create!(name: "По ЕГЭ")
    @option = program.admission_options.create!(admission_method: method, admission_year: 2027, conditions: "Бюджет")
    @route = @reader.admission_routes.create!(admission_option: @option)
    @second_step = create_step("Подтвердить зачисление", 1)
    @first_step = create_step("Подать заявление", 0, Date.new(2027, 7, 15))
    @item = @second_step.admission_checklist_items.create!(body: "Проверить статус", position: 0)
  end

  test "profile links to the ordered route and checkbox edits persist on the selected step" do
    get profile_path
    assert_redirected_to new_user_session_path
    sign_in @reader
    get profile_path
    assert_select "a[href='#{admission_route_path(@route)}']", count: 1

    get admission_route_path(@route)
    assert_equal [ @first_step.name, @second_step.name ], css_select(".admission-scale a > span:last-child").map { |node| node.text.strip }
    assert_select ".admission-step__dates time[datetime='2027-07-15']", "15.07.2027"

    selected = admission_route_path(@route, step_id: @second_step.id)
    get selected
    assert_select ".admission-step__dates", "срок пока не указан"
    assert_select ".admission-scale a[aria-current='step'] > span:last-child", @second_step.name
    assert_select "input[type=checkbox][checked]", count: 0

    action = checklist_admission_route_path(@route, step_id: @second_step.id, item_id: @item.id)
    checklist_location = "#{selected}#admission_checklist_item_#{@item.id}"
    2.times do
      patch action, params: { completed: "1" }
      assert_response :see_other
      assert_redirected_to checklist_location
    end
    assert_equal 1, @route.admission_checklist_completions.count
    get selected
    assert_select "input[type=checkbox][checked]", count: 1
    assert_select "progress[value='1'][max='2']"

    @option.update!(archived_at: Time.current)
    get selected
    assert_select ".admission-archive", "в архиве"
    patch action, params: { completed: "0" }
    assert_redirected_to checklist_location
    get selected
    assert_select "input[type=checkbox][checked]", count: 0
    assert_select "progress[value='0'][max='2']"
    assert_empty @route.admission_checklist_completions
    assert_select "a[href='#{profile_path(anchor: "saved-routes")}']"
  end

  test "another reader cannot see or edit the route and owner cannot submit a mismatched item" do
    other = User.create!(email: "other-route@example.test", password: "password123", display_name: "Читатель")
    sign_in other
    get profile_path
    assert_select "a[href='#{admission_route_path(@route)}']", count: 0
    get admission_route_path(@route)
    assert_response :not_found
    patch checklist_admission_route_path(@route, step_id: @second_step.id, item_id: @item.id), params: { completed: "1" }
    assert_response :not_found

    sign_out other
    sign_in @reader
    patch checklist_admission_route_path(@route, step_id: @first_step.id, item_id: @item.id), params: { completed: "1" }
    assert_response :not_found
    assert_empty @route.admission_checklist_completions
  end

  private

  def create_step(name, position, due_on = nil)
    @option.admission_steps.create!(name: name, position: position, due_on: due_on, instruction: "Проверьте документы.",
      source_url: "https://example.test/rules", verified_on: Date.current)
  end
end
