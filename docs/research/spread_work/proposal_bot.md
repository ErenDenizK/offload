# Spread work — proposal: the bot adapts

## 1. The model

A spread work is one thing with a whole (size, due) and daily shares. The home shows it in one place only, as today's share; the whole lives in the opened thing. The mark always closes today's share and nothing else. The whole ends only through "Bütün iş…" or by closing the last share, so finishing and giving up never share a gesture. The user speaks, touches the mark or a menu part; the bot decides the unit, the split, the form, and when to bring a tool.

## 2. How the bot chooses the form

- **Hours said** ("20 saatlik iş, Cuma'ya"): the shares are in hours. "1 saat yaptım" appears only when today's share is over an hour.
- **Parts said** ("üç bölüm var"): steps. The share is named after its step ("Literatür özeti", small "Dönem projesi"). If both are said, steps name the share and hours size it.
- **Nothing said**, due three or more days away: one question. "Ne kadar sürer sence?" / "Bir akşamlık" / "Birkaç gün" / "Bir hafta gibi" / "Bilmiyorum". With "Bilmiyorum" it stays a single deadline thing. A due in two days or less gets no question.
- **Big work** (10 hours or more, or four or more days of shares): pinned on top as a card with the band of days under it. Only one card at a time. Other work shows as share lines in Today, and on days with no share it waits in "Teslimler".
- **The band** is always in the opened thing.

## 3. Lines and menus

- **Capture:** "Cuma'ya 14 saat kaldı, beş güne böldüm." The cells grow one by one.
- **First day, opened:** "Bugün 3 saat. Cuma'ya 14." / "Bitti" / "1 saat yaptım" / "Bugün değil" / "Bütün iş…"
- **Share done (mark):** no words and no status text. Today's cell fills and the card goes quiet.
- **"Bir saat yaptım":** a third of the cell fills, and two pieces travel to the lightest days. "2 saati Pazartesi ve Salı'ya koydum." If a day gets heavy: "Pazar 5 saat olur. Olur mu?" / "Olur" / "Bir gün seç".
- **"Bugün değil":** the cell empties and its hours travel. "3 saati yaydım." A line travels into tomorrow's stack; a card goes quiet.
- **Missed days:** "Üç gündür dokunmadık. 14 saat, iki gün var." / "Kalan günlere yay" / "Yeni tarih" / "Bırak"
- **Ahead of plan:** the cell overflows and the last cell shrinks. "Çarşamba boşaldı." If a step ends early: "Sıradaki Veri temizliği. Bugüne alayım mı?" / "Al" / "Kalsın"
- **Day before, much left:** "Yarın teslim, 8 saat kaldı." / "Bugüne koy" / "Yeni tarih" / "Bırak". No red.
- **Finishing:** the cells close leftward into one done line. "Dönem projesi kapandı."
- **Dropping** ("Bütün iş…" → "Bırak"): the cells drain into the dropped form. "Bıraktım. Yapılan 9 saat kayıtta." A tap undoes it.

## 4. By voice vs by touch

- **One hour done:** "bir saat yaptım" / open → "1 saat yaptım".
- **Not today:** "proje bugün olmaz" / open → "Bugün değil".
- **Whole work done:** "proje bitti, teslim ettim" / open → "Bütün iş…" → "Hepsi bitti".

## 5. From A–E

- **A Pay:** I took today's share as the only line and the mark closing only the share. I left out the duplicate Teslimler row.
- **B Kalıcı kart:** I took one fixed place for the whole, pinned, for big work only. I left out the status lines.
- **C Saat:** I took "1 saat yaptım" and the visible rebalance, brought when it fits. I left out the buttons and the meter, because counting does not suit every work.
- **D Adımlar:** I took naming the share after its step. I left out "başladın", because hours carry half a step.
- **E Şerit:** I took the band, in the opened thing and on the card. I left out taps on cells, because the cells are too small and the mark would be lost.

## 6. Weakest points

1. **The bot can guess the unit wrong.** A wrong form stays until the user corrects it by voice.
2. **The pin threshold can change the form mid-week.** A share line can become a card. The bot is the visible cause, but the user did not ask for it.
