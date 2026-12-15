# Koncept 03 · První test na telefonu

## Postup ve větvích

1. Vyvíjej společný kód ve větvi `mobile/ios`. Nejdřív prověř sestavení v Xcode a na iPhonu.
2. Ověřený commit začleň do `mobile/android`. Změny společné logiky zjištěné na Androidu vrať i do primární větve. Exportní nastavení obou platforem udržuj vedle sebe.
3. Pro návrat k desktopu použij `archive/windows-02`. Starší pravidla a podklady k vydání zůstávají v této větvi.

## iPhone jako první

- Zkontroluj obě orientace na šířku, výřez displeje, spodní indikátor a čitelnost replik. Zopakuj na kratším displeji a na tabletu.
- Vyzkoušej pohyb současně s otáčením. Přejeď při rozhlížení přes akční tlačítko a sleduj nechtěné útoky. Zkus prstem sklouznout při sklizni.
- Přepni aplikaci během příchodu, při páčení i během sklizně. Po návratu ověř pauzu a stav po pokračování. Zkus zamknout telefon.
- Ověř zvuk, odezvu vibrací a vypínač vibrací. Sleduj reálné chování po deseti minutách hraní včetně zahřívání a plynulosti.
- Při úplném ukončení zatím přežívá pouze záznam posledního úniku. Rozhodni, zda před rozšířením kobky přidat obnovu rozpracovaného pokusu.

## Android

Zopakuj stejný scénář. Ověř systémové gesto Zpět, vysunutí systémové lišty, instalaci APK na ARM64 a výkon na slabším zařízení. Debug klíč je dočasný.

## Pozorování hráče

Dej hráči jedinou instrukci „Dostaň meč z kobky.“ Sleduj, kdy pochopí, koho ovládá, zda objeví zámek, kolikrát omylem spustí nebo zruší sklizeň a co po výměně těla očekává od Miry. Ve druhém pokusu ho nech hledat jinou cestu. Zaznamenej okamžik první nejistoty i nechtěné dotyky.

Automatické scénáře v Godotu pokrývají pravidla a směrování vstupu. Výsledky pozorování lidí i testů na fyzických telefonech teprve doplníme. Další lokace a děj za mříží zůstávají otevřené.
