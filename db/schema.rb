# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_09_18_150643) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gist"
  enable_extension "citext"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "availability_rules", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tutor_id", null: false
    t.integer "day_of_week", null: false
    t.int4range "minute_range", null: false
    t.string "timezone", default: "America/Bogota", null: false
    t.boolean "is_active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tutor_id", "day_of_week", "minute_range"], name: "idx_on_tutor_id_day_of_week_minute_range_f454828398", using: :gist
    t.index ["tutor_id", "is_active"], name: "index_availability_rules_on_tutor_id_and_is_active", where: "(is_active = true)"
    t.index ["tutor_id"], name: "index_availability_rules_on_tutor_id"
    t.check_constraint "lower(minute_range) >= 0 AND upper(minute_range) <= 1440 AND lower(minute_range) < upper(minute_range)", name: "valid_minute_range"
    t.exclusion_constraint "tutor_id WITH =, day_of_week WITH =, minute_range WITH &&", where: "is_active = true", using: :gist, name: "no_overlapping_availability"
  end

  create_table "bookings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tutor_id", null: false
    t.uuid "student_id", null: false
    t.tstzrange "time_slot", null: false
    t.string "status", default: "hold", null: false
    t.timestamptz "hold_expires_at"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "tutor_id, lower(time_slot)", name: "index_bookings_on_tutor_id_and_time_slot_start", where: "((status)::text = 'confirmed'::text)"
    t.index ["status", "hold_expires_at"], name: "index_bookings_on_status_and_hold_expires_at", where: "((status)::text = 'hold'::text)"
    t.index ["student_id"], name: "index_bookings_on_student_id"
    t.index ["time_slot"], name: "index_bookings_on_time_slot", using: :gist
    t.index ["tutor_id", "status"], name: "index_bookings_on_tutor_id_and_status"
    t.index ["tutor_id"], name: "index_bookings_on_tutor_id"
    t.check_constraint "status::text = 'hold'::text AND hold_expires_at IS NOT NULL OR status::text <> 'hold'::text", name: "hold_expiry_required"
    t.check_constraint "status::text = ANY (ARRAY['hold'::character varying, 'confirmed'::character varying, 'cancelled'::character varying, 'completed'::character varying, 'expired'::character varying]::text[])", name: "valid_status"
    t.exclusion_constraint "tutor_id WITH =, time_slot WITH &&", where: "(status)::text = ANY ((ARRAY['hold'::character varying, 'confirmed'::character varying])::text[])", using: :gist, name: "no_double_booking"
  end

  create_table "lesson_types", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "tutor_id", null: false
    t.string "title", null: false
    t.integer "duration_minutes", null: false
    t.boolean "active", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tutor_id", "title"], name: "index_lesson_types_on_tutor_id_and_title", unique: true
    t.index ["tutor_id"], name: "index_lesson_types_on_tutor_id"
  end

  create_table "students", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.jsonb "settings", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_students_on_user_id", unique: true
  end

  create_table "tutors", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "display_name", null: false
    t.text "bio"
    t.string "timezone", default: "UTC"
    t.jsonb "settings", default: {}
    t.uuid "default_lesson_type_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_tutors_on_user_id", unique: true
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.citext "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "timezone", default: "UTC"
    t.jsonb "preferences", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "availability_rules", "tutors"
  add_foreign_key "bookings", "tutors"
  add_foreign_key "bookings", "users", column: "student_id"
  add_foreign_key "lesson_types", "tutors"
  add_foreign_key "students", "users"
  add_foreign_key "tutors", "lesson_types", column: "default_lesson_type_id"
  add_foreign_key "tutors", "users"
end
