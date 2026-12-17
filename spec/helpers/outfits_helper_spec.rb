require "rails_helper"

RSpec.describe OutfitsHelper, type: :helper do
  describe "#calendar_weeks" do
    it "日曜始まりで、1週間(7日)ずつに分けて返す" do
      weeks = helper.calendar_weeks(Date.new(2026, 12, 1))

      expect(weeks).to all(satisfy { |week| week.size == 7 })
      expect(weeks).to all(satisfy { |week| week.first.sunday? })
    end

    it "月の1日を含む週の日曜日から、月末を含む週の土曜日まで" do
      weeks = helper.calendar_weeks(Date.new(2026, 12, 1))

      expect(weeks.first.first).to eq Date.new(2026, 11, 29)
      expect(weeks.last.last).to eq Date.new(2027, 1, 2)
    end

    it "月がちょうど4週間(日曜始まりの2月)なら4行になる" do
      expect(helper.calendar_weeks(Date.new(2026, 2, 1)).size).to eq 4
    end

    it "日付は途切れず、1日ずつ並ぶ" do
      days = helper.calendar_weeks(Date.new(2026, 12, 1)).flatten

      expect(days.each_cons(2)).to all(satisfy { |a, b| b == a + 1 })
    end
  end

  describe "#month_param" do
    it "年-月の形式にする" do
      expect(helper.month_param(Date.new(2026, 3, 15))).to eq "2026-03"
    end
  end
end
