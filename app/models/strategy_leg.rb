class StrategyLeg < ApplicationRecord
  INDICES         = %w[Nifty BankNifty FinNifty MidcapNifty Sensex Bankex].freeze
  SEGMENTS        = %w[futures options].freeze
  OPTION_TYPES    = %w[call put].freeze
  STRIKE_CRITERIA = %w[ATM ATM+1 ATM-1 ATM+2 ATM-2 ATM+3 ATM-3 ATM+4 ATM-4 ATM+5 ATM-5].freeze
  EXPIRY_TYPES    = %w[weekly monthly].freeze
  ACTIONS         = %w[buy sell].freeze
  PRODUCT_TYPES   = %w[MIS CNC NRML].freeze
  ORDER_TYPES     = %w[MARKET LIMIT SL SL-M].freeze

  belongs_to :strategy
  belongs_to :instrument, optional: true

  validates :action,   inclusion: { in: ACTIONS }
  validates :quantity, presence: true, numericality: { greater_than: 0, only_integer: true }

  # Abstract-leg validations (when no specific instrument is chosen)
  with_options if: :abstract? do
    validates :index_name, presence: true, inclusion: { in: INDICES }
    validates :segment,    presence: true, inclusion: { in: SEGMENTS }
  end

  validates :option_type,     inclusion: { in: OPTION_TYPES },    allow_blank: true
  validates :strike_criteria, inclusion: { in: STRIKE_CRITERIA }, allow_blank: true
  validates :expiry_type,     inclusion: { in: EXPIRY_TYPES },    allow_blank: true
  validates :order_type,      inclusion: { in: ORDER_TYPES },     allow_blank: true

  def abstract?
    instrument_id.nil?
  end

  def label
    return "#{instrument.symbol} (#{instrument.exchange})" if instrument_id.present?

    parts = [ index_name, strike_criteria ]
    parts << (segment == "futures" ? "FUT" : option_type&.upcase)
    parts << expiry_type&.capitalize
    parts.compact.join(" · ")
  end
end
