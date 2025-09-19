class Tutor < ApplicationRecord
  belongs_to :user
  has_many :lesson_types, dependent: :destroy
  belongs_to :default_lesson_type, class_name: "LessonType", optional: true
  has_many :availability_rules, dependent: :destroy
  has_many :bookings, dependent: :destroy

  validates :display_name, presence: true
  validates :bio, presence: true
  validates :timezone, presence: true

  def allow_multi_offers?
    settings["allow_multi_offers"] == true
  end

  def available_slots_for_date_range(start_date, end_date, duration_minutes = 60)
    AvailabilityService.new(self).available_slots(start_date, end_date, duration_minutes)
  end

  validate :single_offer_unless_allowed

  private

  def single_offer_unless_allowed
    return if allow_multi_offers?
    return if lesson_types.size <= 1

    errors.add(:base, "Only one lesson type allowed for this profile")
  end
end
