class CreateOperationExports < ActiveRecord::Migration[8.1]
  def change
    create_table :operation_exports do |t|
      t.timestamps
    end
  end
end
