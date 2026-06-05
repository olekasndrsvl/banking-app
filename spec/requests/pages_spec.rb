require "rails_helper"

RSpec.describe "Pages", type: :request do
  describe "GET /" do
    it "renders landing page for guest" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("pages.index.hero.title"))
      expect(response.body).to include(I18n.t("pages.index.actions.sign_up"))
      expect(response.body).to include(I18n.t("pages.index.actions.sign_in"))
    end

    it "renders account call to action for authenticated user" do
      sign_in(users(:one))

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("pages.index.hero.title"))
      expect(response.body).to include(I18n.t("pages.index.actions.accounts"))
    end
  end
end
