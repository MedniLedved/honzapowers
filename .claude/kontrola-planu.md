# Kritéria kontroly plánu (honzapowers)

Projektová kritéria pro skill `kontrola-planu`, navíc k obecným. Nejvýš 15 bodů.

1. Každá cesta v plánu (soubor, klon jiného repa, adresář) je před uložením plánu ověřená (`ls`, `git ls-files`); klony cizích rep se uvádějí cestou, kde opravdu jsou.
2. Když test hledá přesnou frázi, krok plánu ji uvádí doslova; dokumentace neodkazuje na tag ani soubor, který vznikne až později.
3. Odkaz na místo v souboru, který mění dřívější úkol téhož plánu, je textová kotva (název testu, nadpis), ne číslo řádku.
4. Zátěžové scénáře se subagenty běží nanečisto: agent jen popisuje kroky a stav (soubory, git, výstupy testů) dostane v promptu jako vymyšlený text.
5. Automatický režim, který se nikoho neptá, u každé brány ručního režimu (G1, commit, pre-done, otázka uživateli) výslovně říká, co udělá místo otázky.
