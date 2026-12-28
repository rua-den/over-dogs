# OverDogs · bản hợp đồng atlas 8 hướng (pilot branch, chưa bật)

Base: `5d4e75116d5c993bffb287c49735bd03b90c6e3b`. Tách **art nguồn → duyệt → atlas runtime → mapping**. Đợt này không có art Milo mới được duyệt. `SpriteDb.OCTANT_MANIFESTS` bắt buộc rỗng trong bản hiện tại. Vàng Run8 trong `art/source/vang-run8-v1` là WIP dùng làm đối chứng trong test riêng, **không được copy vào `game/assets`**, không thay Vàng đang chơi.

## Format v1

- Registry phải được review theo đúng commit: art ID (không phải tên chó trên save) → tên JSON local `<id>-octant.json` tại `game/assets/sprites`. Không scan folder, không tự nhận art theo cờ JSON. Không nhận dữ liệu từ save/user/network. Flat files phù hợp export filter đang có.
- Metadata pack: `schema: 1`, `art: "<id>"`, `gear_policy: "legacy_when_worn"`, `clips: {idle, walk, run, bite, mark[, sit, sleep]}`. Đủ năm action tối thiểu (Milo v002 canonical); Sit/Sleep tùy scope art được chốt. Pack sai một action → giữ nguyên cả bộ legacy hiện tại, không thay từng nửa. Không dùng chung bitmap làm nhiều action.
- Mỗi clip `<id>-octant-<action>.png` là grid row-major, 8 hàng **[up, up_right, right, down_right, down, down_left, left, up_left]**, chiều dọc màn hình +Y = down. N cột pose; Run N=12, Idle ≥2, Walk/Bite/Mark ≥4; 64≤cell≤512, N≤24. Scale cell/pivot thống nhất từng action (chân chạm chung gốc). Mỗi hướng có nguồn thật, không mirror lật cho đủ, không tự sinh ảnh từ pose cũ. Nếu Sprite Forge xuất 8 strip, packer GH-reviewed chỉ blit nguyên cell vào đúng thứ tự hàng; không tráo khung.
- Ví dụ **schema minh họa** cho Run, không phải file approved và không chứa art:

```json
{
  "atlas": "milo-octant-run.png",
  "rows": ["up","up_right","right","down_right","down","down_left","left","up_left"],
  "cell_px": 256,
  "pivot": [128,238],
  "frame_ms": [33,33,34,33,33,34,33,33,34,33,33,34],
  "loop": true,
  "direction_scale": {
    "up":1.0,"up_right":1.0,"right":1.0,"down_right":1.0,
    "down":1.0,"down_left":1.0,"left":1.0,"up_left":1.0
  }
}
```

Đây chỉ là ví dụ 400ms để mô tả cách giữ cadence cũ Milo; dùng bảng duration, pivot, scale và contact frame đã nghiệm thu thực tế. Timings là ms dương, đồng nhất số/pha trên các hàng cùng action. Idle/Walk/Run loop; Bite/Mark/Sit/Sleep one-shot. Bite/Mark có `contact_frame` (index 0-based, không phải khung đầu/cuối); đây chỉ là **mốc pose**. Runtime ánh xạ nó đến beat hình ảnh đã có (bite CONTACT=.5; heel/nip=.45; Mark arrive/(length×.5)=.8, length luôn ≥240ms). Không phát hit/effect/tick từ sprite; không thay lịch sự kiện.

Validator kiểm shape, geometry, mọi hướng, scale, pivot, timing, contact và đủ clip. Validator không phải duyệt hình; QA offline phải verify SHA từng master, frame độc lập/nonempty, orientation thật, phase/contact, loop 12→1, foot anchor, silhouette, actual 32/48px/100px, lớp đồ, identity Milo và quyền nguồn. **Không bật registry cho bộ mới khi chưa có phê duyệt theo commit.** Không nói 8 hướng nếu chỉ chọn gần 4 hướng; legacy thực tế chỉ 4.

## Renderer và fallback

