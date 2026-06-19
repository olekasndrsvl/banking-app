require "rails_helper"

RSpec.describe User, type: :model do
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }
  let(:anna) { FactoryBot.create(:user, :inactive, name: "Anna Smirnova") }

  describe "callbacks" do
    it "normalizes email before validation" do
      user = build_user(email: "  IVAN.NEW@EXAMPLE.COM  ", phone_number: "79000000004")

      user.valid?

      expect(user.email).to eq("ivan.new@example.com")
    end

    it "normalizes phone before validation" do
      user = build_user(email: "phone@example.com", phone_number: "+8 (900) 000-00-04")

      user.valid?

      expect(user.phone_number).to eq("79000000004")
    end

    it "sets default status before validation" do
      user = build_user(email: "status@example.com", phone_number: "79000000005")

      user.valid?

      expect(user.status).to eq("active")
    end
  end

  describe ".active" do
    it "returns only active users" do
      active_users = described_class.active

      expect(active_users).to include(ivan)
      expect(active_users).not_to include(anna)
    end
  end

  describe "#active?" do
    it "checks status" do
      expect(ivan).to be_active
      expect(anna).not_to be_active
    end
  end

  describe "#human_status" do
    it "returns localized status" do
      expect(ivan.human_status).to eq(I18n.t("activerecord.user.statuses.active"))
    end
  end

  def build_user(email:, phone_number:)
    described_class.new(
      name: "Test User",
      address: "Moscow",
      email: email,
      phone_number: phone_number,
      password: "password"
    )
  end
end
