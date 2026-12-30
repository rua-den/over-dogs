extends RefCounted
## Câu chữ về cún và quái. battle/ không chứa chữ nên để ở giao diện.

const ROLES := {"do": "Đỡ đòn", "can": "Cắn", "sua": "Sủa xa", "ho": "Hỗ trợ"}
## mã chiêu -> [tên, tập tính một dòng]
const SKILLS := {
	"brace": ["Bám chân", "Mỗi 4 lượt, giữ chân một bạn trong 2 ô trước gió đẩy hoặc nam châm kéo đã báo. Chặn một lần dời ô, không chặn sát thương."],
	"guard": ["Che bạn", "Chạy tới bạn dưới nửa máu, dựng khiên, kéo quái về mình."],
	"herd": ["Lùa bầy", "Đẩy quái vào giữa một ô, làm chậm lượt của nó."],
	"aura": ["Ôm ấm", "Hồi máu các bạn đứng sát bên."],
	"nip": ["Cắn gót", "Cắn mạnh, lùi nửa thanh; quái quay sang đánh Milo."],
	"dig": ["Đào hầm", "Chui ra sau con đánh xa mà cắn."],
	"leap": ["Vồ", "Nhảy vào con yếu nhất; hạ được thì sớm tới lượt."],
	"bark": ["Sủa vang", "Trúng cả quái bên cạnh; hạ quái thì tha đồ cho bạn."],
	"mark": ["Đánh hơi", "Đánh dấu: quái chịu thêm sát thương của cả đàn."],
	"trick": ["Làm trò", "Hai quái đứng xem, bị lùi thanh."],
	"howl": ["Hú", "Bạn gần được thêm thanh; quái gần nhắm vào Mây."],
	"nap": ["Ngủ khì", "Ngáy hồi máu mọi bạn trong 2 ô."],
	"zoom": ["Chạy cuồng", "Dựng khiên cho bạn gần rồi vụt sang cánh kia."],
}
## Live captions describe the action; the deliberate skill card retains its character copy.
const LIVE_DESCRIPTIONS := {
	"nip": "Cắn mạnh, lùi nửa thanh; quái quay sang đánh cún vừa cắn.",
	"howl": "Bạn gần được thêm thanh; quái gần nhắm vào cún vừa hú.",
}

static func live_description(skill: String) -> String:
	return OdLocale.text(LIVE_DESCRIPTIONS.get(skill, SKILLS[skill][1]))


const FOES := {
	"mau-sao-tinh": "Trùm: đổi sườn giáp và tách bào tử sau khi báo trước. Đọc dấu trên bàn.",
	"ran-nuoc": "Cắn từ cách một ô, nhắm con gần nhất.",
	"chau-chau": "Nhanh, lẻn tới con ít máu nhất.",
	"ran-dau-dan": "Đánh xa hai ô, chọn con ít máu nhất.",
	"bu-nhin-rom": "Trùm: dọa lùi tối đa hai cún đứng gần. Đừng dồn vào hàng cuối.",
	"cua-dong": "Có vỏ: đòn thường bớt đau, chiêu đánh đủ.",
	"cua-da": "Vỏ dày: đòn thường bớt đau, chiêu đánh đủ.",
	"thuong-luong": "Trùm: lấy đà rồi đánh lan. Đừng đứng sát.",
	"bao-tu-sao": "Báo ô tách trước một lượt; chỉ tách một đợt, tối đa số con của màn.",
	"bao-tu-con": "Bào tử con chỉ đánh thường; không tự tách.",
	"bo-vo-trang": "Vỏ trăng cản đòn thường; chiêu đánh xuyên vỏ.",
	"ken-nhat-thuc": "Kéo về cọc đã báo; không kéo qua ô đang có quân hoặc vật cản.",
	"bo-tu": "Báo cọc neo trước một lượt, sau đó kéo cún trong vùng một ô trống về cọc.",
	"sua-quy-dao": "Đứng xa đánh cún yếu trong tầm.",
	"cu-giap-cuc-quang": "Đổi sườn giáp sau một lượt báo trước. Tách đội đánh từ hai sườn hoặc cùng cột.",
	"bo-guong": "Giảm 35% sát thương từ sườn đang che. Sườn kia và cùng cột không chịu giảm bởi phiến.",
	"sua-den": "Đứng xa đánh cún yếu trong tầm.",
	"ca-duoi-mua-gio": "Nghiêng cánh báo hàng và hướng gió. Lượt kế đánh rồi đẩy cún còn đứng trong hàng đó.",
	"cua-san-ho": "Vỏ san hô cản đòn thường. Chiêu đánh đủ.",
	"bo-ken-gio": "Phồng bụng báo trước hàng và hướng gió. Đẩy mỗi cún một ô trống ở lượt kế.",
	"nhen-cap": "Căng dây một lượt, sau đó đánh đúng đoạn giữa hai cột, kể cả khi cún đã rời đi.",
	"buom-den": "Khi chưa đánh được, chọn đường ngắn qua ô sáng hoặc ô kề đèn.",
	"cua-sat": "Vỏ sắt cản đòn thường. Chiêu đánh đủ; có thể đi vòng.",
	"bo-beo": "Bám cọc: dòng chảy không đẩy được nó khi đứng trên cọc.",
	"co-suong": "Mổ con xa nhất trong tầm; đừng để cún yếu lộ sau lưng.",
	"luon-mang-luoi": "Vây chữ V báo cột sắp lướt. Đứng tách cột để giảm số cún trúng.",
	"chuot": "Đánh con gần nhất.",
	"chuot-lau": "Lẻn tới con ít máu nhất.",
	"chuot-dau-dan": "To khỏe, đánh đau.",
	"bo": "Có vỏ: đòn thường bớt đau, chiêu đánh đủ.",
	"qua": "Đứng xa, mổ con ít máu nhất.",
	"qua-den": "Đứng xa, mổ con gần nhất.",
	"coc": "Trâu máu, phóng lưỡi gần.",
	"lua": "Đứng xa, đốt con ít máu nhất.",
	"ho-ve": "Trùm: lấy đà rồi quét ngang các con đứng sát.",
	"doi-kho": "Dơi trong kho: bay sà vào con yếu trong tầm.",
	"doi-dau-dan": "Dơi Đầu Đàn: bền hơn và chọn con yếu.",
	"vua-chuot": "Đến lượt thứ ba, gọi tối đa hai chuột vào ô trống. Chỉ gọi một lần.",
	"oc-buou": "Ốc có vỏ: đòn thường bớt đau; chiêu gây sát thương đánh đủ.",
	"oc-me": "Ốc Mẹ Men Rạn: lấy đà rồi quét. Chiêu đánh xuyên vỏ ốc.",
	"cua-gom": "Có vỏ: đòn thường bớt đau, chiêu đánh đủ.",
	"coc-tia": "Trùm: lấy đà rồi đánh lan. Đừng đứng sát.",
}
