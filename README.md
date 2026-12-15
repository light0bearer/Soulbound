# Soulbound · The Hero Harvester

## Koncept 02 – Dvě cesty z kobky

Jsi meč na zemi. Tvůj cíl je dostat se za mříž. Jenže někdo tě tam musí donést.

**Windows** – Rozbal celý archiv a spusť `Soulbound.exe`. Soubor `Soulbound.pck` nech vedle něj.

**Godot** – Otevři `project.godot` v Godotu 4.7.2 a stiskni F5. Hlavní scéna je nastavená. Projekt používá režim GL Compatibility a nevyžaduje doplňky.

| Vstup | Akce |
|---|---|
| F na zemi | Zašeptej a přilákej nositele. |
| WASD a myš | Pohyb a pohled |
| Levé tlačítko | Útok. Zlatý kroužek označuje cíl v dosahu. |
| Podrž H na 0,9 s | Sklizeň duše. Puštěním ji zrušíš. |
| Podrž F u zámku na 1,5 s | Vane vypáčí zámek, pokud k němu zůstane otočený. |
| Esc | Pauza a přehled posledního úniku. Esc nebo kliknutí pro návrat, R pro nový pokus. |
| F po skončení | Začít znovu |

### Co má cenu vyzkoušet

- Projdi mříží bez jediného útoku. Vane umí zacházet se zámky.
- Při druhém pokusu ho skliď dřív, než dojde ke dveřím. Mira převezme silnější čepel, ale zámek sama nevypáčí. Porážka strážce zvedne mříž.
- Vyzkoušej obojí během jednoho pokusu. Záleží na pořadí. Mříž i strážce si při výměně těla svůj stav ponechají.

Sklizeň živého Vanea přidá čepeli 2 body útoku. Proti strážci s 22 HP tak stačí dvě rány místo tří. Hra tomu říká Kritický zásah. V prototypu je to pevný bonus. Pokud Vane v boji zemře, schopnost i vzpomínka zmizí. Po ztrátě posledního těla zůstaneš v kobce.

### Kam sahá prototyp

Průchod za mříž ukončí pokus. Hra zapíše poslední úspěšný výsledek do `user://chamber-exit-v1.json`. Ve Windows ho při standardním nastavení najdeš ve složce `%APPDATA%/Godot/app_userdata/Soulbound/`. Další neúspěch ho nesmaže. Nový pokus začíná s čistou čepelí. Ukládání rozehrané místnosti a další lokace zatím chybí.

### Vývoj

Po prvním importu spustíš automatický průchod z kořene projektu příkazem

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/FirstHarvest.gd
```

Test používá vlastní dočasný záznam. Pro Windows je připravený exportní profil `Windows Desktop`. Po instalaci exportních šablon pro stejnou verzi Godotu lze hru sestavit příkazem `godot --headless --export-release "Windows Desktop" ../Soulbound.exe`.

Technická revize, plán krátkého testu a otevřené otázky jsou v [NEXT.md](NEXT.md). Původní příběhová skica je v [LORE.md](LORE.md).
