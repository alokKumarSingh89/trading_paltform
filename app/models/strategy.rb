class Strategy < ApplicationRecord
  STRATEGY_TYPES = %w[algo manual paper].freeze
  PRODUCT_TYPES  = %w[intraday positional btst].freeze

  belongs_to :broker_account, optional: true
  has_many :strategy_legs,   -> { order(:leg_order) }, dependent: :destroy, inverse_of: :strategy
  has_many :strategy_trades, dependent: :destroy

  accepts_nested_attributes_for :strategy_legs,
    allow_destroy: true, reject_if: :all_blank

  validates :name,          presence: true
  validates :strategy_type, inclusion: { in: STRATEGY_TYPES }
  validates :product_type,  inclusion: { in: PRODUCT_TYPES }

  scope :active_strategies, -> { where(active: true) }

  def active?
    active
  end
end
