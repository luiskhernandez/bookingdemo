class CreateHelperFunctions < ActiveRecord::Migration[8.0]
  def up
    # Function to convert minutes to local time
    execute <<-SQL
      CREATE OR REPLACE FUNCTION minutes_to_local_time(
        base_date DATE,
        minute_offset INTEGER,
        timezone_name TEXT
      ) RETURNS TIMESTAMPTZ AS $$
      BEGIN
        RETURN (base_date + (minute_offset || ' minutes')::INTERVAL) AT TIME ZONE timezone_name;
      END;
      $$ LANGUAGE plpgsql IMMUTABLE;
    SQL

    # Function to generate available slots
    execute <<-SQL
      CREATE OR REPLACE FUNCTION available_slots(
        p_tutor_id UUID,
        p_from_date DATE,
        p_to_date DATE,
        p_duration_minutes INTEGER DEFAULT 60
      ) RETURNS TABLE (
        slot_start TIMESTAMPTZ,
        slot_end TIMESTAMPTZ,
        is_available BOOLEAN
      ) AS $$
      DECLARE
        rule_rec RECORD;
        current_date DATE;
        slot_start_minutes INTEGER;
        slot_end_minutes INTEGER;
        slot_start_ts TIMESTAMPTZ;
        slot_end_ts TIMESTAMPTZ;
        slot_range TSTZRANGE;
        is_booked BOOLEAN;
      BEGIN
        -- Iterate over each date in range
        FOR current_date IN
          SELECT generate_series(p_from_date, p_to_date, '1 day'::interval)::date
        LOOP
          -- Get rules for day of week
          FOR rule_rec IN
            SELECT minute_range, timezone
            FROM availability_rules
            WHERE tutor_id = p_tutor_id
              AND day_of_week = EXTRACT(DOW FROM current_date)
              AND is_active = true
          LOOP
            -- Generate slots within minute range
            slot_start_minutes := lower(rule_rec.minute_range);

            WHILE slot_start_minutes + p_duration_minutes <= upper(rule_rec.minute_range) LOOP
              slot_end_minutes := slot_start_minutes + p_duration_minutes;

              -- Convert to UTC timestamps
              slot_start_ts := minutes_to_local_time(current_date, slot_start_minutes, rule_rec.timezone);
              slot_end_ts := minutes_to_local_time(current_date, slot_end_minutes, rule_rec.timezone);
              slot_range := tstzrange(slot_start_ts, slot_end_ts, '[)');

              -- Check if booked
              SELECT EXISTS(
                SELECT 1 FROM bookings
                WHERE tutor_id = p_tutor_id
                  AND status IN ('hold', 'confirmed')
                  AND time_slot && slot_range
              ) INTO is_booked;

              slot_start := slot_start_ts;
              slot_end := slot_end_ts;
              is_available := NOT is_booked;
              RETURN NEXT;

              slot_start_minutes := slot_start_minutes + p_duration_minutes;
            END LOOP;
          END LOOP;
        END LOOP;
      END;
      $$ LANGUAGE plpgsql;
    SQL

    # Function to clean up expired holds
    execute <<-SQL
      CREATE OR REPLACE FUNCTION expire_old_holds() RETURNS INTEGER AS $$
      DECLARE
        expired_count INTEGER;
      BEGIN
        UPDATE bookings
        SET status = 'expired'
        WHERE status = 'hold'
          AND hold_expires_at < NOW();

        GET DIAGNOSTICS expired_count = ROW_COUNT;
        RETURN expired_count;
      END;
      $$ LANGUAGE plpgsql;
    SQL
  end

  def down
    execute "DROP FUNCTION IF EXISTS available_slots(UUID, DATE, DATE, INTEGER)"
    execute "DROP FUNCTION IF EXISTS expire_old_holds()"
    execute "DROP FUNCTION IF EXISTS minutes_to_local_time(DATE, INTEGER, TEXT)"
  end
end
