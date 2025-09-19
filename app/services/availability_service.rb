class AvailabilityService
  attr_reader :tutor

  def initialize(tutor)
    @tutor = tutor
  end

  def available_slots(from_date, to_date, duration_minutes = 60)
    # Temporarily use Ruby implementation due to PostgreSQL function parameter binding issues
    # TODO: Fix PostgreSQL function parameter binding and re-enable for performance
    available_slots_ruby(from_date, to_date, duration_minutes)
  end

  def available_slots_postgresql(from_date, to_date, duration_minutes = 60)
    # PostgreSQL function implementation (disabled due to parameter binding issues)
    connection = ActiveRecord::Base.connection

    result = connection.execute(
      "SELECT slot_start, slot_end, is_available FROM available_slots($1, $2, $3, $4)",
      [tutor.id, from_date, to_date, duration_minutes]
    )

    result.map do |row|
      {
        start_time: Time.parse(row['slot_start']),
        end_time: Time.parse(row['slot_end']),
        available: row['is_available'] == 't',
        tutor_id: tutor.id
      }
    end
  rescue ActiveRecord::StatementInvalid => e
    Rails.logger.warn("PostgreSQL function failed, falling back to Ruby: #{e.message}")
    available_slots_ruby(from_date, to_date, duration_minutes)
  end

  # Fallback Ruby implementation for cases where PostgreSQL function isn't available
  def available_slots_ruby(from_date, to_date, duration_minutes = 60)
    slots = []

    (from_date..to_date).each do |date|
      day_slots = generate_day_slots(date, duration_minutes)
      slots.concat(day_slots)
    end

    filter_booked_slots(slots)
  end

  def slot_available?(start_time, end_time)
    # Quick check using Arel
    range_overlaps = Booking
      .where(tutor: tutor)
      .where(status: ['hold', 'confirmed'])
      .overlapping_range(start_time, end_time)
      .exists?

    return false if range_overlaps

    # Check availability rules
    within_availability_rules?(start_time, end_time)
  end

  def next_available_slot(duration_minutes = 60, search_days = 30)
    slots = available_slots(Date.current, Date.current + search_days.days, duration_minutes)

    slots.find do |slot|
      slot[:available] && slot[:start_time] > Time.current
    end
  end

  def weekly_calendar_data(start_date, end_date)
    slots = available_slots(start_date, end_date)
    bookings = get_bookings_for_period(start_date, end_date)

    # Group data by date for calendar display
    calendar_data = {}

    (start_date..end_date).each do |date|
      day_slots = slots.select { |s| s[:start_time].to_date == date && s[:available] }
      day_bookings = bookings.select { |b| b[:start_time].to_date == date }

      calendar_data[date] = {
        available_slots: day_slots,
        bookings: day_bookings
      }
    end

    calendar_data
  end

  def availability_summary
    {
      total_hours: calculate_total_hours,
      days_available: days_with_availability,
      next_available: next_available_slot
    }
  end

  private

  def generate_day_slots(date, duration_minutes)
    day_of_week = date.wday
    rules = tutor.availability_rules.active.for_day(day_of_week)

    slots = []

    rules.each do |rule|
      rule_slots = generate_slots_from_rule(rule, date, duration_minutes)
      slots.concat(rule_slots)
    end

    slots
  end

  def generate_slots_from_rule(rule, date, duration_minutes)
    slots = []
    timezone = ActiveSupport::TimeZone[rule.timezone]

    start_minutes = rule.minute_range.begin
    end_minutes = rule.minute_range.end

    current_minutes = start_minutes

    while current_minutes + duration_minutes <= end_minutes
      slot_start = timezone.parse("#{date} 00:00:00") + current_minutes.minutes
      slot_end = slot_start + duration_minutes.minutes

      slots << {
        start_time: slot_start.utc,
        end_time: slot_end.utc,
        date: date,
        available: true
      }

      current_minutes += duration_minutes
    end

    slots
  end

  def filter_booked_slots(slots)
    return slots if slots.empty?

    # Batch query for all slots
    start_time = slots.map { |s| s[:start_time] }.min
    end_time = slots.map { |s| s[:end_time] }.max

    bookings = Booking
      .where(tutor: tutor)
      .where(status: ['hold', 'confirmed'])
      .overlapping_range(start_time, end_time)

    slots.map do |slot|
      is_booked = bookings.any? do |booking|
        booking.start_datetime <= slot[:start_time] && booking.end_datetime > slot[:start_time]
      end

      slot.merge(available: !is_booked)
    end
  end

  def within_availability_rules?(start_time, end_time)
    local_tz = ActiveSupport::TimeZone[tutor.timezone || 'America/Bogota']
    local_start = start_time.in_time_zone(local_tz)
    local_end = end_time.in_time_zone(local_tz)

    day_of_week = local_start.wday
    start_minutes = local_start.hour * 60 + local_start.min
    end_minutes = local_end.hour * 60 + local_end.min

    # Handle cross-day scenarios
    return false if local_start.to_date != local_end.to_date

    # Check if tutor has any availability rules for this day
    rules_for_day = tutor.availability_rules.active.for_day(day_of_week)

    Rails.logger.debug "Checking availability for tutor #{tutor.id} on #{Date::DAYNAMES[day_of_week]} #{start_minutes}-#{end_minutes} minutes"
    Rails.logger.debug "Found #{rules_for_day.count} active rules for day #{day_of_week}"

    return false if rules_for_day.empty?

    # Check if the time slot fits within any availability rule
    rules_for_day.any? do |rule|
      rule_start = rule.minute_range.begin
      rule_end = rule.minute_range.end

      Rails.logger.debug "Rule: #{rule_start}-#{rule_end}, Requested: #{start_minutes}-#{end_minutes}"

      # Check if requested time slot is completely within the rule's time range
      start_minutes >= rule_start && end_minutes <= rule_end
    end
  end

  def calculate_total_hours
    tutor.availability_rules.active.sum do |rule|
      rule.duration_minutes / 60.0
    end
  end

  def days_with_availability
    tutor.availability_rules.active.pluck(:day_of_week).uniq.count
  end

  def get_bookings_for_period(start_date, end_date)
    # Get all bookings for the tutor in the specified period
    start_time = start_date.beginning_of_day
    end_time = end_date.end_of_day

    tutor.bookings
          .where("lower(time_slot) >= ? AND upper(time_slot) <= ?", start_time, end_time)
          .where(status: ['hold', 'confirmed', 'completed'])
          .map do |booking|
      {
        start_time: booking.start_datetime,
        end_time: booking.end_datetime,
        status: booking.status,
        expires_at: booking.hold_expires_at,
        booking: booking
      }
    end
  end
end