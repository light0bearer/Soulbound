# Koncept 02 · Revize a další krok

## Co změnila revize

| Původní chování | Aktuální řešení | Co kontrolují testy |
|---|---|---|
| F1 a F2 zahodily rozehraný pokus. | Podržení H je jediná varianta. Restart je v pauze. | Původní klávesy běh neovlivní. |
| Po výměně nositele mohl znovu ožít mrtvý strážce. | Místnost vytvoří jednoho strážce a jednu mříž na pokus. | Zranění, porážka i odemčení přežijí výměnu těla. |
| Sklizeň neměla vliv na dostupné cesty z místnosti. | Páčení patří živému Vaneovi. Bonus k útoku patří čepeli. | Obě cesty a kombinace páčení, sklizně a úniku s Mirou. |
| Při pauze běžely některé přechody dál. | Pauza zastaví strom scény, pozastavená akce se zruší. | Zastavený příchod, přerušení obou akcí, bezpečný návrat a restart. |
| Kliknutí těsně před koncem útoku se ztratilo. | Posledních 120 ms může hráč zadat jeden další útok. | Druhá rána po předčasném kliknutí, blokace útoku při sklizni. |
| Zranění nositele se ukazovalo u cíle. | Úbytek HP má vlastní místo a časovač pod nositelem. | Čitelnost vyžaduje kontrolu obrazu a posouzení hráčem. |
| Po skončení zmizel stav hry. | Samostatný výsledek a lokální záznam posledního úniku. | Nový úspěch nahradí předchozí, prohra jej zachová, vadný soubor se ignoruje. |

## Zkouška s hráčem

Dej hráči jen zadání „Dostaň meč z kobky.“ Během prvního pokusu neprozrazuj, co umí Vane. Ve druhém ho nech zkusit jinou cestu.

1. Pozoruj, kdy poprvé podrží H a co ho k tomu vedlo. Zrušení může znamenat změnu plánu i nedorozumění.
2. Po výměně těla se zeptej, co podle něj zůstalo v meči a o co přišel. Podle čeho to poznal?
3. Po průchodu se zeptej, koho podle sebe dostal ven. Kdyby se mohl vrátit o deset sekund, co by udělal jinak?

**Riziko** – Hráč může nejprve vypáčit zámek, pak sklidit Vanea a odejít s oběma výhodami. Pro tento pokus je to legitimní řešení. Pokud z něj při opakovaném hraní vznikne povinná rutina, další otázka zní, jakou hodnotu má živý Vane po průchodu. Nejdřív ověř motivaci, až potom měň pravidla nebo přidávej překážky.

## Rozhraní pro další scénu

- `ChamberRun.gd` spravuje stav těl, sklizeň, páčení a výsledek. `Main.gd` řídí vstupy, přechody, boj a konec. `Gate.gd` spravuje dosah, animaci, průchod a fyzickou zábranu. `Echo.gd` drží krátké repliky.
- Signál `chamber_finished(result)` přijde jednou pro každý dokončený pokus. Další scénu má smysl otevřít pouze při `escaped == true`. Pole `carrier` určuje živého nositele, `route` první způsob otevření, `guard_hp` stav strážce na konci. Třeba po vypáčení může strážce ještě padnout.
- `attack` a `vane_memory` popisují čepel. Pole `history` obsahuje pro každé tělo jméno, osud, zbývající HP, počet zásahů a počet ručních zrušení sklizně. Poslední položka úspěšného pokusu obsahuje zdraví při odchodu.
- Po novém spuštění poskytuje `ExitRecord.new().latest()` poslední platný únik, jinak prázdný slovník. Zápis ověřuje verzi a obsah před nahrazením předchozího záznamu. Hra údaje nikam neposílá.

## Po mechanice

Následující návrh příběhu má vyřešit tři otázky. Co chce sama čepel, proč by jí po odchodu měl nositel dál pomáhat a čím může skončit její existence? První scénu po kobce má smysl načrtnout pro živého Vanea i pro Miru s jeho vzpomínkou nebo bez ní. Zatím žádná odpověď není pevně daná.
