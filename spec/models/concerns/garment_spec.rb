require "rails_helper"

RSpec.describe Garment do
  describe ".season_of" do
    {
      "2026-03-01" => "spring", "2026-05-31" => "spring",
      "2026-06-01" => "summer", "2026-08-31" => "summer",
      "2026-09-01" => "autumn", "2026-11-30" => "autumn",
      "2026-12-01" => "winter", "2026-01-31" => "winter", "2026-02-28" => "winter"
    }.each do |date, season|
      it "#{date} は #{season}" do
        expect(Garment.season_of(Date.parse(date))).to eq season
      end
    end

    it "返す季節は、Garment::SEASONS のどれか" do
      seasons = (1..12).map { |month| Garment.season_of(Date.new(2026, month, 15)) }

      expect(seasons.uniq).to match_array(Garment::SEASONS)
    end
  end
end
