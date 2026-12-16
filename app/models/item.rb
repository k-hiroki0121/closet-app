class Item < ApplicationRecord
  include Garment

  belongs_to :user

  enum :status, { active: "active", retired: "retired" }, validate: true
end
