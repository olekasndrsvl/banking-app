FactoryBot.define do
  factory :operation_export do
    association :user
    status { "pending" }
    trigger_type { "manual" }
    report_type { "operations_history" }
    period_from { 30.days.ago.beginning_of_day }
    period_to { Time.current }

    trait :pending do
      status { "pending" }
    end

    trait :processing do
      status { "processing" }
    end

    trait :completed do
      status { "completed" }
      completed_at { Time.current }
    end

    trait :failed do
      status { "failed" }
      error_message { Faker::Lorem.sentence }
    end
  end
end
