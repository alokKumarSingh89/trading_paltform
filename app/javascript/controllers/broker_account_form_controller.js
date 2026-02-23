import { Controller } from "@hotwired/stimulus"

// Per-broker credential field definitions
// Each entry lists the fields shown when that broker is selected.
const BROKER_CONFIG = {
  zerodha: {
    label: "Zerodha Kite Connect",
    authType: "oauth",
    hint: "Get your API Key & Secret from <a href='https://developers.kite.trade' target='_blank' class='underline'>developers.kite.trade</a>. After saving, click Connect to complete the OAuth login.",
    fields: ["apiKey", "apiSecret"],
  },
  upstox: {
    label: "Upstox",
    authType: "oauth",
    hint: "Get your API Key & Secret from <a href='https://developer.upstox.com' target='_blank' class='underline'>developer.upstox.com</a>. After saving, click Connect to complete the OAuth login.",
    fields: ["apiKey", "apiSecret"],
  },
  angel_one: {
    label: "Angel One SmartAPI",
    authType: "oauth",
    hint: "Get your API Key from <a href='https://smartapi.angelbroking.com' target='_blank' class='underline'>smartapi.angelbroking.com</a>. Use your trading password as the API Secret.",
    fields: ["apiKey", "apiSecret"],
  },
  fyers: {
    label: "Fyers API",
    authType: "oauth",
    hint: "Get your API credentials from <a href='https://myapi.fyers.in' target='_blank' class='underline'>myapi.fyers.in</a>. After saving, click Connect to complete the OAuth login.",
    fields: ["apiKey", "apiSecret"],
  },
  dhan: {
    label: "Dhan HQ",
    authType: "direct",
    hint: "Log into <a href='https://web.dhan.co' target='_blank' class='underline'>web.dhan.co</a> → My Profile → Access DhanHQ APIs → Generate Access Token (valid 24 hrs). Paste both values below.",
    fields: ["clientId", "accessToken"],
  },
}

export default class extends Controller {
  static targets = [
    "brokerSelect",
    "hintBox",
    // OAuth fields
    "apiKeyField",
    "apiSecretField",
    // Dhan direct fields
    "clientIdField",
    "accessTokenField",
  ]

  connect() {
    this._update()
  }

  brokerChanged() {
    this._update()
  }

  // ─── Private ──────────────────────────────────────────────────────────────

  _update() {
    const broker = this.brokerSelectTarget.value
    const config = BROKER_CONFIG[broker]

    // Show/hide hint
    if (this.hasHintBoxTarget) {
      if (config) {
        this.hintBoxTarget.innerHTML = config.hint
        this.hintBoxTarget.classList.remove("hidden")
      } else {
        this.hintBoxTarget.classList.add("hidden")
      }
    }

    const fields = config?.fields ?? []

    this._toggle(this.apiKeyFieldTarget,      fields.includes("apiKey"))
    this._toggle(this.apiSecretFieldTarget,   fields.includes("apiSecret"))
    this._toggle(this.clientIdFieldTarget,    fields.includes("clientId"))
    this._toggle(this.accessTokenFieldTarget, fields.includes("accessToken"))
  }

  _toggle(el, visible) {
    el.classList.toggle("hidden", !visible)
    // Disable hidden inputs so they are not validated / submitted when blank
    el.querySelectorAll("input").forEach(input => {
      input.disabled = !visible
    })
  }
}
