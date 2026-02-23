import { Controller } from "@hotwired/stimulus"
import consumer from "../channels/consumer"

// Connects to MarketDataChannel and updates LTP/change/volume cells in real time.
// Usage:
//   <tr data-controller="live-quote"
//       data-live-quote-instrument-id-value="123">
//     <td data-live-quote-target="ltp"></td>
//     <td data-live-quote-target="change"></td>
//     <td data-live-quote-target="volume"></td>
//   </tr>
export default class extends Controller {
  static values = { instrumentId: Number }
  static targets = ["ltp", "change", "volume"]

  connect() {
    this.subscription = consumer.subscriptions.create(
      { channel: "MarketDataChannel", instrument_id: this.instrumentIdValue },
      { received: (data) => this.updateQuote(data) }
    )
  }

  disconnect() {
    this.subscription?.unsubscribe()
  }

  updateQuote(data) {
    if (this.hasLtpTarget && data.ltp != null) {
      this.ltpTarget.textContent = this.formatPrice(data.ltp)
      this.ltpTarget.className = this.ltpTarget.className
        .replace(/text-(green|red|gray|emerald)-[0-9]+/, "")
        .trim() + " text-gray-900 font-mono tabular-nums"
    }

    if (this.hasChangeTarget && data.change_percent != null) {
      const pct = data.change_percent
      const sign = pct >= 0 ? "+" : ""
      const color = pct > 0 ? "text-emerald-600" : pct < 0 ? "text-red-600" : "text-gray-400"
      this.changeTarget.textContent = `${sign}${pct.toFixed(2)}%`
      this.changeTarget.className = this.changeTarget.className
        .replace(/text-(green|red|gray|emerald)-[0-9]+/, "")
        .trim() + ` ${color} font-mono tabular-nums text-sm`
    }

    if (this.hasVolumeTarget && data.volume != null) {
      this.volumeTarget.textContent = this.formatVolume(data.volume)
    }
  }

  formatPrice(price) {
    return new Intl.NumberFormat("en-IN", {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2
    }).format(price)
  }

  formatVolume(volume) {
    if (volume >= 10_000_000) return (volume / 10_000_000).toFixed(1) + "Cr"
    if (volume >= 100_000)    return (volume / 100_000).toFixed(1) + "L"
    if (volume >= 1_000)      return (volume / 1_000).toFixed(1) + "K"
    return String(volume)
  }
}
