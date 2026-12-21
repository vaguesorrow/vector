class AdmissionRoutesController < ApplicationController
  before_action :authenticate_user!
  before_action :load_route, only: %i[show update_checklist]
  before_action :prevent_caching

  def new
    @universities = University.order(:name, :id)
  end

  def choices
    selection = params.permit(:university_id, :program_id, :admission_method_id)
    university = University.find(selection.require(:university_id))

    if selection[:program_id].blank?
      return render json: { programs: university.programs.order(:name, :id).as_json(only: %i[id name]) }
    end

    program = university.programs.find(selection[:program_id])
    options = program.admission_options.available
    if selection[:admission_method_id].blank?
      methods = AdmissionMethod.where(id: options.select(:admission_method_id)).order(:name, :id)
      return render json: { methods: methods.as_json(only: %i[id name]) }
    end

    render json: { options: route_choices(options.where(admission_method_id: selection[:admission_method_id])) }
  end

  def create
    selection = params.permit(:university_id, :program_id, :admission_method_id, :admission_option_id)
    university = University.find(selection.require(:university_id))
    program = university.programs.find(selection.require(:program_id))
    options = program.admission_options.available.where(admission_method_id: selection.require(:admission_method_id))
    route = AdmissionOption.transaction do
      options.lock.find(selection.require(:admission_option_id)).save_route_for(current_user)
    end

    if route.persisted?
      redirect_to admission_route_path(route), status: :see_other
    else
      redirect_to new_admission_route_path, alert: route.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def show
    load_details(params[:step_id])
  end

  def update_checklist
    step = @route.admission_option.admission_steps.find(params[:step_id])
    item = step.admission_checklist_items.find(params[:item_id])
    completions = @route.admission_checklist_completions
    if params[:completed] == "1"
      completions.find_or_create_by!(admission_checklist_item: item)
    elsif params[:completed] == "0"
      completions.where(admission_checklist_item: item).delete_all
    else
      return head :unprocessable_content
    end

    respond_to do |format|
      format.turbo_stream do
        load_details(step.id.to_s)
        render turbo_stream: turbo_stream.replace(helpers.admission_route_details_id(@route, @step),
          partial: "admission_routes/details", method: :morph)
      end
      format.html do
        redirect_to admission_route_path(@route, step_id: step.id, anchor: helpers.dom_id(item)), status: :see_other
      end
    end
  end

  private

  def load_details(step_id)
    @option = @route.admission_option
    @steps = @option.admission_steps.includes(:admission_checklist_items).to_a
    @step = if step_id.present?
      @steps.find { |step| step.id.to_s == step_id } || raise(ActiveRecord::RecordNotFound)
    else
      @steps.first
    end
    @completed_item_ids = @route.admission_checklist_completions.pluck(:admission_checklist_item_id).to_set
  end

  def route_choices(scope)
    options = scope.includes(:admission_method, program: :university).order(:admission_year, :id).to_a
    deadlines = AdmissionStep.where(admission_option_id: options.map(&:id), due_on: Date.current..)
      .group(:admission_option_id).minimum(:due_on)

    options.map do |option|
      {
        id: option.id,
        year: option.admission_year,
        conditions: option.conditions,
        university: option.program.university.name,
        program: option.program.name,
        method: option.admission_method.name,
        deadline: deadlines[option.id]&.iso8601
      }
    end
  end

  def prevent_caching
    response.headers["Cache-Control"] = "no-store"
  end

  def load_route
    @route = current_user.admission_routes.find(params[:id])
  end
end
