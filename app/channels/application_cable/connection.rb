module ApplicationCable
  class Connection < ActionCable::Connection::Base
    # For a single-user app, all WebSocket connections are accepted.
    # Phase 6 will add authentication here.
    identified_by :connection_id

    def connect
      self.connection_id = SecureRandom.uuid
    end
  end
end
