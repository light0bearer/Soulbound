# Soulbound · The Hero Harvester

## Koncept 03 · Kobka na telefonu

Jsi meč ležící na zemi. Tvůj cíl je dostat se za mříž. Jenže někdo tě tam musí donést.

Hlavní vývoj probíhá ve větvi `mobile/ios`. Větev `mobile/android` přebírá stejnou scénu, pravidla i dotykové ovládání. Oba exportní profily jsou součástí tohoto projektu. Původní verzi s profilem Windows najdeš ve větvi `archive/windows-02`.

### Ovládání na šířku

| Dotyk | Co udělá |
|---|---|
| Zašeptat | Přiláká prvního nositele. |
| Levý palec v dolní levé části | Posun od prvního dotyku udává směr a rychlost. |
| Tah v pravé části mimo tlačítka | Otáčí pohled. Můžeš se přitom pohybovat. |
| Zlatý kruh | Útok. Kroužek kolem středu obrazu označuje cíl v dosahu. |
| Symbol zámku místo útoku | Vane se musí dívat na blízký zámek. Podrž 1,5 sekundy a počkej na zvednutí mříže. |
| Tyrkysový kosočtverec | Podrž 0,9 sekundy pro sklizeň. Puštění nebo sklouznutí mimo tlačítko akci přeruší. |
| Pauza vpravo nahoře | Pokračování, nový pokus, citlivost pohledu a vibrace. Nastavení vydrží do ukončení aplikace. |

Do druhého pokusu zkus jinou cestu. Vane umí vypáčit zámek. Když ho zaživa sklidíš, čepel si ponechá vzpomínku a útok stoupne z 10 na 12. Mira má proti strážci s 22 životy šanci uspět na dvě rány. Když Vane zemře v boji, bonus nezískáš.

Pozadí aplikace nebo ztráta zaměření zastaví hru a uvolní dotyky. Návrat vyžaduje pokračování. Úspěšný průchod se zapíše do `user://chamber-exit-v1.json`. Pokud systém proces ukončí, rozehraný pokus se neobnoví. Průchod za mříž zatím uzavírá prototyp.

### Spuštění ve vývoji

Otevři `project.godot` v Godotu 4.7.2. F5 na počítači spustí scénu s klávesnicí a myší. Pro náhled dotykového rozhraní se simulovaným výřezem použij poslední příkaz. Myš dokáže v náhledu zastoupit jeden prst.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/FirstHarvest.gd
godot --headless --fixed-fps 60 --script res://tests/TouchChamber.gd -- --cutout
godot --resolution 1560x720 -- --touch --cutout
```

Obě sady používají vlastní dočasný záznam. Klávesnice pro ladění používá WASD, myš, F pro interakci, H pro sklizeň a Esc pro pauzu. Dotyky i klávesnice volají stejná pravidla v `scripts/Main.gd`.

### Nativní sestavení

Použij exportní šablony pro přesnou verzi Godotu. Pracovní identifikátor obou aplikací je `cz.light0bearer.soulbound`. Před distribucí ho ověř ve svém vývojářském účtu. Podepisovací klíče a certifikáty zůstávají mimo repozitář.

**iOS** · Prioritní platforma. V exportním profilu iOS lokálně vyplň App Store Team ID. Exportuj projekt do prázdné složky mimo zdrojové soubory. Na Macu otevři v Xcode soubor `Soulbound.xcodeproj`, v Signing & Capabilities vyber svůj tým a zvol simulátor nebo připojený telefon. Hru pro telefon sestav a podepiš v Xcode. Profil používá volbu Export Project Only.

**Android** · V nastavení editoru nastav Android SDK, JDK a ladicí klíč. Profil Android používá ARM64 pro telefon a x86_64 pro testy na emulátoru. Příklad lokálního sestavení je `godot --headless --export-debug Android ../Soulbound.apk`. Pro distribuci bude potřeba vlastní vydavatelský podpis.

Plán testů na zařízení je v [NEXT.md](NEXT.md). Příběhová skica zůstává v [LORE.md](LORE.md).
