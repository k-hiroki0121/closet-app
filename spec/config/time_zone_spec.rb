require "rails_helper"

# 「着た日」は日本の日付で数える。UTC のままだと、朝 9 時前は前日の日付になってしまう
RSpec.describe "タイムゾーン" do
  include ActiveSupport::Testing::TimeHelpers

  it "アプリのタイムゾーンは東京" do
    expect(Time.zone.name).to eq "Tokyo"
  end

  it "日本時間の 0 時台は、同じ日の日付として扱われる" do
    travel_to Time.zone.local(2026, 12, 17, 0, 30) do
      expect(Date.current).to eq Date.new(2026, 12, 17)
    end
  end
end
