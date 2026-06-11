class CreateOperations < ActiveRecord::Migration[8.1]
  def change
    create_table :operations do |t|
      t.string :operation_type
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.references :source_account, null: false, foreign_key: { to_table: :bank_accounts }
      t.references :destination_account, null: false, foreign_key: { to_table: :bank_accounts }
      t.references :bill, null: true, foreign_key: { to_table: :bills }
      t.datetime :performed_at, null: false
      t.string :status
      t.string :description


      t.timestamps

      t.index %i[source_account_id performed_at created_at],
              name: "idx_operations_source_performed_created"
      t.index %i[destination_account_id performed_at created_at],
              name: "idx_operations_destination_performed_created"
      t.index %i[source_account_id operation_type],
              name: "idx_operations_source_type"
      t.index %i[destination_account_id operation_type],
              name: "idx_operations_destination_type"
      t.index %i[source_account_id amount performed_at],
              name: "idx_operations_source_amount_performed"
      t.index %i[destination_account_id amount performed_at],
              name: "idx_operations_destination_amount_performed"
    end
  end
end
