import { Controller } from "@hotwired/stimulus"

// カテゴリを選ぶと、そのカテゴリのサブカテゴリだけが選べるようにする
export default class extends Controller {
  static targets = ["category", "subcategory"]
  // { "tops" => [["Tシャツ・カットソー", "tshirt"], ...], ... }
  static values = { options: Object }

  change() {
    const options = this.optionsValue[this.categoryTarget.value] || []
    const placeholder = new Option("選択してください", "")
    const choices = options.map(([label, value]) => new Option(label, value))
    this.subcategoryTarget.replaceChildren(placeholder, ...choices)
  }
}
