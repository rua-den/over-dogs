#!/usr/bin/env bash
# Dùng: GODOT=/duong/dan/godot game/tests/run_all.sh
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-Godot_v4.8-stable_win64_console.exe}"
if ! imported=$(timeout 180 "$GODOT" --headless --path . --import 2>&1); then echo "HỎNG  không nhập được tài nguyên"; echo "$imported"; exit 1; fi
failed=0; count=0
for file in tests/test_*.gd; do
  [ -e "$file" ] || continue
  count=$((count+1))
  out=$(timeout 120 "$GODOT" --headless --path . --script "res://$file" 2>&1); code=$?
  # Lỗi script của Godot không phải lúc nào cũng làm mã thoát khác 0.
  if [ $code -ne 0 ] || ! grep -q "^PASS" <<<"$out" || grep -qE "SCRIPT ERROR|Parse Error" <<<"$out"; then
    failed=1; echo "HỎNG  $file (mã $code)"; echo "$out"
  else echo "ĐẠT   $file"; grep -E "^PASS" <<<"$out"; fi
done
echo "Đã chạy $count tệp kiểm tra"
[ $count -gt 0 ] || { echo "HỎNG  không thấy tệp kiểm tra nào"; exit 1; }
exit $failed
