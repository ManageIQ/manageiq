class Employee < ApplicationRecord
  validates :employee_id, :presence => true, :uniqueness => true
  validates :name, :presence => true
  validates :role, :presence => true
  validates :email, :presence => true
  validates :email, :format => { :with => URI::MailTo::EMAIL_REGEXP }
end
