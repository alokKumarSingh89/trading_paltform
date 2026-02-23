import { createConsumer } from "@rails/actioncable"

// Create and export an ActionCable consumer connected to /cable.
// The URL matches config/cable.yml and the Solid Cable adapter.
export default createConsumer()