- SpriteDb queue chỉ các file của art đang được yêu cầu; không preload toàn kho/20 source. Legacy API/tuple giữ nguyên. Pack chỉ được load khi registry reviewed có art ID; bộ không hợp lệ báo warning, giữ cả bộ legacy. Không thêm ID vào roster hay unlock.
- YardDog chỉ lượng tử hóa octant khi Run clip hợp lệ và cún bare; giữ bearing khi stop/chuyển action, hysteresis 6° để tránh nhấp nháy tại ranh 22.5°. Zero movement không đổi bearing; tie clockwise nếu chưa có bearing. Default legacy Yard vẫn giữ tie vertical và random stand cũ. Nếu có hướng thật ở Run nhưng không có ở Idle (chỉ fixture partial), dùng cardinal có thật ở Idle, không coi đó là diagonal.
- DogView đảm bảo đúng body+layer package: khi có đồ và pack v1 `legacy_when_worn`, dùng **cả body+layer legacy** (metadata/pivot/timing đã có). Không gắn layer 4-dir lên 8-dir, không dán một áo vào tất cả frame. Khi tháo đồ thì bare pack có thể dùng. Legacy Run gear vốn chỉ đăng ký Vàng/Golden; Milo có Idle gear, Run chưa có; không tuyên bố gear đã hoàn thiện. Future octant wear cần manifest fit theo art/action/frame/hướng, texture geometry + pivot + body SHA và kiểm từng layer.
- UnitToken vẫn giữ `direction` cardinal cho hướng sign, forced cue, burrow/turn/logic cũ; private bearing chỉ index atlas được duyệt. Legacy battle tie horizontal y như cũ. Native authored Walk khi move style walk, Run cho move nhanh, Bite khi cắn/heel, Mark chỉ khi director explicitly named mark (không dùng cho lunge nói chung); Sit/Sleep optional. One-shot weighted phase theo event window cũ. Forced cardinal cue đứng/ngồi, burrow, spin, howl giữ logic cũ. Ground origin, frame region và tint từ chung draw plan; không đổi attack offset timing hoặc HP/gauge rules. Battle gear hiện không có renderer layer mapped; không claim gear tương đương Yard.
- Phạm vi diff chỉ presentation và bộ test, không đụng `game/battle`, `game/meta`, `game/save`, `game/data`, build version hoặc export. Không merge branch khi Milo family chưa approved.

## Kiểm thử

```sh
godot --headless --path game --import
XDG_DATA_HOME=/tmp/od-octant-test godot --headless --path game --script res://tests/test_octant_contract.gd
```

Bài test 775/775 native Godot 4.8: structural guard rejects pack thiếu action/pivot/timing/gear/row; structural-only transparent test textures không dùng như art; source Vàng thật đọc 8 strip vào in-memory texture, 96 crop SHA khớp manifest; không ghi texture vào asset hay registry. Kiểm legacy Idle/Run draw-plan 12 cún, octant center/tie/zero/hysteresis, Yard DogView từng pha, actual motion/stop, worn Vàng quay về đúng native Run4/red collar overlay, UnitToken thật dùng hàng NE trong run mà direction vẫn cardinal; structural-only test authored Bite/Mark contact phase. Test restore cache trước exit. Log Godot có shutdown ObjectDB/resource diagnostics sau PASS, không lỗi parse/assertion. Không nghiệm thu motion Vàng WIP, Milo 8 hướng, Android, production performance hoặc art style từ fixture này.

## Handoff sau khi có Sprite Forge

1. Art team giao Milo 8-dir đủ action (manifest/masters/alpha/audio-less contact metadata; dùng ngoại hình v002 đã khóa, không thay texture live); independent QC actual 32/48/100px/timing/pivot, source rights, vòng lặp, borne gear.
2. Tạo canonical grid theo schema và check byte/hashes/frame registration. Build gate với registry riêng branch, QA toàn bộ motion action bằng real native screenshot + loop clip. Test gear fallback worn (chưa fit octant). Không thêm missing action bằng duplicate/flip/interpolation.
3. Verify same rules/ticks/damage/ATB/save via game golden traces, actual 1×/4× event digest, old default four-way snapshots. Benchmark tại GPU/phone thực; tránh preload hàng loạt. Chỉ sau owner/reviewer approve mới opt-in reviewed registry, merge và export. Batch Vàng, Mây rồi W2/W3 theo roster audit, enrollment 30+ cún tách lane gameplay.
