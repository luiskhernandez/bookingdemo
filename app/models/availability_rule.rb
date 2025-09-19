class AvailabilityRule < ApplicationRecord
  belongs_to :tutor

  DAYS = {
    0 => 'Sunday', 1 => 'Monday', 2 => 'Tuesday',
    3 => 'Wednesday', 4 => 'Thursday', 5 => 'Friday', 6 => 'Saturday'
  }.freeze

  # Validations (simplified - EXCLUDE constraint does the heavy lifting)
  validates :day_of_week, presence: true, inclusion: { in: 0..6 }
  validates :minute_range, presence: true
  validates :timezone, presence: true

  # Scopes
  scope :active, -> { where(is_active: true) }
  scope :for_day, ->(day) { where(day_of_week: day) }

  # Attribute helpers for forms
  def start_time_string
    return nil unless minute_range
    minutes_to_time(minute_range.begin)
  end

  def end_time_string
    return nil unless minute_range
    minutes_to_time(minute_range.end)
  end

  # Display helpers for views
  def start_time_display
    return 'Not set' unless minute_range
    minutes_to_time(minute_range.begin)
  end

  def end_time_display
    return 'Not set' unless minute_range
    minutes_to_time(minute_range.end)
  end

  def start_time_string=(time_str)
    @start_minutes = time_to_minutes(time_str)
    update_minute_range
  end

  def end_time_string=(time_str)
    @end_minutes = time_to_minutes(time_str)
    update_minute_range
  end

  def day_name
    DAYS[day_of_week]
  end

  def duration_minutes
    minute_range.size
  end

  private

  def minutes_to_time(minutes)
    hours = minutes / 60
    mins = minutes % 60
    sprintf('%02d:%02d', hours, mins)
  end

  def time_to_minutes(time_str)
    return 0 unless time_str.present?

    hours, minutes = time_str.split(':').map(&:to_i)
    (hours * 60) + minutes
  end

  def update_minute_range
    return unless @start_minutes && @end_minutes

    self.minute_range = (@start_minutes...@end_minutes)
  end
end