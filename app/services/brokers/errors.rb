module Brokers
  # Namespace module — Zeitwerk expects this file to define Brokers::Errors.
  module Errors
    class BrokerError < StandardError
      attr_reader :broker_type, :code

      def initialize(message, broker_type: nil, code: nil)
        super(message)
        @broker_type = broker_type
        @code = code
      end
    end

    class AuthError < BrokerError; end
    class RateLimitError < BrokerError; end
    class OrderError < BrokerError; end
    class TokenExpiredError < AuthError; end
    class InstrumentNotFoundError < BrokerError; end
  end

  # Top-level aliases so callers can use Brokers::BrokerError etc.
  BrokerError            = Errors::BrokerError
  AuthError              = Errors::AuthError
  RateLimitError         = Errors::RateLimitError
  OrderError             = Errors::OrderError
  TokenExpiredError      = Errors::TokenExpiredError
  InstrumentNotFoundError = Errors::InstrumentNotFoundError
end
