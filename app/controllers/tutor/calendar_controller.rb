class Tutor::CalendarController < ApplicationController
  before_action :set_tutor

  def show
    @week_start = params[:week_start] ? Date.parse(params[:week_start]) : Date.current.beginning_of_week(:sunday)
    @week_end = @week_start.end_of_week(:sunday)

    service = AvailabilityService.new(@tutor)
    @calendar_data = service.weekly_calendar_data(@week_start, @week_end)
    @summary = service.availability_summary

    respond_to do |format|
      format.html
      format.turbo_stream
    end
  end

  private

  def set_tutor
    @tutor = Tutor.find(params[:tutor_id] || params[:id])
  end
end
