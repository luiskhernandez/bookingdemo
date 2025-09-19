class CreateBookings < ActiveRecord::Migration[8.0]
  def change
    create_table :bookings, id: :uuid do |t|
      t.references :tutor, type: :uuid, null: false, foreign_key: true
      t.references :student, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.tstzrange :time_slot, null: false
      t.string :status, default: 'hold', null: false
      t.timestamptz :hold_expires_at
      t.text :notes

      t.timestamps

      # Specialized indexes
      t.index :time_slot, using: :gist
      t.index [:tutor_id, :status]
      t.index [:status, :hold_expires_at], where: "status = 'hold'"
    end

    # EXCLUDE: no overlapping bookings for active holds and confirmed
    execute <<-SQL
      ALTER TABLE bookings
      ADD CONSTRAINT no_double_booking
      EXCLUDE USING GIST (
        tutor_id WITH =,
        time_slot WITH &&
      ) WHERE (status IN ('hold', 'confirmed'))
    SQL

    # Valid status constraint
    execute <<-SQL
      ALTER TABLE bookings
      ADD CONSTRAINT valid_status
      CHECK (status IN ('hold', 'confirmed', 'cancelled', 'completed', 'expired'))
    SQL

    # Hold expiry constraint
    execute <<-SQL
      ALTER TABLE bookings
      ADD CONSTRAINT hold_expiry_required
      CHECK (
        (status = 'hold' AND hold_expires_at IS NOT NULL) OR
        (status != 'hold')
      )
    SQL

    # Functional index for confirmed bookings
    execute <<-SQL
      CREATE INDEX index_bookings_on_tutor_id_and_time_slot_start
      ON bookings (tutor_id, lower(time_slot))
      WHERE status = 'confirmed'
    SQL
  end
end
