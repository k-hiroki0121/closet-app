import { Controller } from "@hotwired/stimulus"

// コーデに入れる服を、画像グリッドから選ぶ。選んだ数を表示し、カテゴリで表示を絞り込める
export default class extends Controller {
  static targets = ["card", "count", "category"]

  connect() {
    this.updateCount()
  }

  // カテゴリの選択に合わせて、カードの表示・非表示を切り替える(選択済みの服は、隠れても送信される)
  filter() {
    const category = this.categoryTarget.value
    this.cardTargets.forEach((card) => {
      const hidden = category !== "" && card.dataset.category !== category
      card.classList.toggle("hidden", hidden)
    })
  }

  updateCount() {
    const count = this.element.querySelectorAll('input[type="checkbox"]:checked').length
    this.countTarget.textContent = `${count}着を選択中`
  }
}
