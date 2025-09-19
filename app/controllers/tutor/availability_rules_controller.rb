class Tutor::AvailabilityRulesController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_tutor
  before_action :set_availability_rule, only: [:edit, :update, :destroy]

  def index
    @availability_rules = current_tutor.availability_rules
                                      .includes(:tutor)
                                      .order(:day_of_week, 'lower(minute_range)')
    @availability_rule = current_tutor.availability_rules.build
  end

  def create
    @availability_rule = current_tutor.availability_rules.build(availability_rule_params)

    if @availability_rule.save
      redirect_to tutor_availability_rules_path,
                  notice: 'Availability added successfully'
    else
      @availability_rules = current_tutor.availability_rules.order(:day_of_week, 'lower(minute_range)')
      render :index, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @availability_rule.update(availability_rule_params)
      redirect_to tutor_availability_rules_path,
                  notice: 'Availability updated successfully'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @availability_rule.destroy
    redirect_to tutor_availability_rules_path,
                notice: 'Availability removed'
  end

  private

  def ensure_tutor
    redirect_to root_path unless current_user.tutor
  end

  def current_tutor
    @current_tutor ||= current_user.tutor
  end

  def set_availability_rule
    @availability_rule = current_tutor.availability_rules.find(params[:id])
  end

  def availability_rule_params
    params.require(:availability_rule).permit(:day_of_week, :start_time_string, :end_time_string, :is_active, :timezone)
  end
end