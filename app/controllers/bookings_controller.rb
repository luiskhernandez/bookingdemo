class BookingsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_tutor, only: [:create_hold]
  before_action :set_booking, only: [:show, :confirm, :cancel]

  def create_hold
    service = BookingService.new(tutor: @tutor, student: current_user)

    @booking = service.create_hold(
      date: params[:date],
      start_time: params[:start_time],
      end_time: params[:end_time],
      notes: params[:notes]
    )

    redirect_to booking_path(@booking),
                notice: 'Time slot reserved! Please confirm within 5 minutes.'

  rescue BookingService::BookingError => e
    redirect_back fallback_location: tutor_calendar_path(@tutor),
                  alert: e.message
  end

  def show
    @can_confirm = @booking.can_be_confirmed?
    @time_remaining = @booking.hold_expires_at - Time.current if @booking.status == 'hold' && @booking.hold_expires_at
  end

  def confirm
    service = BookingService.new(tutor: @booking.tutor, student: current_user)
    service.confirm_hold(@booking.id)

    redirect_to booking_path(@booking),
                notice: 'Booking confirmed successfully!'

  rescue BookingService::BookingError => e
    redirect_to booking_path(@booking),
                alert: e.message
  end

  def cancel
    service = BookingService.new(tutor: @booking.tutor, student: current_user)
    service.cancel_booking(@booking.id, reason: params[:reason])

    redirect_to my_bookings_path,
                notice: 'Booking cancelled successfully.'

  rescue BookingService::BookingError => e
    redirect_back fallback_location: my_bookings_path,
                  alert: e.message
  end

  def my_bookings
    @upcoming_bookings = current_user.bookings_as_student
                                   .where(status: ['hold', 'confirmed'])
                                   .upcoming
                                   .includes(:tutor)
                                   .order('lower(time_slot)')

    @past_bookings = current_user.bookings_as_student
                                 .where(status: ['confirmed', 'completed', 'cancelled'])
                                 .past
                                 .includes(:tutor)
                                 .order('lower(time_slot) DESC')
                                 .limit(10)
  end

  private

  def set_tutor
    @tutor = Tutor.find(params[:tutor_id])
  end

  def set_booking
    @booking = current_user.bookings_as_student.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to my_bookings_path, alert: 'Booking not found'
  end
end