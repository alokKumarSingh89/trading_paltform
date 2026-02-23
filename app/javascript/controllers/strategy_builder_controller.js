import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "legsList",
    "emptyHint",
    "segmentInput",
    "optionTypeInput",
    "actionInput",
    "productInput",
    "indexSelect",
    "strikeSelect",
    "lotsInput",
    "expirySelect",
    "optionOnlyField",
  ]

  connect() {
    this._syncAll()
  }

  // Handles all toggle-button groups via data-field / data-value
  setField(event) {
    const { field, value } = event.currentTarget.dataset
    const targetMap = {
      "segment":     "segmentInput",
      "option-type": "optionTypeInput",
      "action":      "actionInput",
      "product":     "productInput",
    }
    const inputTarget = this[`${targetMap[field]}Target`]
    if (inputTarget) inputTarget.value = value

    this._syncButtons(field, value)

    if (field === "segment") this._updateOptionVisibility(value)
  }

  addPosition() {
    const vals = this._readBuilderState()
    if (!vals.index_name) {
      alert("Please select an index.")
      return
    }

    const idx = Date.now().toString()
    const n   = this.legsListTarget.querySelectorAll("[data-leg-card]").length + 1

    this._appendHiddenInputs(idx, vals)
    this.legsListTarget.appendChild(this._buildCard(n, idx, vals))

    if (this.hasEmptyHintTarget) this.emptyHintTarget.classList.add("hidden")
  }

  removeLeg(event) {
    const card = event.currentTarget.closest("[data-leg-card]")
    const idx  = card.dataset.legIdx

    // For persisted legs, mark _destroy rather than removing inputs
    const hiddenContainer = this.legsListTarget.querySelector(`[data-leg-inputs="${idx}"]`)
    if (hiddenContainer) {
      const d = hiddenContainer.querySelector(`input[name$="[_destroy]"]`)
      if (d) d.value = "1"
    }

    card.remove()

    // Re-number remaining visible cards
    this.legsListTarget.querySelectorAll("[data-leg-card]").forEach((c, i) => {
      const lbl = c.querySelector("[data-leg-label]")
      if (lbl) lbl.textContent = `L${i + 1}`
    })

    if (this.hasEmptyHintTarget) {
      const visible = this.legsListTarget.querySelectorAll("[data-leg-card]").length
      this.emptyHintTarget.classList.toggle("hidden", visible > 0)
    }
  }

  // ─── Private ──────────────────────────────────────────────────────────────

  _readBuilderState() {
    const segment = this.segmentInputTarget.value || "options"
    return {
      index_name:      this.indexSelectTarget.value,
      segment,
      option_type:     segment === "futures" ? "" : (this.optionTypeInputTarget.value || "call"),
      action:          this.actionInputTarget.value || "sell",
      strike_criteria: this.strikeSelectTarget?.value || "ATM",
      quantity:        this.lotsInputTarget.value || "1",
      expiry_type:     this.expirySelectTarget.value || "weekly",
      leg_order:       this.legsListTarget.querySelectorAll("[data-leg-card]").length + 1,
      order_type:      "MARKET",
    }
  }

  _appendHiddenInputs(idx, vals) {
    const wrap = document.createElement("div")
    wrap.setAttribute("data-leg-inputs", idx)
    wrap.hidden = true

    Object.entries(vals).forEach(([k, v]) => {
      const inp = document.createElement("input")
      inp.type  = "hidden"
      inp.name  = `strategy[strategy_legs_attributes][${idx}][${k}]`
      inp.value = v ?? ""
      wrap.appendChild(inp)
    })

    const destroy   = document.createElement("input")
    destroy.type    = "hidden"
    destroy.name    = `strategy[strategy_legs_attributes][${idx}][_destroy]`
    destroy.value   = "0"
    wrap.appendChild(destroy)

    this.legsListTarget.appendChild(wrap)
  }

  _buildCard(n, idx, vals) {
    const isOptions   = vals.segment === "options"
    const actionCss   = vals.action === "buy"
      ? "bg-emerald-50 text-emerald-700 border-emerald-200"
      : "bg-red-50 text-red-700 border-red-200"
    const optTypeCss  = vals.option_type === "put"
      ? "bg-orange-50 text-orange-700 border-orange-200"
      : "bg-sky-50 text-sky-700 border-sky-200"
    const segBadge    = isOptions
      ? `<span class="inline-flex items-center px-2 py-0.5 rounded-md text-xs font-bold border ${optTypeCss}">${(vals.option_type || "call").toUpperCase()}</span>`
      : `<span class="inline-flex items-center px-2 py-0.5 rounded-md text-xs font-bold border bg-amber-50 text-amber-700 border-amber-200">FUT</span>`

    const div = document.createElement("div")
    div.setAttribute("data-leg-card", "")
    div.setAttribute("data-leg-idx", idx)
    div.className = "flex items-center gap-3 bg-white border border-gray-200 rounded-xl px-5 py-3 mb-2 hover:shadow-sm transition-shadow"

    div.innerHTML = `
      <span data-leg-label
            class="inline-flex items-center justify-center w-7 h-7 rounded-lg bg-sky-500 text-white text-xs font-bold shrink-0">L${n}</span>
      <span class="text-xs text-gray-500 shrink-0">Lots: <strong class="text-gray-900">${vals.quantity}</strong></span>
      <span class="inline-flex items-center px-2 py-0.5 rounded-md text-xs font-bold border ${actionCss}">${vals.action.toUpperCase()}</span>
      <span class="text-sm font-semibold text-gray-700 shrink-0">${vals.strike_criteria || "ATM"}</span>
      ${segBadge}
      <span class="text-xs text-gray-300">·</span>
      <span class="text-xs font-semibold text-gray-600 shrink-0">${vals.index_name}</span>
      <span class="text-xs text-gray-300">·</span>
      <span class="text-xs text-gray-400 shrink-0 capitalize">${vals.expiry_type}</span>
      <button type="button"
              data-action="strategy-builder#removeLeg"
              class="ml-auto p-1.5 text-gray-400 hover:text-red-500 hover:bg-red-50 rounded-lg transition-colors shrink-0">
        <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" d="M6 18 18 6M6 6l12 12"/>
        </svg>
      </button>
    `
    return div
  }

  _syncAll() {
    const defaults = [
      ["segment",     this.segmentInputTarget.value     || "options"],
      ["option-type", this.optionTypeInputTarget.value  || "call"],
      ["action",      this.actionInputTarget.value      || "sell"],
      ["product",     this.productInputTarget.value     || "intraday"],
    ]
    defaults.forEach(([field, value]) => this._syncButtons(field, value))
    this._updateOptionVisibility(this.segmentInputTarget.value || "options")
  }

  _syncButtons(field, activeValue) {
    this.element.querySelectorAll(`[data-field="${field}"]`).forEach(btn => {
      const active = btn.dataset.value === activeValue
      btn.classList.toggle("bg-sky-500", active)
      btn.classList.toggle("text-white",  active)
      btn.classList.toggle("bg-white",    !active)
      btn.classList.toggle("text-gray-600", !active)
    })
  }

  _updateOptionVisibility(segment) {
    const show = segment === "options"
    this.optionOnlyFieldTargets.forEach(el => el.classList.toggle("hidden", !show))
  }
}
