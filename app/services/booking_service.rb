class BookingService
  class BookingError < StandardError; end
  class SlotUnavailableError < BookingError; end
  class HoldExpiredError < BookingError; end

  attr_reader :tutor, :student

  def initialize(tutor:, student:)
    @tutor = tutor
    @student = student
  end

  def create_hold(date:, start_time:, end_time:, notes: nil)
    start_dt = parse_datetime(date, start_time)
    end_dt = parse_datetime(date, end_time)

    validate_time_slot!(start_dt, end_dt)

    # Create advisory lock key from tutor_id and time slot
    lock_key = generate_lock_key(start_dt, end_dt)

    ActiveRecord::Base.transaction do
      # Acquire advisory lock
      result = ActiveRecord::Base.connection.exec_query(
        "SELECT pg_try_advisory_xact_lock($1) as acquired",
        "Advisory Lock",
        [lock_key]
      )
      acquired = result.first['acquired']

      unless acquired
        raise SlotUnavailableError, "Slot is being booked by another user"
      end

      # Double-check availability after acquiring lock
      availability_service = AvailabilityService.new(tutor)
      unless availability_service.slot_available?(start_dt, end_dt)
        raise SlotUnavailableError, "Time slot is not available"
      end

      # Create hold booking
      booking = tutor.bookings.create!(
        student: student,
        time_slot: "[#{start_dt.utc.iso8601},#{end_dt.utc.iso8601})",
        status: 'hold',
        hold_expires_at: 5.minutes.from_now,
        notes: notes
      )

      booking
    end
  rescue ActiveRecord::RecordNotUnique => e
    # EXCLUDE constraint violation
    raise SlotUnavailableError, "This time slot was just booked"
  rescue ActiveRecord::RecordInvalid => e
    raise BookingError, e.record.errors.full_messages.join(', ')
  end

  def confirm_hold(booking_id)
    booking = find_user_booking(booking_id)

    raise BookingError, "Booking not found" unless booking
    raise HoldExpiredError, "Hold has expired" if booking.hold_expired?
    raise BookingError, "Only holds can be confirmed" unless booking.status == 'hold'

    booking.confirm!

    # Queue confirmation notifications (stub for MVP)
    # BookingConfirmationJob.perform_later(booking)

    booking
  end

  def cancel_booking(booking_id, reason: nil)
    booking = find_user_booking(booking_id)

    raise BookingError, "Booking not found" unless booking
    raise BookingError, "Cannot cancel past bookings" if booking.start_datetime < Time.current
    raise BookingError, "Can only cancel confirmed bookings" unless booking.status == 'confirmed'

    booking.update!(
      status: 'cancelled',
      notes: [booking.notes, "Cancelled: #{reason}"].compact.join('; ')
    )

    # Queue cancellation notifications (stub)
    # BookingCancellationJob.perform_later(booking)

    booking
  end

  def expire_holds
    expired_count = ActiveRecord::Base.connection.execute(
      "SELECT expire_old_holds()"
    ).first['expire_old_holds']

    Rails.logger.info("Expired #{expired_count} old booking holds")
    expired_count
  end

  def self.expire_holds
    new(tutor: nil, student: nil).expire_holds
  end

  private

  def find_user_booking(booking_id)
    # Students can only access their own bookings, tutors can access bookings for their sessions
    if student
      tutor.bookings.where(student: student).find_by(id: booking_id)
    else
      # If no student specified, find any booking for this tutor
      tutor.bookings.find_by(id: booking_id)
    end
  end

  def parse_datetime(date, time)
    # Handle different input formats
    if date.is_a?(String)
      date_str = date
    else
      date_str = date.to_s
    end

    if time.is_a?(String)
      time_str = time
    else
      time_str = time.strftime('%H:%M')
    end

    Time.zone.parse("#{date_str} #{time_str}")
  rescue ArgumentError
    raise BookingError, "Invalid date or time format"
  end

  def validate_time_slot!(start_dt, end_dt)
    if start_dt >= end_dt
      raise BookingError, "End time must be after start time"
    end

    if start_dt < Time.current
      raise BookingError, "Cannot book slots in the past"
    end

    duration_minutes = ((end_dt - start_dt) / 60).to_i

    if duration_minutes < 30
      raise BookingError, "Minimum booking duration is 30 minutes"
    end

    if duration_minutes > 240
      raise BookingError, "Maximum booking duration is 4 hours"
    end
  end

  def generate_lock_key(start_dt, end_dt)
    # Generate deterministic lock key from tutor and time slot
    key_string = "#{tutor.id}:#{start_dt.to_i}:#{end_dt.to_i}"
    Digest::SHA1.hexdigest(key_string).to_i(16) % (2**31)
  end
end