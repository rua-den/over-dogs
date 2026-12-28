# OverDogs — kho tư liệu art tập trung (source-only)

**Mục đích:** không mất các tệp ImageGen đã sinh, kể cả bản thử/HOLD, trước khi dọn nhánh. Đây là kho nguồn và bằng chứng, **không phải** danh sách asset đã được duyệt hay game sẽ load. Không gọi ImageGen, không thay tệp gameplay, không chuyển/mất đường dẫn art đang dùng.

- Bản nền kiểm tra: patch028 `7c3ae9e639c33e5650ef89a0ace4b1233af18fb9`; nhánh snapshot trước đó 197, toàn bộ 1.008 commit đã đọc ở cấp cây/diff, gồm cả diffs theo từng cha của merge commit.
- `packs/`: bản sao vật lý của mỗi blob nguồn chưa có trong cây nền, giữ thư mục gốc dễ đọc. Nếu nhiều phiên bản có cùng path, suffix `--<12 chữ đầu SHA>` phân biệt, không ghi đè.
- `evidence/`: hợp đồng octant và thử Lead Bat thất bại; **HOLD**, không phải art runtime. Các hình QC/thumbnail khác trong pack giữ nhãn nguồn hoặc HOLD. Không gom mọi screenshot/test capture của mọi nhánh.
- `index.csv` để tìm kiếm trên bảng tính; `index.jsonl` giữ mỗi blob đúng một dòng, mọi `tip_aliases` (đường dẫn nguồn → danh sách chỉ số 0-based vào `snapshots.json`), history `commit,path`, `stored_path`, SHA Git và SHA256, size, trạng thái và quyền. `existing_base` là file có sẵn trong cây nền, vẫn giữ nguyên vị trí và không chép đôi. `archive_copy` là bytes thật trong kho, không dựa vào donor ref còn tồn tại.
- `restore.py` giúp dựng lại một pack theo branch snapshot; mặc định không ghi đè, kiểm tra SHA256 từng file.
- `.gdignore` và vị trí ngoài `game/`: không import/export bất kỳ file nào của kho vào Godot. Chỉ tham khảo; muốn tích hợp phải đi qua quy trình art/QC của dự án.

## Kết quả đối chiếu

- 2,107 blob art/nguồn/bằng chứng đã index, 1,657 đã có byte trùng nền, **450 blob nguồn được giữ thực**, 38,449,161 byte nguồn duy nhất; không nhân bản giữa các path.
- 191 blob art trực quan mới vào kho, gồm raster/vector; 3 blob Vàng Run8 chỉ còn ở lịch sử (không thấy tại tip). Tất cả SHA256 và Git SHA đã tính lại từ bytes. 179 raster mới được giải mã và xem contact sheets (toàn bộ là art game, study/QC hoặc ảnh game; không có ảnh cá nhân gốc). 16 SVG Kenney; sổ nguồn/giấy phép giữ cùng repo. Không phát hiện mẫu token/key trong tệp nguồn văn bản đã chọn. Không nhập APK, nhạc, save, ảnh tham chiếu riêng của chủ dự án hoặc tệp cấu hình bí mật.
- Không tuyên bố quyền thương mại vì art sinh được hoặc test kỹ thuật PASS. Đọc [RIGHTS_LEDGER](../../docs/RIGHTS_LEDGER.md) và [SOURCES](../../game/assets/SOURCES.md); Kenney CC0 phạm vi UI Pack đã ghi rõ. Milo studio dùng art có sẵn trong repo, không sao chép ảnh cá nhân.

## Nhóm nhanh

