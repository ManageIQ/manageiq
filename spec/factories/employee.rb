FactoryBot.define do
  factory :employee do
    sequence(:employee_id) { |n| "EMP#{n.to_s.rjust(3, '0')}" }
    name { "Test Employee" }
    role { "Developer" }
    sequence(:email) { |n| "employee#{n}@example.com" }
  end
end
