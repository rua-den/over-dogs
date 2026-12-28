# Existing genuine native layouts inspected for C16, not M91 render

All files below are existing actual Godot framebuffer captures, not generated mockups. Current live025 relevant runtime UI/meta/campaign/garden plate unchanged vs exact30a30de except new Cua đồng preview BOUNDS (not used by M83/M84/M90). No M91 frame exists or is claimed.

| Previous actual source | Capture at original physical size | SHA256 |
|---|---|---|
| [Design X11 run52232789585](https://github.com/rua-den/over-dogs/actions/runs/52232789585), exact 30a30de | vi-320-m83-setup.png 320×568 | f30d621a42a8b5fbd47eceb5c15d0fcb22a8b5f47d0f80112328f89f897df991 |
| same | en-412-m83-setup.png 412×915 | 07716f8ec2b6f18ac1c61059504f5674f88776914fee7db8142db57867f9b2cb |
| same | vi-320-m84-inspector.png 320×568 | 9daff670ae1d6864e6ebacb0aa583303de78bb0a0bc83d43156a33af7385f8f7 |
| same | en-412-m84-inspector.png 412×915 | c458a6c0476568d2c9b18e25dd9a77bcc603674f0850cee90fe7dbbaea5559ef |
| [Independent actual M90 native route52232719728](https://github.com/rua-den/over-dogs/actions/runs/52232719728), exact30a30de | VI M90-final-primary-map-label.png 320×568 | aaa4750d4c5f7b7e095354b375e5ce9a3e3c535a281a135e3d8e6880c0640441 |
| same | VI M90-final-acknowledged-map.png 320×568 | d43c3d7ec83866a3ddb166e163018e701353af340581f3a0aeb2bed94d9fba0d |
| same | EN M90-final-primary-map-label.png 320×568 | f9ec25e204e65ea2b6b0bce4ff5494864175c677009b1c89672af5a1e68530ff |
| same | EN M90-final-acknowledged-map.png 320×568 | 71826e1368c85ebfdcc595e202919246b547cd1f26ae1a48d721b163c2c02ec3 |

Relevant current plate exact `game/assets/bg/ground-vuon-den.webp` SHA256 e991ffd8a9f526807ea74250bf8a6fbea9d98d67c71c17b37f80a5e8bb88f917. 
Reproduction: inspect native raw unmodified captures from prior exact CI artifacts; verify hashes and dimensions; use exact current source diff, not screenshots alone, to ensure old closure and board layout semantics remain unchanged. Future C16 exact native frame and route proof required. 
