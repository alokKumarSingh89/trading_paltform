class Strategy < ApplicationRecord
  STRATEGY_TYPES = %w[algo manual paper].freeze

  validates :name, presence: true
  validates :strategy_type, inclusion: { in: STRATEGY_TYPES }

  scope :active_strategies, -> { where(active: true) }

  def active?
    active
  end
end
