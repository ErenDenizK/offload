# Sade dünya, 3. tur (sketches/plain)

Tek dosya: `index.html`. Önceki iki tur (pastel renkler) reddedildi (T113) ve bu tur onlara bakmadan sıfırdan yapıldı.
Kaynak: T114'teki dört ekran görüntüsü (depoda yok), §73, donmuş ekran yapısı (`ios/reports/walk_2026-12-06/`).

## Duygu
Kafandakini bıraktığın yer sessiz, düz bir masa gibi dursun.
Ekranda renkli olan tek şey seni dinleyen küçük yaratık; gerisi yazı ve boşluk.

## Dört görüntüden ne alındı
1. Ana ekran: saf siyah zemin, iki tonlu cümle (beyaz + gri), koyu cam yuvarlak kontroller, ekranda renk yok.
2. Menü: kutusuz, büyük yazılı liste doğrudan zeminde ve bol boşlukla (Ayarlar böyle). Tek renkli eylem yalnızca ana eylemde.
3. Kartlar: #1c1c1e kart, 28 pt köşe, üstte cam gibi ince açık kenar, çizgili kapsül düğme (Teslimler, açılan kart, "Başka gün").
4. Sohbet: bot malzemesi ve yüzü olan küçük bir nesne, adı altında bir kapsül içinde; senin balonun botun renginde. Buradan "vurgu = botun rengi = senin sesin" kuralı geldi.

## Bilerek alınmayanlar
- Alt sekme çubuğu ve giriş kapsülü: Offload'un yapısında yok (ayarlara bota basılı tutarak girilir). Yapı donmuş olduğu için eklenmedi.
- Gözlük, tüylü dikenli tepe, emoji objeler, ürünün adı ve logosu.
- Menüdeki açık mavi "Yeni" düğmesinin beyaz yazısı AA'dan geçmiyor; mavimiz bir ton koyu (#1E6FF0, 4.58:1).
- Alan renkleri (Okul, Resmi işler): ana ekranda kalktı, ayrım yalnızca gri yazıda.

## Vurgu kuralı
Tek vurgu var ve o botun rengi. Yalnızca iki yerde görünür: ana eylem ("Olur", dinlerken mikrofon) ve senin sesine ait olan (ses seviyesi noktaları, imleç). Başka her düğme renksiz: çizgili kapsül ya da koyu cam. Grafit seçilirse vurgu koyuda beyaz, açıkta neredeyse siyah olur; bot da görünümle birlikte döner (koyuda beyaz keçe, açıkta kömür keçe).

## Bot
Mat keçe yüzey, tüylü kenar, üstten yumuşak ışık, altta temas gölgesi. İki biçim: eğik bir çakıl (tepesinde tek tutam, gözleri hafif farklı yükseklikte) ve alçak oturan yumuşak bir blok. Gözler iki kısa dikey hap; yedi saniyede bir kırpar, hafifçe süzülür. Hareketi azalt açıksa hiçbiri oynamaz. Renkler: mavi, grafit, yeşil (canlı bir limon yeşili; turuncu bilerek yok, Claude'un rengine benzemesin diye).

## Okunurluk
Sayfa her ekrandaki her yazının rengini ve gerçek zeminini hesaplayıp tabloyu en alta basar. Üç bot renginde de 22 çiftin hepsi AA'dan geçiyor; en düşük: "Olur" beyaz yazı mavi üstünde 4.58, takvim kısaltması (CMT) 4.77.

## Hâlâ zayıf olanlar
- Keçe dokusu tarayıcıda SVG gürültüsüyle taklit ediliyor; telefonda gerçek bir 3B malzeme (RealityKit ya da önceden çizilmiş görseller) gerekecek. 44 pt'de doku neredeyse kayboluyor, yalnızca hacim kalıyor.
- Ana ekranda başlığın ikinci yarısı ile gün satırı aynı bilgiyi tekrar ediyor (17:00 Grup toplantısı). Bu yapıdan geliyor, deri değiştirerek çözülmüyor.
- Yeşil bot açık zeminde kenarını kaybediyor; ses noktaları için daha koyu bir yeşil kullanıldı.
- Ekranın altındaki kaydırma solması, altındaki yazıyı okunurluk hesabına katmadan soluklaştırıyor.
- Açılan kartın arkasındaki bulanık ana ekran süs sayıldı, hesaba katılmadı.

## Senin gözüne tek soru
Bot bu tüylü mat yüzeyle mi kalsın, yoksa aynı biçimde pürüzsüz ve hafif parlak mı olsun?
