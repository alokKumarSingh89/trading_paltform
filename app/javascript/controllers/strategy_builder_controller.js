import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    // Tabs
    "tabBtn", "tabInput",
    "timeBasedContent", "indicatorBasedContent",
    // Instrument picker
    "instrumentChips", "selectedIndexInput", "indexSelect",
    // Order settings
    "productInput", "daysInput", "dayBtn",
    // Legs
    "legsList", "emptyHint",
  ]

  connect() {
    this._syncProductButtons()
  }

  // ── Tabs ──────────────────────────────────────────────────────────────────

  switchTab(event) {
    const tab = event.currentTarget.dataset.tab
    this.tabInputTarget.value = tab

    this.tabBtnTargets.forEach(btn => {
      const active = btn.dataset.tab === tab
      btn.classList.toggle("text-indigo-600",      active)
      btn.classList.toggle("border-indigo-600",    active)
      btn.classList.toggle("border-b-2",           active)
      btn.classList.toggle("text-gray-500",        !active)
      btn.classList.toggle("border-transparent",   !active)
    })

    if (this.hasTimeBasedContentTarget)
      this.timeBasedContentTarget.classList.toggle("hidden", tab !== "time_based")
    if (this.hasIndicatorBasedContentTarget)
      this.indicatorBasedContentTarget.classList.toggle("hidden", tab !== "indicator_based")
  }

  // ── Instrument picker ─────────────────────────────────────────────────────

  addInstrument() {
    const idx = this.indexSelectTarget.value
    if (!idx) return

    this.selectedIndexInputTarget.value = idx

    // Replace chips with single chip
    this.instrumentChipsTarget.innerHTML = this._buildChipHTML(idx)

    // Update index_name on all existing leg cards
    this.legsListTarget.querySelectorAll("[data-leg-index-name]").forEach(inp => {
      inp.value = idx
    })
  }

  removeInstrument(event) {
    event.currentTarget.closest("[data-chip-value]")?.remove()
    this.selectedIndexInputTarget.value = ""
  }

  _buildChipHTML(idx) {
    return `
      <div class="inline-flex items-center gap-2 bg-indigo-50 border border-indigo-200 rounded-xl px-3 py-2"
           data-chip-value="${this._esc(idx)}">
        <span class="text-sm font-semibold text-indigo-700">${this._esc(idx)}</span>
        <span class="text-[10px] font-bold text-indigo-400 bg-indigo-100 px-1.5 py-0.5 rounded-md">NSE</span>
        <button type="button"
                data-action="strategy-builder#removeInstrument"
                class="text-indigo-300 hover:text-indigo-600 transition-colors ml-0.5">
          <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" stroke-width="2.5" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" d="M6 18 18 6M6 6l12 12"/>
          </svg>
        </button>
      </div>`
  }

  // ── Product type (MIS/CNC/BTST) ───────────────────────────────────────────

  setField(event) {
    const { field, value } = event.currentTarget.dataset
    if (field === "product") {
      this.productInputTarget.value = value
      this._syncProductButtons()
    }
  }

  _syncProductButtons() {
    const active = this.productInputTarget.value || "intraday"
    this.element.querySelectorAll("[data-field='product']").forEach(btn => {
      const on = btn.dataset.value === active
      btn.classList.toggle("bg-white",    on)
      btn.classList.toggle("text-gray-900", on)
      btn.classList.toggle("shadow-sm",   on)
      btn.classList.toggle("text-gray-500", !on)
    })
  }

  // ── Day of week ───────────────────────────────────────────────────────────

  toggleDay(event) {
    const btn  = event.currentTarget
    const day  = btn.dataset.day
    const days = this.daysInputTarget.value.split(",").map(d => d.trim()).filter(Boolean)
    const idx  = days.indexOf(day)

    if (idx > -1) {
      days.splice(idx, 1)
      btn.classList.remove("bg-[#0d1b3e]", "text-white", "shadow-sm")
      btn.classList.add("bg-gray-100", "text-gray-500")
    } else {
      days.push(day)
      btn.classList.remove("bg-gray-100", "text-gray-500")
      btn.classList.add("bg-[#0d1b3e]", "text-white", "shadow-sm")
    }

    this.daysInputTarget.value = days.join(",")
  }

  // ── Leg management ────────────────────────────────────────────────────────

  addLeg() {
    const template = document.getElementById("leg-card-template")
    if (!template) return

    const idx = Date.now().toString()
    const html = template.innerHTML.replaceAll("LEG_IDX", idx)
    const wrap = document.createElement("div")
    wrap.innerHTML = html
    const card = wrap.firstElementChild

    // Inject selected index into the new leg
    const indexInput = card.querySelector("[data-leg-index-name]")
    if (indexInput && this.hasSelectedIndexInputTarget) {
      indexInput.value = this.selectedIndexInputTarget.value || ""
    }

    this.legsListTarget.appendChild(card)
    this.emptyHintTarget?.classList.add("hidden")
  }

  removeLeg(event) {
    const card = event.currentTarget.closest("[data-leg-card]")
    if (!card) return

    const idInput = card.querySelector("input[name*='[id]']")
    if (idInput) {
      // Persisted leg → mark _destroy = 1 and hide
      const destroyInput = card.querySelector("[data-destroy-input]")
      if (destroyInput) destroyInput.value = "1"
      card.style.display = "none"
    } else {
      card.remove()
    }

    this._checkEmptyHint()
  }

  duplicateLeg(event) {
    const source = event.currentTarget.closest("[data-leg-card]")
    const template = document.getElementById("leg-card-template")
    if (!source || !template) return

    const idx  = Date.now().toString()
    const html = template.innerHTML.replaceAll("LEG_IDX", idx)
    const wrap = document.createElement("div")
    wrap.innerHTML = html
    const copy = wrap.firstElementChild

    // Copy scalar field values
    const FIELDS = ["quantity", "expiry_type", "strike_criteria", "stop_loss_pct", "take_profit_pct", "index_name"]
    FIELDS.forEach(field => {
      const src = source.querySelector(`[name*="[${field}]"]`)
      const tgt = copy.querySelector(`[name*="[${field}]"]`)
      if (src && tgt) tgt.value = src.value
    })

    // Copy action + visual toggle
    const srcAction = source.querySelector("[data-leg-action-input]")?.value || "sell"
    const tgtActionInput = copy.querySelector("[data-leg-action-input]")
    if (tgtActionInput) {
      tgtActionInput.value = srcAction
      this._applyLegAction(copy, srcAction)
    }

    // Copy option_type + visual toggle
    const srcOptionType = source.querySelector("[data-leg-option-type-input]")?.value || "call"
    const tgtOptionTypeInput = copy.querySelector("[data-leg-option-type-input]")
    if (tgtOptionTypeInput) {
      tgtOptionTypeInput.value = srcOptionType
      this._applyOptionType(copy, srcOptionType)
    }

    source.after(copy)
    this.emptyHintTarget?.classList.add("hidden")
  }

  // ── Per-leg toggle: BUY / SELL ────────────────────────────────────────────

  setLegAction(event) {
    const card = event.currentTarget.closest("[data-leg-card]")
    if (!card) return
    const value = event.currentTarget.dataset.value
    const actionInput = card.querySelector("[data-leg-action-input]")
    if (actionInput) actionInput.value = value
    this._applyLegAction(card, value)
  }

  _applyLegAction(card, value) {
    const sell = card.querySelector(".leg-sell-btn")
    const buy  = card.querySelector(".leg-buy-btn")
    if (!sell || !buy) return

    if (value === "sell") {
      sell.classList.remove("bg-white", "text-gray-400", "hover:text-red-400")
      sell.classList.add("bg-red-500", "text-white")
      buy.classList.remove("bg-emerald-500", "text-white")
      buy.classList.add("bg-white", "text-gray-400", "hover:text-emerald-400")
    } else {
      buy.classList.remove("bg-white", "text-gray-400", "hover:text-emerald-400")
      buy.classList.add("bg-emerald-500", "text-white")
      sell.classList.remove("bg-red-500", "text-white")
      sell.classList.add("bg-white", "text-gray-400", "hover:text-red-400")
    }
  }

  // ── Per-leg toggle: CE / PE ───────────────────────────────────────────────

  setOptionType(event) {
    const card = event.currentTarget.closest("[data-leg-card]")
    if (!card) return
    const value = event.currentTarget.dataset.value
    const input = card.querySelector("[data-leg-option-type-input]")
    if (input) input.value = value
    this._applyOptionType(card, value)
  }

  _applyOptionType(card, value) {
    const ce = card.querySelector(".leg-ce-btn")
    const pe = card.querySelector(".leg-pe-btn")
    if (!ce || !pe) return

    if (value === "call") {
      ce.classList.remove("bg-white", "text-gray-400", "hover:text-blue-400")
      ce.classList.add("bg-blue-500", "text-white")
      pe.classList.remove("bg-orange-500", "text-white")
      pe.classList.add("bg-white", "text-gray-400", "hover:text-orange-400")
    } else {
      pe.classList.remove("bg-white", "text-gray-400", "hover:text-orange-400")
      pe.classList.add("bg-orange-500", "text-white")
      ce.classList.remove("bg-blue-500", "text-white")
      ce.classList.add("bg-white", "text-gray-400", "hover:text-blue-400")
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  _checkEmptyHint() {
    if (!this.hasEmptyHintTarget) return
    const visible = this.legsListTarget.querySelectorAll("[data-leg-card]:not([style*='display: none'])").length
    this.emptyHintTarget.classList.toggle("hidden", visible > 0)
  }

  _esc(str) {
    return String(str)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
  }
}
