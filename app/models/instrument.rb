class Instrument < ApplicationRecord
  INSTRUMENT_TYPES = %w[equity futures options currency commodity index].freeze
  EXCHANGES = %w[NSE BSE NFO BFO MCX CDS].freeze

  has_many :watchlist_items, dependent: :destroy
  has_many :watchlists, through: :watchlist_items

  enum :instrument_type, INSTRUMENT_TYPES.index_by(&:itself), prefix: :kind

  validates :symbol, presence: true
  validates :name, presence: true
  validates :exchange, presence: true, inclusion: { in: EXCHANGES }
  validates :instrument_type, presence: true, inclusion: { in: INSTRUMENT_TYPES }
  validates :symbol, uniqueness: { scope: :exchange }

  scope :active, -> { where(active: true) }
  scope :equities, -> { where(instrument_type: "equity") }
  scope :by_exchange, ->(exchange) { where(exchange: exchange) }
  scope :search, ->(query) { where("symbol ILIKE :q OR name ILIKE :q", q: "%#{query}%") }

  def broker_token(broker_type)
    broker_tokens[broker_type.to_s]
  end

  def full_symbol
    "#{exchange}:#{symbol}"
  end
end
