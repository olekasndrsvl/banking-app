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
        target: "bank_accounts",
        partial: "bank_accounts/accounts_list",
        locals: { bank_accounts: user.bank_accounts }
      )
    end

    private

    attr_reader :user
  end
end
