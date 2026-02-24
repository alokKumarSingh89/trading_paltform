import { Controller } from "@hotwired/stimulus"

const BROKERS = {
  zerodha: {
    name: "Zerodha",
    subtitle: "Kite Connect v3",
    bgColor: "bg-purple-600",
    initial: "Z",
    authType: "oauth",
  },
  upstox: {
    name: "Upstox",
    subtitle: "Upstox API v2",
    bgColor: "bg-blue-600",
    initial: "UP",
    authType: "oauth",
  },
  angel_one: {
    name: "Angel One",
    subtitle: "SmartAPI",
    bgColor: "bg-orange-500",
    initial: "A",
    authType: "oauth",
  },
  fyers: {
    name: "Fyers",
    subtitle: "Fyers API v3",
    bgColor: "bg-red-600",
    initial: "F",
    authType: "oauth",
  },
  dhan: {
    name: "Dhan HQ",
    subtitle: "DhanHQ API v2",
    bgColor: "bg-teal-600",
    initial: "D",
    authType: "direct",
  },
}

export default class extends Controller {
  static targets = [
    "card",
    "searchInput",
    "cardWrapper",
    "emptyState",
    "formArea",
    "brokerTypeInput",
    "brokerAvatar",
    "brokerInitial",
    "brokerName",
    "brokerSubtitle",
    "youtubeLinkText",
    "accountNameInput",
    "apiKeyField",
    "apiSecretField",
    "clientIdField",
    "accessTokenField",
    "redirectUrlSection",
    "redirectUrlText",
    "copyBtn",
  ]

  static values = { callbackBase: String }

  connect() {
    // Nothing pre-selected on fresh load
  }

  search(event) {
    const query = event.target.value.toLowerCase().trim()
    this.cardWrapperTargets.forEach(wrapper => {
      const name = wrapper.dataset.brokerName.toLowerCase()
      wrapper.classList.toggle("hidden", query.length > 0 && !name.includes(query))
    })
  }

  select(event) {
    const card = event.currentTarget
    const brokerType = card.dataset.brokerType
    const config = BROKERS[brokerType]
    if (!config) return

    // Highlight selected card
    this.cardTargets.forEach(c => {
      const isActive = c.dataset.brokerType === brokerType
      c.classList.toggle("ring-2", isActive)
      c.classList.toggle("ring-indigo-500", isActive)
      c.classList.toggle("ring-offset-2", isActive)
      c.classList.toggle("bg-indigo-50", isActive)
    })

    // Update broker header
    this.brokerTypeInputTarget.value = brokerType
    this.brokerNameTarget.textContent = config.name
    this.brokerSubtitleTarget.textContent = config.subtitle
    this.youtubeLinkTextTarget.textContent = `How to add ${config.name} broker?`
    this.brokerInitialTarget.textContent = config.initial

    // Reset avatar classes and apply brand colour
    const avatar = this.brokerAvatarTarget
    avatar.className = `w-12 h-12 rounded-full flex items-center justify-center text-white font-bold text-sm flex-shrink-0 ${config.bgColor}`

    // Toggle credential fields
    const isDirect = config.authType === "direct"
    this._show(this.apiKeyFieldTarget,       !isDirect)
    this._show(this.apiSecretFieldTarget,    !isDirect)
    this._show(this.clientIdFieldTarget,     isDirect)
    this._show(this.accessTokenFieldTarget,  isDirect)
    this._show(this.redirectUrlSectionTarget, !isDirect)

    // Update redirect URL
    if (!isDirect && this.hasRedirectUrlTextTarget) {
      const base = this.callbackBaseValue || window.location.origin
      this.redirectUrlTextTarget.textContent = `${base}/broker_accounts/${brokerType}/callback`
    }

    // Show form
    this.emptyStateTarget.classList.add("hidden")
    this.formAreaTarget.classList.remove("hidden")

    // Focus account name
    if (this.hasAccountNameInputTarget) {
      this.accountNameInputTarget.focus()
    }
  }

  copyUrl(event) {
    const url = this.redirectUrlTextTarget.textContent
    navigator.clipboard.writeText(url).then(() => {
      const btn = event.currentTarget
      const original = btn.innerHTML
      btn.innerHTML = `<svg class="w-4 h-4 text-emerald-500" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" d="M4.5 12.75l6 6 9-13.5"/></svg>`
      setTimeout(() => { btn.innerHTML = original }, 1500)
    })
  }

  _show(el, visible) {
    el.classList.toggle("hidden", !visible)
    el.querySelectorAll("input").forEach(i => { i.disabled = !visible })
  }
}
