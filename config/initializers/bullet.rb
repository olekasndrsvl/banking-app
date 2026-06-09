# frozen_string_literal: true

if defined?(Bullet)
  Bullet.add_safelist(
    type: :unused_eager_loading,
    class_name: "OperationExport",
    association: :file_attachment
  )
end
