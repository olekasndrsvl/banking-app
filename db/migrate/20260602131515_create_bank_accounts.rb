class CreateBankAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :bank_accounts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :account_number, null: false
      t.string :account_type, null: false
      t.decimal :balance, precision: 15, scale: 2, null: false, default: 0
      t.string :status, null: false

      t.timestamps
    end
    add_index :bank_accounts, :account_number, unique: true
  end
end
