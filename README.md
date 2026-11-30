# Greenwood RPG 2D (v2: dunia terbuka)

Buka folder ini di Godot 4.x lalu tekan F5. Scene utama: `scenes/title.tscn`.

## Fitur
- World 1 diperluas menjadi 1024x1024 tile: Kerajaan Greenwood menjadi pusat peradaban, dikelilingi hutan luas, padang rumput alami, gurun barat, wilayah salju utara, Gunung Api selatan, dan Enchanted Forest tenggara. Jalan, sungai, danau, bukit, serta zona leveling tersebar di wilayah luar kerajaan.
- 4 bos opsional dengan gaya berbeda: Ent Kuno, Ratu Kalajengking, Yeti Perkasa, Naga Api.
- Monster: slime, lebah, sapi, ayam, ular, fiend, wisp, **goblin** (berkelompok, serang-mundur), **laba-laba** (menerkam + jaring), **ogre** (hantaman tanah) dan **ogre merah** (seruduk + mengamuk).
- Stat: STR, INT, VIT, DEX, LUK. HP/MP berupa angka (awal 100/100). +2 poin stat tiap naik level.
- Tas, Status, Crafting (senjata/armor/ramuan/makanan), Skin, Toko, Setelan suara (BGM/SFX).
- Menebang, menambang, memancing (tombol Aksi / E) + quest dari Tetua Oren.
- Quest rahasia berantai dengan peti tersembunyi: Nenek Marni (desa, sudut barat daya), Kakek Sahar dan Zahra Penjelajah (gurun).
- 10 pedang berefek (api, es, petir, racun, sedot HP, dll), 5 tongkat, armor 5 tier (zirah, legging, sepatu, sarung tangan, perisai).
- Gacha skin (Mecha, Samurai, Street) dengan gem; karakter laki-laki / perempuan.

## Kontrol
WASD/panah jalan, J/Spasi serang, K sihir, E aksi, I tas, 1/2 ramuan, Esc menu. Di HP: joystick + tombol layar.

## Perlengkapan bergambar (Gear)
- `assets/gear/weapons.png` (pedang, busur, kapak, beliung, palu) dan `assets/gear/armor.png` (set Es, Hutan, Gunung Api, Gurun x zirah/legging/sepatu/perisai/sarung tangan), 7 rarity: Common, Uncommon, Rare, Epic, Legendary, Ancient, Myth.
- Logika di `scripts/gear.gd` (id `gw_<jenis>_<no>_<rarity>` dan `ga_<set>_<slot>_<no>_<rarity>`), data warna/elemen di `scripts/gear_db.gd`.
- Pedang = tebasan, kapak = tebasan lebar + menebang cepat, palu = hantaman area, busur = panah jarak jauh, beliung = slot Beliung (menambang cepat + ore ekstra).
- Dapat dari drop monster, peti, boss, dan "Peti Perlengkapan Acak" di toko.

## World 1: hutan, padang rumput, dan frontier
- Hutan Greenwood menggunakan variasi noise skala besar: kantong padang rumput terbuka, hutan rapat, dan zona peralihan; bukan hamparan rumput kosong dengan pohon acak.
- Wilayah luar kerajaan diperluas ke 1024x1024 tile. Biome utama dipetakan dengan skala horizontal 2x dan vertikal 4x agar jarak antarwilayah terasa lebih luas.
- Chunk tetap di-stream sesuai posisi pemain; collision hanya dibuat untuk ring chunk aktif. Titik spawn dunia dan populasi lokasi memakai sampel sel terbuka agar penggunaan memori terkendali.

## Zona Leveling (tempat berburu per level)
Monster agresif sekarang dikumpulkan di 23 zona tetap (lingkaran ~6 tile) dengan rentang level sempit, jadi pemain
baru maupun yang sudah tinggi selalu punya tempat leveling. Saat masuk zona muncul banner "Zona Leveling: nama (Lv a-b)".
Respawn zona 45 detik. Sebaran acak di luar zona dikurangi jadi 35%.
Semua diatur di tabel `ZONES` di `scripts/balance.gd` (posisi, level, isi monster); tidak perlu ubah kode lain.

| Wilayah | Zona (level) |
|---|---|
| Hutan Greenwood (sekitar kerajaan hingga pedalaman) | Padang Slime 1-5, Hutan Goblin Muda 6-11, Lereng Serigala 12-18, Rawa Laba-laba 19-30, Gua Kelelawar 31-46, Hutan Beruang 47-66, Rimba Ogre 71-86, Gerbang Ent 87-100 |
| Gurun (barat) | Oasis Ular 100-114, Reruntuhan Mumi 115-132, Lembah Kelabang 133-152, Kuburan Firaun 153-171, Badai Pasir 172-190 |
| Salju (utara) | Padang Salju 190-209, Hutan Beku 210-229, Gua Es 230-249, Puncak Badai 250-270 |
| Gunung Api (selatan) | Kaki Gunung Api 270-289, Lembah Lava 290-309, Kawah Merah 310-329, Jantung Magma 330-350 |
| Enchanted Forest (tenggara) | Tepi 570-610, Pedalaman 611-650 |
