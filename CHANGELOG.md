# Changelog

## [0.1.1] - 2026-12-30
- Fixed: the driver could stay invisible on servers with several players. The driver is now made visible again for as long as they drive, on every player's screen. / 複数人のサーバーで、運転手が見えないままになることがある不具合への対策。

## [0.1.0] - 2026-12-26
First public version. / 最初の公開版。
- A loop of rope to run in together. It grows and shrinks with the number of riders; no limit on riders by default.
- Spawn it like any vehicle: by model name, from a shop or from a garage (`install/` has the Qbox entry).
- Passengers need no key. Driving needs the key: the player who spawned or bought the train has it and can hand it on with `/givekeys` (`qbx_vehiclekeys`).
- Get off at any time, also while moving (you jump and tumble, as from an ordinary car).
- When the driver gets off, everyone gets off and the rope stays on the ground until it is used again. Like an ordinary car, it does not disappear with time.
- Head and tail lights, the game's own train sounds and metro horn, a bell when someone gets on.
- Damage, crashes and fire follow the game's own rules.
