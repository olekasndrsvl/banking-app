require "rails_helper"

RSpec.describe "Pages", type: :request do
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }

  describe "GET /" do
    it "renders landing page for guest" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(I18n.t("pages.index.hero.title"))
      expect(response.body).to include(I18n.t("pages.index.actions.sign_up"))
      expect(response.body).to include(I18n.t("pages.index.actions.sign_in"))
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "renders account call to action" do
        get root_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(I18n.t("pages.index.hero.title"))
        expect(response.body).to include(I18n.t("pages.index.actions.accounts"))
      end
    end
  end
end
