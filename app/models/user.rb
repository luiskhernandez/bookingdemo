class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # Associations
  has_one :tutor, dependent: :destroy
  has_one :student, dependent: :destroy
  has_many :bookings_as_student, class_name: 'Booking', foreign_key: 'student_id'

  # Validations
  validates :timezone, presence: true

  # Methods
  def full_name
    if student.present?
      "#{student.first_name} #{student.last_name}"
    elsif tutor.present?
      tutor.display_name
    else
      email.split('@').first.titleize
    end
  end
end
