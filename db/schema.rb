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

ActiveRecord::Schema[8.1].define(version: 2026_06_25_121500) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "bank_accounts", force: :cascade do |t|
    t.string "account_number", null: false
    t.string "account_type", null: false
    t.decimal "balance", precision: 15, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["account_number"], name: "index_bank_accounts_on_account_number", unique: true
    t.index ["user_id"], name: "index_bank_accounts_on_user_id"
  end

  create_table "bills", force: :cascade do |t|
    t.decimal "amount"
    t.datetime "created_at", null: false
    t.string "description"
    t.bigint "destination_account_id", null: false
    t.datetime "due_date"
    t.datetime "issued_at"
    t.bigint "issuer_id", null: false
    t.datetime "paid_at"
    t.bigint "payer_id"
    t.bigint "source_account_id"
    t.string "status", default: "issued", null: false
    t.datetime "updated_at", null: false
    t.index ["destination_account_id"], name: "index_bills_on_destination_account_id"
    t.index ["issuer_id"], name: "index_bills_on_issuer_id"
    t.index ["payer_id"], name: "index_bills_on_payer_id"
    t.index ["source_account_id"], name: "index_bills_on_source_account_id"
  end

  create_table "delayed_jobs", force: :cascade do |t|
    t.integer "attempts", default: 0, null: false
    t.datetime "created_at"
    t.datetime "failed_at"
    t.text "handler", null: false
    t.text "last_error"
    t.datetime "locked_at"
    t.string "locked_by"
    t.integer "priority", default: 0, null: false
    t.string "queue"
    t.datetime "run_at"
    t.datetime "updated_at"
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "operation_exports", force: :cascade do |t|
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.text "error_message"
    t.datetime "period_from"
    t.datetime "period_to"
    t.string "report_type", default: "operations_history", null: false
    t.string "status", default: "pending", null: false
    t.string "trigger_type", default: "manual", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "created_at"], name: "index_operation_exports_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_operation_exports_on_user_id"
  end

  create_table "operations", force: :cascade do |t|
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.bigint "bill_id"
    t.datetime "created_at", null: false
    t.string "description"
    t.bigint "destination_account_id", null: false
    t.string "operation_type"
    t.datetime "performed_at", null: false
    t.bigint "source_account_id", null: false
    t.string "status"
    t.datetime "updated_at", null: false
    t.index ["bill_id"], name: "index_operations_on_bill_id"
    t.index ["destination_account_id", "amount", "performed_at"], name: "idx_operations_destination_amount_performed"
    t.index ["destination_account_id", "operation_type"], name: "idx_operations_destination_type"
    t.index ["destination_account_id", "performed_at", "created_at"], name: "idx_operations_destination_performed_created"
    t.index ["destination_account_id"], name: "index_operations_on_destination_account_id"
    t.index ["source_account_id", "amount", "performed_at"], name: "idx_operations_source_amount_performed"
    t.index ["source_account_id", "operation_type"], name: "idx_operations_source_type"
    t.index ["source_account_id", "performed_at", "created_at"], name: "idx_operations_source_performed_created"
    t.index ["source_account_id"], name: "index_operations_on_source_account_id"
  end

  create_table "solid_cable_messages", force: :cascade do |t|
    t.binary "channel", null: false
    t.bigint "channel_hash", null: false
    t.datetime "created_at", null: false
    t.binary "payload", null: false
    t.index ["channel"], name: "index_solid_cable_messages_on_channel"
    t.index ["channel_hash"], name: "index_solid_cable_messages_on_channel_hash"
    t.index ["created_at"], name: "index_solid_cable_messages_on_created_at"
  end

  create_table "users", force: :cascade do |t|
    t.string "address"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "name", null: false
    t.string "password_digest", null: false
    t.string "phone_number", null: false
    t.string "status", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["phone_number"], name: "index_users_on_phone_number", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "bank_accounts", "users"
  add_foreign_key "bills", "bank_accounts", column: "destination_account_id"
  add_foreign_key "bills", "bank_accounts", column: "source_account_id"
  add_foreign_key "bills", "users", column: "issuer_id"
  add_foreign_key "bills", "users", column: "payer_id"
  add_foreign_key "operation_exports", "users"
  add_foreign_key "operations", "bank_accounts", column: "destination_account_id"
  add_foreign_key "operations", "bank_accounts", column: "source_account_id"
  add_foreign_key "operations", "bills"
end
