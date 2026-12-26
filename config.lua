Config = {
    MaxRiders = 0,                   -- 運転手を含む定員。0 = 無制限
    MaxSpeedKmh = 250,
    ReverseKmh = 15,                 -- 後ろに下がる速さの上限
    BoardDistance = 2.0,             -- この距離(m)まで近づくと、F で乗れる
    BoardSpeedKmh = 5,               -- これより遅いときだけ、乗れる(降りるのは、いつでもできる)
    DrawDistance = 150.0,            -- 縄を描く距離(m)
    BellVolume = 0.35,               -- 人が乗ったときのベルの音量(0〜1)
    TrainSound = true,               -- 走る音(ゲームの列車の音)。false = 鳴らさない

    Spacing = 0.85,                  -- 1 人分の長さ(m)。縄の模型の長さと同じにする
    PedZ = 0.40,                     -- 車の原点から、乗客の原点までの高さ
    Rope = { y = 0.12, z = 0.34, half = 0.36, ground = -0.54 },     -- 縄の位置(運転手から見た前・車の原点からの高さ・半分の幅)。ground = 誰も乗っていないときの高さ

    -- 速さ(m/s)が from を超えたら、その動きにする。natural = 足が滑らない速さ
    Moves = {
        { clip = 'idle',   from = 0.0,  natural = 0.0 },
        { clip = 'walk',   from = 0.4,  natural = 1.5 },
        { clip = 'run',    from = 2.6,  natural = 4.0 },
        { clip = 'sprint', from = 6.0,  natural = 7.0 },
    },
    -- 後ろに下がるときの動き
    BackMoves = {
        { clip = 'idle', from = 0.0, natural = 0.0 },
        { dict = 'move_strafe@generic', clip = 'walk_bwd_180_loop', from = 0.4, natural = 1.4 },
        { dict = 'move_strafe@generic', clip = 'run_bwd_180_loop',  from = 2.6, natural = 3.0 },
    },
    MaxAnimSpeed = 2.4,              -- 足の速さの上限(倍)
}

Text = {
    en = { stop = 'You can get on only when the train is stopped.', full = 'The train is full.', locked = 'It is locked.', owner = 'You need the key to drive this train.', busy = 'You cannot do that now.' },
    ja = { stop = '電車が止まっているときだけ、乗れます。', full = '満員です。', locked = '鍵がかかっています。', owner = 'この電車を運転するには、鍵が必要です。', busy = '今はできません。' },
}
