RSpec.describe Employee do
  describe "validations" do
    let(:employee) { FactoryBot.build(:employee) }

    it "is valid with valid attributes" do
      expect(employee).to be_valid
    end

    it "requires an employee ID" do
      employee.employee_id = nil

      expect(employee).not_to be_valid
      expect(employee.errors[:employee_id]).to include("can't be blank")
    end

    it "requires a unique employee ID" do
      existing_employee = FactoryBot.create(:employee)
      employee.employee_id = existing_employee.employee_id

      expect(employee).not_to be_valid
      expect(employee.errors[:employee_id]).to include("has already been taken")
    end

    it "requires a name" do
      employee.name = nil

      expect(employee).not_to be_valid
      expect(employee.errors[:name]).to include("can't be blank")
    end

    it "requires a role" do
      employee.role = nil

      expect(employee).not_to be_valid
      expect(employee.errors[:role]).to include("can't be blank")
    end

    it "requires an email" do
      employee.email = nil

      expect(employee).not_to be_valid
      expect(employee.errors[:email]).to include("can't be blank")
    end

    it "requires a valid email format" do
      employee.email = "invalid-email"

      expect(employee).not_to be_valid
      expect(employee.errors[:email]).to include("is invalid")
    end
  end
end
