# Retro 6. 12. 2026: noc nenastartovala, protože session z nástroje nemá pluginy

## Co se stalo
Noc připravená ve dne se ráno ukázala jako nespuštěná. Úloha založená nástrojem `create_trigger` neměla repozitář ani plugin (`FOLDERS_STATE_NONE`, `enabled_plugins: []`). Záložní session z `create_session` repozitář měla, ale v úvodním záznamu jen vestavěné pluginy `cc-plugin-*`, takže skill `honzapowers:nocni-beh` nebyl dostupný. Plugin má jen session, kterou otevře sám uživatel. Důkazy jsou ve spec `docs/superpowers/specs/2026-12-06-nocni-beh-start-v-session-design.md`, § 2.

## Nález
Oprava 0.10.2 stála na neověřeném předpokladu, že se plugin do session z nástroje dostane (L13: tvrzení bez důkazu). Zkušební spuštění v přípravě to mělo odhalit, ale záložní cesty ho zakryly a předpoklad se ověřil až v ostré noci.

## Oprava
Plán `docs/plans/2026-12-06-nocni-beh-start-v-session.md` (vydání 0.10.5): noc startuje v session uživatele, buzení si zakládá sama, úkoly dělají podagenti.

## Kandidát na poznatek
Session založená nástrojem nemá pluginy uživatele; noc startuje jen v session uživatele. Třída `project`, podruhé ve stejném projektu (navazuje na retro `2026-12-06-nocni-beh-okno-objednavky-selhani.md`).
