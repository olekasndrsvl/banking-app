module ApplicationHelper
  def turbo_flash_stream
    turbo_stream.update("flash", partial: "layouts/flash")
  end
end
