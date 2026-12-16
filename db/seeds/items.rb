# 開発用の服
user = User.find_by!(email_address: DEV_EMAIL)

ALL = Garment::SEASONS

SAMPLE_ITEMS = [
  # トップス
  { name: "白Tシャツ",              category: "tops",      subcategory: "tshirt",       color: "white",  seasons: %w[spring summer],        brand: "UNIQLO",         price: 1500,  purchased_on: "2025-04-10" },
  { name: "黒Tシャツ",              category: "tops",      subcategory: "tshirt",       color: "black",  seasons: %w[spring summer],        brand: "UNIQLO",         price: 1500,  purchased_on: "2025-04-10" },
  { name: "ボーダーカットソー",      category: "tops",      subcategory: "tshirt",       color: "navy",   seasons: %w[spring autumn],        brand: "MUJI",           price: 2990 },
  { name: "白シャツ",               category: "tops",      subcategory: "shirt",        color: "white",  seasons: %w[spring summer autumn], brand: "BEAMS",          price: 8800,  purchased_on: "2024-09-01" },
  { name: "ストライプシャツ",        category: "tops",      subcategory: "shirt",        color: "blue",   seasons: %w[spring autumn],        brand: "BEAMS",          price: 7800 },
  { name: "ネイビーのポロシャツ",    category: "tops",      subcategory: "polo",         color: "navy",   seasons: %w[summer],               brand: "Lacoste",        price: 12000, purchased_on: "2025-06-15" },
  { name: "ネイビーのニット",        category: "tops",      subcategory: "knit",         color: "navy",   seasons: %w[autumn winter],        brand: "GU",             price: 2900,  purchased_on: "2024-11-20" },
  { name: "ベージュのニット",        category: "tops",      subcategory: "knit",         color: "beige",  seasons: %w[autumn winter],        brand: "UNIQLO",         price: 3990 },
  { name: "グレーのベスト",          category: "tops",      subcategory: "vest",         color: "gray",   seasons: %w[spring autumn winter], brand: "SHIPS",          price: 9800 },
  { name: "グレーのパーカー",        category: "tops",      subcategory: "hoodie",       color: "gray",   seasons: %w[spring autumn winter], brand: "Champion",       price: 8500,  purchased_on: "2024-10-05" },
  { name: "黒のスウェット",          category: "tops",      subcategory: "sweat",        color: "black",  seasons: %w[autumn winter],        brand: "Champion",       price: 7800 },
  { name: "ベージュのカーディガン",   category: "tops",      subcategory: "cardigan",     color: "beige",  seasons: %w[spring autumn],        brand: "UNIQLO",         price: 3990 },
  { name: "青のジャージ",            category: "tops",      subcategory: "jersey",       color: "blue",   seasons: %w[spring autumn],        brand: "adidas",         price: 8900 },
  { name: "白のタンクトップ",        category: "tops",      subcategory: "tank",         color: "white",  seasons: %w[summer],               brand: nil,              price: 1200 },
  { name: "紫のカットソー",            category: "tops",      subcategory: "tshirt",       color: "purple", seasons: %w[spring summer],        brand: nil,              price: 2500 },
  { name: "オレンジのパーカー",        category: "tops",      subcategory: "hoodie",       color: "orange", seasons: %w[spring autumn],        brand: nil,              price: 5900 },
  { name: "古着の柄シャツ",          category: "tops",      subcategory: "other",        color: "other",  seasons: %w[spring summer],        brand: nil,              price: nil,   memo: "古着屋で購入。柄が多色" },
  # ボトムス
  { name: "インディゴデニム",        category: "bottoms",   subcategory: "denim",        color: "blue",   seasons: ALL,                      brand: "Levi's",         price: 12800, purchased_on: "2024-03-01" },
  { name: "黒のデニム",              category: "bottoms",   subcategory: "denim",        color: "black",  seasons: ALL,                      brand: "Levi's",         price: 11800 },
  { name: "ベージュのチノパン",      category: "bottoms",   subcategory: "chino",        color: "beige",  seasons: %w[spring summer autumn], brand: "UNIQLO",         price: 3990 },
  { name: "黒のスラックス",          category: "bottoms",   subcategory: "slacks",       color: "black",  seasons: ALL,                      brand: "青山",           price: 6900 },
  { name: "グレーのスラックス",      category: "bottoms",   subcategory: "slacks",       color: "gray",   seasons: ALL,                      brand: "青山",           price: 6900 },
  { name: "カーキのカーゴパンツ",    category: "bottoms",   subcategory: "cargo",        color: "green",  seasons: %w[spring autumn],        brand: "Dickies",        price: 7200 },
  { name: "グレーのスウェットパンツ", category: "bottoms",   subcategory: "sweatpants",   color: "gray",   seasons: %w[autumn winter],        brand: "Champion",       price: 6500 },
  { name: "黒のスカート",            category: "bottoms",   subcategory: "skirt",        color: "black",  seasons: %w[spring autumn],        brand: "ZARA",           price: 5990 },
  { name: "白のショートパンツ",      category: "bottoms",   subcategory: "shorts",       color: "white",  seasons: %w[summer],               brand: "GU",             price: 1990 },
  { name: "オーバーオール",          category: "bottoms",   subcategory: "other",        color: "blue",   seasons: %w[spring autumn],        brand: nil,              price: nil },
  # アウター
  { name: "ネイビーのテーラードジャケット", category: "outer", subcategory: "tailored",   color: "navy",   seasons: %w[spring autumn],        brand: "SHIPS",          price: 28000 },
  { name: "デニムジャケット",        category: "outer",     subcategory: "denim_jacket", color: "blue",   seasons: %w[spring autumn],        brand: "Levi's",         price: 14800 },
  { name: "黒のライダース",          category: "outer",     subcategory: "riders",       color: "black",  seasons: %w[spring autumn],        brand: "schott",         price: 99000, memo: "初めての革ジャン" },
  { name: "カーキのMA-1",            category: "outer",     subcategory: "blouson",      color: "green",  seasons: %w[autumn winter],        brand: "ALPHA",          price: 18000 },
  { name: "黒のマウンテンパーカー",   category: "outer",     subcategory: "nylon",        color: "black",  seasons: %w[spring autumn],        brand: "THE NORTH FACE", price: 32000 },
  { name: "黒のダウン",              category: "outer",     subcategory: "down",         color: "black",  seasons: %w[winter],               brand: "THE NORTH FACE", price: 38000 },
  { name: "キャメルのチェスターコート", category: "outer",   subcategory: "chester",      color: "brown",  seasons: %w[winter],               brand: "SHIPS",          price: 42000 },
  { name: "ベージュのトレンチコート", category: "outer",     subcategory: "trench",       color: "beige",  seasons: %w[spring autumn],        brand: "BURBERRY",       price: 98000 },
  { name: "グレーのダッフルコート",   category: "outer",     subcategory: "coat",         color: "gray",   seasons: %w[winter],               brand: nil,              price: 15000 },
  { name: "ポンチョ",                category: "outer",     subcategory: "other",        color: "beige",  seasons: %w[autumn],               brand: nil,              price: 6800 },
  # ワンピース・オールインワン
  { name: "白のワンピース",          category: "onepiece",  subcategory: "dress",        color: "white",  seasons: %w[spring summer],        brand: "ZARA",           price: 7990 },
  { name: "黒のサロペット",          category: "onepiece",  subcategory: "allinone",     color: "black",  seasons: %w[spring autumn],        brand: nil,              price: 5500 },
  { name: "チェックのつなぎ",          category: "onepiece",  subcategory: "other",        color: "red",    seasons: %w[spring autumn],        brand: nil,              price: nil },
  # シューズ
  { name: "白のスニーカー",          category: "shoes",     subcategory: "sneakers",     color: "white",  seasons: ALL,                      brand: "adidas",         price: 11000 },
  { name: "黒のスリッポン",          category: "shoes",     subcategory: "slipon",       color: "black",  seasons: %w[spring summer autumn], brand: "VANS",           price: 7700 },
  { name: "黒のブーツ",              category: "shoes",     subcategory: "boots",        color: "black",  seasons: %w[autumn winter],        brand: "Dr.Martens",     price: 28000 },
  { name: "黒の革靴",                category: "shoes",     subcategory: "dress",        color: "black",  seasons: ALL,                      brand: "REGAL",          price: 24000 },
  { name: "茶色のローファー",        category: "shoes",     subcategory: "loafers",      color: "brown",  seasons: %w[spring autumn],        brand: "REGAL",          price: 19800 },
  { name: "ベージュのモカシン",      category: "shoes",     subcategory: "moccasin",     color: "beige",  seasons: %w[spring summer],        brand: "Sperry",         price: 14000 },
  { name: "黒のパンプス",            category: "shoes",     subcategory: "pumps",        color: "black",  seasons: ALL,                      brand: nil,              price: 8900 },
  { name: "黒のサンダル",            category: "shoes",     subcategory: "sandals",      color: "black",  seasons: %w[summer],               brand: "Teva",           price: 6600 },
  { name: "レインシューズ",            category: "shoes",     subcategory: "other",        color: "yellow", seasons: %w[spring summer autumn], brand: nil,              price: 3500 },
  # バッグ
  { name: "黒のトートバッグ",        category: "bag",       subcategory: "tote",         color: "black",  seasons: ALL,                      brand: "L.L.Bean",       price: 6600 },
  { name: "黒のリュック",            category: "bag",       subcategory: "backpack",     color: "black",  seasons: ALL,                      brand: "THE NORTH FACE", price: 9900 },
  { name: "茶色のショルダーバッグ",   category: "bag",       subcategory: "shoulder",     color: "brown",  seasons: ALL,                      brand: nil,              price: 12000 },
  { name: "黒のハンドバッグ",          category: "bag",       subcategory: "handbag",      color: "black",  seasons: ALL,                      brand: "COACH",          price: 45000 },
  { name: "ベージュのクラッチバッグ",   category: "bag",       subcategory: "clutch",       color: "beige",  seasons: ALL,                      brand: nil,              price: 8800 },
  { name: "ネイビーのボストンバッグ", category: "bag",       subcategory: "boston",       color: "navy",   seasons: ALL,                      brand: "Porter",         price: 22000 },
  { name: "黒のボディバッグ",        category: "bag",       subcategory: "body",         color: "black",  seasons: ALL,                      brand: "Patagonia",      price: 5500 },
  { name: "ビジネスバッグ",          category: "bag",       subcategory: "business",     color: "black",  seasons: ALL,                      brand: "Porter",         price: 31000 },
  { name: "エコバッグ",                category: "bag",       subcategory: "other",        color: "green",  seasons: ALL,                      brand: nil,              price: 500 },
  # アクセサリー
  { name: "黒のキャップ",            category: "accessory", subcategory: "hat",          color: "black",  seasons: %w[spring summer autumn], brand: "New Era",        price: 4400 },
  { name: "グレーのマフラー",        category: "accessory", subcategory: "scarf",        color: "gray",   seasons: %w[winter],               brand: "UNIQLO",         price: 2990 },
  { name: "茶色のベルト",            category: "accessory", subcategory: "belt",         color: "brown",  seasons: ALL,                      brand: "REGAL",          price: 8800 },
  { name: "シルバーのネックレス",    category: "accessory", subcategory: "necklace",     color: "silver", seasons: ALL,                      brand: nil,              price: 6800 },
  { name: "シルバーのリング",        category: "accessory", subcategory: "ring",         color: "silver", seasons: ALL,                      brand: nil,              price: 4500 },
  { name: "ゴールドのブレスレット",   category: "accessory", subcategory: "bracelet",     color: "gold",   seasons: ALL,                      brand: nil,              price: 9800 },
  { name: "シルバーのピアス",        category: "accessory", subcategory: "pierce",       color: "silver", seasons: ALL,                      brand: nil,              price: 3200 },
  { name: "ゴールドのイヤリング",    category: "accessory", subcategory: "earring",      color: "gold",   seasons: ALL,                      brand: nil,              price: 3800 },
  { name: "黒の腕時計",              category: "accessory", subcategory: "watch",        color: "black",  seasons: ALL,                      brand: "CASIO",          price: 9800 },
  { name: "丸メガネ",                category: "accessory", subcategory: "glasses",      color: "brown",  seasons: ALL,                      brand: "JINS",           price: 9900 },
  { name: "白の靴下",                category: "accessory", subcategory: "socks",        color: "white",  seasons: ALL,                      brand: "UNIQLO",         price: 990 },
  { name: "ヘアゴム",                category: "accessory", subcategory: "other",        color: "pink",   seasons: ALL,                      brand: nil,              price: 500 }
].freeze

SAMPLE_ITEMS.each do |attrs|
  user.items.find_or_create_by!(name: attrs[:name]) do |item|
    item.assign_attributes(attrs)
  end
end

puts "服: #{user.items.count}着"
