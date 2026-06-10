# frozen_string_literal: true

module BankAccounts
  class Broadcaster
    def self.broadcast_index_update_for(user)
      new(user).broadcast_index_update
    end

    def initialize(user)
      @user = user
    end

    def broadcast_index_update
      Turbo::StreamsChannel.broadcast_update_to(
        [ user, :bank_accounts ],
        target: "bank_accounts_list",
        partial: "bank_accounts/accounts_list",
        locals: { bank_accounts: bank_accounts }
      )
    end

    private

    attr_reader :user

    def bank_accounts
      user
        .bank_accounts
        .order(created_at: :desc)
        .page(1)
        .per(Rails.configuration.x.pagination.bank_accounts_per_page)
    end
  end
end
