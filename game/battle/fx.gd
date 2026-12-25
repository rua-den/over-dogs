class_name Fx
extends RefCounted
## Số nguyên phần nghìn: một quy tắc làm tròn duy nhất cho battle/ và meta/.

const ONE := 1000


## v * pm / 1000, làm tròn nửa lên. Chỉ dùng cho số không âm.
@warning_ignore("integer_division")
static func mul(v: int, pm: int) -> int:
	return (v * pm + 500) / 1000


## Đổi lực phần nghìn về điểm máu, ít nhất 1. Chỉ gọi một lần ở cuối.
@warning_ignore("integer_division")
static func points(milli: int) -> int:
	return maxi(1, (milli + 500) / 1000)
