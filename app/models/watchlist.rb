class Watchlist < ApplicationRecord
  has_many :watchlist_items, -> { order(:position) }, dependent: :destroy, inverse_of: :watchlist
  has_many :instruments, through: :watchlist_items

  validates :name, presence: true, length: { maximum: 50 }

  default_scope { order(:position) }
end
