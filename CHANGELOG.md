# Changelog

## [0.1.3] - 2026-12-31
- Removed the shadow of the base vehicle on the ground. / 地面に出る、土台の車の影を消した。

## [0.1.2] - 2026-12-31
- Fixed: on other players' screens the driver and the front and back of the rope could still disappear. The base vehicle is no longer hidden (its model is only a 4 mm dot); a faint shadow may show under it. / ほかの人の画面で、運転手と、縄の前と後ろが消える不具合を修正。土台の車を隠すのをやめた(模型は 4 mm の点)。車の下に薄い影が出ることがある。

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