| Nguồn (path cũ) | Blob thêm | Bytes |
|---|---:|---:|
| `art/source/foe-boss-telegraphs-v01/48px-color.png` | 1 | 27,032 |
| `art/source/foe-boss-telegraphs-v01/48px-gray.png` | 1 | 9,531 |
| `art/source/foe-boss-telegraphs-v01/README.md` | 1 | 2,457 |
| `art/source/foe-boss-telegraphs-v01/prompt.txt` | 1 | 2,326 |
| `art/source/foe-boss-telegraphs-v01/provenance.json` | 1 | 829 |
| `art/source/foe-boss-telegraphs-v01/six-boss-windups-master.png` | 1 | 2,040,335 |
| `art/source/foe-concepts-regions-v01/README.md` | 1 | 2,464 |
| `art/source/foe-concepts-regions-v01/prompt.txt` | 1 | 1,632 |
| `art/source/foe-concepts-regions-v01/provenance.json` | 1 | 600 |
| `art/source/foe-concepts-regions-v01/six-zones-master.png` | 1 | 1,920,899 |
| `art/source/foes/chau-chau-2026-12-28` | 8 | 579,406 |
| `art/source/foes/cua-dong-2026-12-28` | 9 | 835,867 |
| `art/source/foes/cua-san-ho-2026-12-28` | 6 | 830,192 |
| `art/source/foes/doi-kho-v001` | 4 | 9,651 |
| `art/source/foes/oc-buou-v001` | 3 | 3,192 |
| `art/source/foes/ran-nuoc-v001` | 3 | 3,320 |
| `art/source/maps/buu-tram-ground-2026-12-27` | 2 | 4,609 |
| `art/source/maps/deep-space-ground-2026-12-26` | 4 | 11,538 |
| `art/source/maps/do-thi-ground-2026-12-26` | 4 | 7,120 |
| `art/source/maps/dong-nuoc-ground-2026-12-26` | 6 | 16,115 |
| `art/source/maps/gieng-co-ground-2026-12-26` | 3 | 5,596 |
| `art/source/maps/ground-thap-den-v001` | 4 | 7,065 |
| `art/source/maps/kho-thoc-ground-2026-12-26` | 3 | 6,171 |
| `art/source/maps/lien-vung-ground-2026-12-26` | 6 | 12,995 |
| `art/source/maps/lien-vung-ven-bien-ground-2026-12-26` | 4 | 6,044 |
| `art/source/maps/mang-tiep-suc-ground-2026-12-26` | 6 | 12,659 |
| `art/source/maps/phong-tuyen-quy-dao-ground-2026-12-26` | 7 | 17,472 |
| `art/source/maps/quy-dao-vanh-dai-ground-2026-12-26` | 3 | 4,490 |
| `art/source/maps/ruong-ngo-ground-2026-12-26` | 3 | 5,811 |
| `art/source/maps/tiep-suc-dai-tin-hieu-ground-2026-12-26` | 4 | 6,427 |
| `art/source/maps/tiep-suc-tram-bang-ground-2026-12-26` | 6 | 10,156 |
| `art/source/maps/vuon-den-ground-2026-12-27` | 6 | 1,744,047 |
| `art/source/milo/forge-anchor-east-v004` | 64 | 5,248,666 |
| `art/source/milo/forge-e-run-prep` | 45 | 10,158,235 |
| `art/source/milo/forge-review-2026-12-26` | 15 | 2,073,097 |
| `art/source/milo/v003-diagonals` | 77 | 7,933,920 |
| `art/source/milo/v003-forge-pilot` | 18 | 2,080,688 |
| `art/source/native-golden-run-gear-v001/README.md` | 1 | 4,067 |
| `art/source/run8-expansion-v1/README.md` | 1 | 1,143 |
| `art/source/run8-expansion-v1/SOURCE_INDEX.md` | 1 | 9,325 |
| `art/source/run8-expansion-v1/pack.py` | 4 | 24,162 |
| `art/source/vang-run8-v1/README.md` | 3 | 9,223 |
| `art/source/vang-run8-v1/atlas` | 1 | 172,019 |
| `art/source/vang-run8-v1/manifest.json` | 2 | 32,706 |
| `art/source/vang-run8-v1/pack.py` | 1 | 5,248 |
| `art/source/vang-run8-v1/project.godot` | 1 | 249 |
| `art/source/vang-run8-v1/proof` | 2 | 188,603 |
| `art/source/vang-run8-v1/review-state.json` | 1 | 712 |
| `art/source/vang-run8-v1/verify.gd` | 2 | 4,550 |
| `docs/OCTANT_PRESENTATION_CONTRACT.md` | 1 | 7,639 |
| `docs/qa/lead-bat-reuse/README.md` | 1 | 842 |
| `docs/qa/lead-bat-reuse/VERDICT.md` | 1 | 2,449 |
| `docs/qa/lead-bat-reuse/capture.gd` | 1 | 15,106 |
| `docs/qa/lead-bat-reuse/evidence` | 6 | 744,345 |
| `game/assets/hud/kenney-ui-pack` | 16 | 17,900 |
| `game/assets/icon.png` | 1 | 11,199 |
| `game/tests/test_octant_contract.gd` | 1 | 12,229 |
| `prototypes/archived/html-mvp-lab/ARCHIVED.md` | 1 | 678 |
| `prototypes/archived/html-mvp-lab/MVP-SMOKE.md` | 1 | 1,257 |
| `prototypes/archived/html-mvp-lab/README.md` | 1 | 3,169 |
| `prototypes/archived/html-mvp-lab/dist` | 66 | 1,537,687 |

## Cua San Hô — bảo toàn nguyên bản và cách xuất

- Raw ImageGen chính xác: [`packs/art/source/foes/cua-san-ho-2026-12-28/imagegen-raw.png`](packs/art/source/foes/cua-san-ho-2026-12-28/imagegen-raw.png), SHA256 `b4732575fb1e5add59815aaca4976049bf5423277da03cdb8f4a7c29c7c8755c`, nguồn `ebf6a80f166e9f9cab749d05142ac5633bb92f9a`. Prompt, references và source receipts đi kèm theo index; các reference bytes trùng file cũ trong nền được map, không chép lại.
- Bản fit hiện có ở [`game/assets/sprites/cua-san-ho_idle.png`](../../game/assets/sprites/cua-san-ho_idle.png), SHA256 `12f819084808e3645bb7ee755a9979d1ef7682f72d5abdeb9f53467329809dd1`. [Recipe](recipes/cua-san-ho-fit.py) và [manifest fit](recipes/cua-san-ho-fit.json) chỉ thực hiện fit xác định từ raw, không vẽ mới; giữ 8 pose, 4 hướng ×2, 480/420ms, pivot (64,119). Godot 4.8 decode PASS 8/8 riêng; nghiệm thu đồ họa native/trận đấu thuộc QA patch028, không suy từ file này.

## Giới hạn và an toàn

- Snapshot đóng băng; nhánh tạo sau snapshot không thuộc audit này. Scope gồm hình/asset/source provenance có path rõ ràng và đúng hai nhóm HOLD được yêu cầu; không tuyên bố toàn bộ repo/code/QA artifact hay âm thanh đã lưu.
- Bản sao byte-trùng ở source hiện hữu được tham chiếu trực tiếp. Giữ các path nguồn/đang dùng ổn định; trước khi sửa/xóa một path `existing_base`, chạy `verify`/bổ sung vật lý blob cũ vào kho. Không bao giờ xác nhận đã bảo toàn chỉ dựa vào SHA nếu file đích mất. Một số văn bản nguồn có whitespace/CRLF từ bản gốc; giữ nguyên bytes (không format lại bản lưu).
- Không mở quyền public mới/triển khai site, không thay save, package, art runtime hay code. Nguồn loại HOLD/candidate chỉ là tham chiếu để không tốn thêm ImageGen; hội đồng duyệt sau khi có gameplay bằng chứng.
