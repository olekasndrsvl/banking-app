class CreateOperationExports < ActiveRecord::Migration[8.1]
  def change
    create_table :operation_exports do |t|
      t.references :user, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.string :trigger_type, null: false, default: "manual"
      t.string :report_type, null: false, default: "operations_history"
      t.datetime :period_from
      t.datetime :period_to
      t.text :error_message
      t.datetime :completed_at

      t.timestamps
    end

    add_index :operation_exports, [ :user_id, :created_at ]
  end
end
