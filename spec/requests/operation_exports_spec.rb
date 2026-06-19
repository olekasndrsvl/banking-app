require "rails_helper"

RSpec.describe "OperationExports", type: :request do
  let(:ivan) { FactoryBot.create(:user, name: "Ivan Ivanov") }
  let(:petr) { FactoryBot.create(:user, name: "Petr Petrov") }

  describe "GET /operation_exports" do
    it "redirects guest to sign in page" do
      get operation_exports_path

      expect(response).to redirect_to(new_session_path)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "renders exports for current user" do
        export = FactoryBot.create(:operation_export, user: ivan)
        FactoryBot.create(:operation_export, user: petr)

        get operation_exports_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(I18n.t("operation_exports.index.title"))
        expect(response.body).to include(I18n.t("activerecord.operation_export.statuses.pending"))
        expect(response.body.scan(I18n.t("activerecord.operation_export.report_types.operations_history")).size).to eq(1)
        expect(response.body).to include(I18n.l(export.created_at, format: :short))
      end

      it "paginates current user exports" do
        old_export = create_failed_export(error_message: "Old export", created_at: 10.years.ago)
        latest_export = nil

        10.times do |index|
          latest_export = create_failed_export(
            error_message: "New export #{index}",
            created_at: Time.zone.local(2030, 1, 1) + index.seconds
          )
        end

        get operation_exports_path

        expect(response.body).to include(latest_export.error_message)
        expect(response.body).not_to include(old_export.error_message)

        get operation_exports_path, params: { page: 2 }

        expect(response.body).to include(old_export.error_message)
      end
    end
  end

  describe "POST /operation_exports" do
    before { sign_in(ivan) }

    it "creates export and enqueues generation job" do
      expect(OperationExportJob).to receive(:perform_later).with(kind_of(Integer))

      expect do
        post operation_exports_path, params: {
          period_from: Date.yesterday.to_s,
          period_to: Date.current.to_s
        }
      end.to change(OperationExport, :count).by(1)

      export = OperationExport.order(:created_at).last

      expect(response).to redirect_to(operation_exports_path)
      expect(export.user).to eq(ivan)
      expect(export).to be_pending
      expect(export.period_from.to_date).to eq(Date.yesterday)
      expect(export.period_to.to_date).to eq(Date.current)
    end
  end

  describe "GET /operation_exports/:id" do
    it "redirects guest to sign in page" do
      export = completed_export(user: ivan)

      get operation_export_path(export)

      expect(response).to redirect_to(new_session_path)
    end

    context "when user is authenticated" do
      before { sign_in(ivan) }

      it "downloads completed export for current user" do
        export = completed_export(user: ivan, body: "id,amount\n1,100\n")

        get operation_export_path(export)

        expect(response).to have_http_status(:ok)
        expect(response.headers["Content-Disposition"]).to include("attachment")
        expect(response.headers["Content-Disposition"]).to include("operations.csv")
        expect(response.body).to eq("id,amount\n1,100\n")
      end

      it "does not allow access to another user's export" do
        export = completed_export(user: petr)

        get operation_export_path(export)

        expect(response).to have_http_status(:not_found)
      end

      it "does not download pending export" do
        export = FactoryBot.create(:operation_export, user: ivan)

        get operation_export_path(export)

        expect(response).to redirect_to(operation_exports_path)
        expect(flash[:alert]).to eq(I18n.t("operation_exports.show.not_ready"))
      end
    end
  end

  def completed_export(user:, body: "csv")
    FactoryBot.create(
      :operation_export,
      user: user,
      status: :completed,
      completed_at: Time.current
    ).tap do |export|
      export.file.attach(
        io: StringIO.new(body),
        filename: "operations.csv",
        content_type: "text/csv"
      )
    end
  end

  def create_failed_export(error_message:, created_at:)
    FactoryBot.create(
      :operation_export,
      user: ivan,
      status: :failed,
      trigger_type: :manual,
      report_type: :operations_history,
      error_message: error_message,
      created_at: created_at
    )
  end
end
