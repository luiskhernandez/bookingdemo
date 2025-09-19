class CreateAvailabilityRules < ActiveRecord::Migration[8.0]
  def change
    create_table :availability_rules, id: :uuid do |t|
      t.references :tutor, type: :uuid, null: false, foreign_key: true
      t.integer :day_of_week, null: false # 0=Sunday, 6=Saturday
      t.int4range :minute_range, null: false # 0-1440 minutes from midnight
      t.string :timezone, null: false, default: 'America/Bogota'
      t.boolean :is_active, default: true, null: false

      t.timestamps

      # EXCLUDE constraint: no overlapping availability for same tutor+day
      t.index [:tutor_id, :day_of_week, :minute_range], using: :gist
      t.index [:tutor_id, :is_active], where: 'is_active = true'
    end

    # EXCLUDE constraint using GIST
    execute <<-SQL
      ALTER TABLE availability_rules
      ADD CONSTRAINT no_overlapping_availability
      EXCLUDE USING GIST (
        tutor_id WITH =,
        day_of_week WITH =,
        minute_range WITH &&
      ) WHERE (is_active = true)
    SQL

    # Validate minute range
    execute <<-SQL
      ALTER TABLE availability_rules
      ADD CONSTRAINT valid_minute_range
      CHECK (
        lower(minute_range) >= 0 AND
        upper(minute_range) <= 1440 AND
        lower(minute_range) < upper(minute_range)
      )
    SQL
  end
end
