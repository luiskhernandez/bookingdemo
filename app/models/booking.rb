class Booking < ApplicationRecord
  belongs_to :tutor
  belongs_to :student, class_name: 'User'

  VALID_STATUSES = %w[hold confirmed cancelled completed expired].freeze

  # Validations (reduced - DB constraints do the work)
  validates :time_slot, presence: true
  validates :status, inclusion: { in: VALID_STATUSES }
  validate :hold_expiry_present_for_holds

  # Scopes with Arel to avoid SQL interpolation
  scope :confirmed, -> { where(status: 'confirmed') }
  scope :active_holds, -> { where(status: 'hold').where('hold_expires_at > ?', Time.current) }
  scope :expired_holds, -> { where(status: 'hold').where('hold_expires_at <= ?', Time.current) }
  scope :upcoming, -> { where(Arel.sql('lower(time_slot) > ?'), Time.current) }
  scope :past, -> { where(Arel.sql('upper(time_slot) < ?'), Time.current) }

  # Range queries with Arel
  def self.overlapping_range(start_time, end_time)
    range_sql = Arel.sql("tstzrange(?, ?, '[)')")
    where(Arel.sql('time_slot && ' + range_sql.to_s), start_time.iso8601, end_time.iso8601)
  end

  def self.containing_time(timestamp)
    where(Arel.sql('time_slot @> ?::timestamptz'), timestamp.iso8601)
  end

  def self.for_tutor_and_date_range(tutor_id, start_date, end_date)
    start_ts = start_date.beginning_of_day
    end_ts = end_date.end_of_day

    where(tutor_id: tutor_id)
      .where(Arel.sql('time_slot && tstzrange(?, ?, \'[)\')'), start_ts.iso8601, end_ts.iso8601)
  end

  def self.for_date(date)
    start_ts = date.beginning_of_day
    end_ts = date.end_of_day
    where(Arel.sql('time_slot && tstzrange(?, ?, \'[)\')'), start_ts.iso8601, end_ts.iso8601)
  end

  # Attribute accessors for forms
  attr_accessor :booking_date, :start_time, :end_time

  # Callbacks
  before_save :set_hold_expiry, if: -> { status == 'hold' && hold_expires_at.nil? }
  before_save :set_time_slot_from_params, if: -> { booking_date && start_time && end_time }

  def start_datetime
    return nil unless time_slot

    # Handle both Range objects and string format
    if time_slot.is_a?(Range)
      time_slot.begin
    else
      # Parse PostgreSQL tstzrange format: [start,end)
      match = time_slot.match(/\[(.*?),/)
      return nil unless match
      Time.parse(match[1])
    end
  end

  def end_datetime
    return nil unless time_slot

    # Handle both Range objects and string format
    if time_slot.is_a?(Range)
      time_slot.end
    else
      match = time_slot.match(/,(.*?)\)/)
      return nil unless match
      Time.parse(match[1])
    end
  end

  def duration_minutes
    return 0 unless start_datetime && end_datetime

    ((end_datetime - start_datetime) / 60).to_i
  end

  def hold_expired?
    status == 'hold' && hold_expires_at && hold_expires_at <= Time.current
  end

  def can_be_confirmed?
    status == 'hold' && !hold_expired?
  end

  def confirm!
    raise StandardError, 'Cannot confirm expired hold' if hold_expired?
    raise StandardError, 'Only holds can be confirmed' unless status == 'hold'

    update!(
      status: 'confirmed',
      hold_expires_at: nil
    )
  end

  private

  def set_hold_expiry
    self.hold_expires_at = 5.minutes.from_now
  end

  def hold_expiry_present_for_holds
    if status == 'hold' && hold_expires_at.blank?
      errors.add(:hold_expires_at, 'is required for hold status')
    end
  end

  def set_time_slot_from_params
    return unless booking_date && start_time && end_time

    start_dt = Time.zone.parse("#{booking_date} #{start_time}")
    end_dt = Time.zone.parse("#{booking_date} #{end_time}")

    self.time_slot = "[#{start_dt.utc.iso8601},#{end_dt.utc.iso8601})"
  end
end