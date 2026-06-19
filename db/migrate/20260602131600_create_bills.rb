class CreateBills < ActiveRecord::Migration[8.1]
  def change
    create_table :bills do |t|
      t.references :issuer, null: false, foreign_key: { to_table: :users }
      t.references :payer, foreign_key: { to_table: :users }
      t.references :source_account, foreign_key: { to_table: :bank_accounts }
      t.references :destination_account, null: false, foreign_key: { to_table: :bank_accounts }
      t.decimal :amount
      t.string :status, null: false, default: "issued"
      t.string :description
      t.datetime :paid_at
      t.datetime :due_date
      t.datetime :issued_at

      t.timestamps
    end
  end
end
