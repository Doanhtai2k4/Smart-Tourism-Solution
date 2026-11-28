import os
from datetime import datetime, timezone
from pathlib import Path

import firebase_admin
from firebase_admin import credentials, firestore


ROOT_DIR = Path(__file__).resolve().parent.parent
CRED_PATH = ROOT_DIR / "serviceAccountKey.json"

DESTINATIONS = [
    {
        "id": "da-nang",
        "name": "Da Nang",
        "province": "Da Nang",
        "category": "Biển",
        "tags": ["biển", "ẩm thực", "gia đình"],
        "latitude": 16.0544,
        "longitude": 108.2022,
        "description": "Thành phố biển năng động với bãi biển đẹp, ẩm thực phong phú và nhiều điểm tham quan.",
        "imageQuery": "Da Nang beach Vietnam",
        "topActivities": ["Tắm biển", "Khám phá Sơn Trà", "Thưởng thức ẩm thực"],
    },
    {
        "id": "ha-noi",
        "name": "Ha Noi",
        "province": "Ha Noi",
        "category": "Văn hóa",
        "tags": ["văn hóa", "ẩm thực", "lịch sử"],
        "latitude": 21.0285,
        "longitude": 105.8542,
        "description": "Thủ đô nghìn năm văn hiến với phố cổ, di tích lịch sử và ẩm thực đặc sắc.",
        "imageQuery": "Hanoi Old Quarter Vietnam",
        "topActivities": ["Tham quan phố cổ", "Khám phá bảo tàng", "Ăn street food"],
    },
    {
        "id": "phu-quoc",
        "name": "Phu Quoc",
        "province": "Kien Giang",
        "category": "Biển",
        "tags": ["biển", "nghỉ dưỡng", "gia đình"],
        "latitude": 10.2899,
        "longitude": 103.9840,
        "description": "Đảo ngọc với biển xanh, hoàng hôn đẹp và những khu nghỉ dưỡng ven biển.",
        "imageQuery": "Phu Quoc island beach Vietnam",
        "topActivities": ["Lặn ngắm san hô", "Ngắm hoàng hôn", "Thăm chợ đêm"],
    },
    {
        "id": "sa-pa",
        "name": "Sa Pa",
        "province": "Lao Cai",
        "category": "Núi",
        "tags": ["núi", "mạo hiểm", "văn hóa"],
        "latitude": 22.3364,
        "longitude": 103.8438,
        "description": "Thị trấn vùng cao nổi tiếng với ruộng bậc thang, khí hậu mát mẻ và văn hóa bản địa.",
        "imageQuery": "Sapa rice terraces Vietnam",
        "topActivities": ["Trekking", "Chinh phục Fansipan", "Thăm bản làng"],
    },
    {
        "id": "nha-trang",
        "name": "Nha Trang",
        "province": "Khanh Hoa",
        "category": "Biển",
        "tags": ["biển", "nghỉ dưỡng", "ẩm thực"],
        "latitude": 12.2388,
        "longitude": 109.1967,
        "description": "Thành phố biển sôi động với vịnh đẹp, đảo nhỏ và nhiều hoạt động dưới nước.",
        "imageQuery": "Nha Trang beach Vietnam",
        "topActivities": ["Đi đảo", "Lặn biển", "Tắm bùn"],
    },
    {
        "id": "da-lat",
        "name": "Da Lat",
        "province": "Lam Dong",
        "category": "Nghỉ dưỡng",
        "tags": ["núi", "nghỉ dưỡng", "ẩm thực"],
        "latitude": 11.9404,
        "longitude": 108.4583,
        "description": "Thành phố ngàn hoa lãng mạn với khí hậu se lạnh, đồi thông và cà phê đặc sản.",
        "imageQuery": "Da Lat Vietnam pine forest",
        "topActivities": ["Săn mây", "Thăm vườn hoa", "Khám phá quán cà phê"],
    },
    {
        "id": "ho-chi-minh-city",
        "name": "Ho Chi Minh City",
        "province": "Ho Chi Minh City",
        "category": "Văn hóa",
        "tags": ["văn hóa", "ẩm thực", "thành phố"],
        "latitude": 10.8231,
        "longitude": 106.6297,
        "description": "Đô thị sôi động với di tích lịch sử, khu phố đa văn hóa và ẩm thực đường phố.",
        "imageQuery": "Ho Chi Minh City Vietnam skyline",
        "topActivities": ["Tham quan di tích", "Ăn street food", "Khám phá chợ"],
    },
    {
        "id": "hoi-an",
        "name": "Hoi An",
        "province": "Quang Nam",
        "category": "Văn hóa",
        "tags": ["văn hóa", "lịch sử", "ẩm thực"],
        "latitude": 15.8801,
        "longitude": 108.3380,
        "description": "Phố cổ bên sông với đèn lồng, kiến trúc di sản và nền ẩm thực duyên dáng.",
        "imageQuery": "Hoi An ancient town Vietnam",
        "topActivities": ["Đi bộ phố cổ", "Thả đèn hoa đăng", "Đạp xe làng quê"],
    },
    {
        "id": "ha-giang",
        "name": "Ha Giang",
        "province": "Ha Giang",
        "category": "Mạo hiểm",
        "tags": ["núi", "mạo hiểm", "văn hóa"],
        "latitude": 22.7662,
        "longitude": 104.9389,
        "description": "Cung đường núi hùng vĩ dành cho những chuyến phượt và khám phá vùng cao.",
        "imageQuery": "Ha Giang loop Vietnam mountains",
        "topActivities": ["Đi xe máy", "Ngắm đèo Mã Pí Lèng", "Thăm chợ vùng cao"],
    },
    {
        "id": "ninh-binh",
        "name": "Ninh Binh",
        "province": "Ninh Binh",
        "category": "Thiên nhiên",
        "tags": ["thiên nhiên", "văn hóa", "gia đình"],
        "latitude": 20.2506,
        "longitude": 105.9745,
        "description": "Vùng non nước với sông ngầm, núi đá vôi và những di sản văn hóa đặc sắc.",
        "imageQuery": "Ninh Binh Trang An Vietnam",
        "topActivities": ["Đi thuyền Tràng An", "Thăm chùa", "Đạp xe"],
    },
    {
        "id": "ha-long-bay",
        "name": "Ha Long Bay",
        "province": "Quang Ninh",
        "category": "Thiên nhiên",
        "tags": ["biển", "thiên nhiên", "gia đình"],
        "latitude": 20.9101,
        "longitude": 107.1839,
        "description": "Di sản thiên nhiên thế giới với hàng nghìn đảo đá vôi giữa làn nước xanh.",
        "imageQuery": "Ha Long Bay Vietnam",
        "topActivities": ["Du thuyền", "Chèo kayak", "Thăm hang động"],
    },
    {
        "id": "hue",
        "name": "Huế",
        "province": "Huế",
        "category": "Văn hóa",
        "tags": ["văn hóa", "lịch sử", "ẩm thực"],
        "latitude": 16.4637,
        "longitude": 107.5909,
        "description": "Cố đô nổi bật với Đại Nội, lăng tẩm triều Nguyễn và nét ẩm thực đặc trưng.",
        "imageQuery": "Hue Imperial City Vietnam",
        "topActivities": ["Tham quan Đại Nội", "Khám phá lăng tẩm", "Thưởng thức ẩm thực Huế"],
    },
    {
        "id": "quy-nhon",
        "name": "Quy Nhơn",
        "province": "Bình Định",
        "category": "Biển",
        "tags": ["biển", "thiên nhiên", "ẩm thực"],
        "latitude": 13.7820,
        "longitude": 109.2196,
        "description": "Thành phố biển yên bình với bãi biển dài, ghềnh đá và các làng chài ven bờ.",
        "imageQuery": "Quy Nhon beach Vietnam",
        "topActivities": ["Tắm biển", "Thăm Eo Gió", "Thưởng thức hải sản"],
    },
    {
        "id": "mui-ne",
        "name": "Mũi Né",
        "province": "Bình Thuận",
        "category": "Biển",
        "tags": ["biển", "thiên nhiên", "mạo hiểm"],
        "latitude": 10.9333,
        "longitude": 108.2833,
        "description": "Điểm nghỉ dưỡng ven biển nổi tiếng với đồi cát, làng chài và hoạt động thể thao nước.",
        "imageQuery": "Mui Ne sand dunes Vietnam",
        "topActivities": ["Tham quan đồi cát", "Chèo ván diều", "Ngắm bình minh ở làng chài"],
    },
    {
        "id": "can-tho",
        "name": "Cần Thơ",
        "province": "Cần Thơ",
        "category": "Văn hóa",
        "tags": ["sông nước", "ẩm thực", "văn hóa"],
        "latitude": 10.0452,
        "longitude": 105.7469,
        "description": "Thành phố miền Tây gắn với chợ nổi, vườn cây ăn trái và văn hóa sông nước.",
        "imageQuery": "Can Tho floating market Vietnam",
        "topActivities": ["Thăm chợ nổi Cái Răng", "Đi thuyền trên sông", "Khám phá vườn trái cây"],
    },
    {
        "id": "phong-nha",
        "name": "Phong Nha",
        "province": "Quảng Bình",
        "category": "Thiên nhiên",
        "tags": ["thiên nhiên", "mạo hiểm", "hang động"],
        "latitude": 17.5902,
        "longitude": 106.2833,
        "description": "Vùng núi đá vôi với hệ thống hang động, sông ngầm và cảnh quan thiên nhiên đặc sắc.",
        "imageQuery": "Phong Nha cave Vietnam",
        "topActivities": ["Tham quan động Phong Nha", "Khám phá động Thiên Đường", "Đi thuyền trên sông Son"],
    },
    {
        "id": "cat-ba",
        "name": "Cát Bà",
        "province": "Hải Phòng",
        "category": "Thiên nhiên",
        "tags": ["biển", "đảo", "thiên nhiên"],
        "latitude": 20.7278,
        "longitude": 107.0482,
        "description": "Quần đảo có vịnh biển, bãi tắm và vườn quốc gia phù hợp cho nghỉ dưỡng, khám phá.",
        "imageQuery": "Cat Ba Island Vietnam",
        "topActivities": ["Du thuyền trên vịnh", "Thăm vườn quốc gia", "Tắm biển"],
    },
    {
        "id": "con-dao",
        "name": "Côn Đảo",
        "province": "Bà Rịa - Vũng Tàu",
        "category": "Biển",
        "tags": ["biển", "đảo", "lịch sử"],
        "latitude": 8.6881,
        "longitude": 106.6080,
        "description": "Quần đảo có bãi biển hoang sơ, hệ sinh thái biển và các di tích lịch sử.",
        "imageQuery": "Con Dao island Vietnam",
        "topActivities": ["Tắm biển", "Thăm di tích lịch sử", "Khám phá thiên nhiên"],
    },
    {
        "id": "cao-bang",
        "name": "Cao Bằng",
        "province": "Cao Bằng",
        "category": "Thiên nhiên",
        "tags": ["núi", "thác nước", "văn hóa"],
        "latitude": 22.6657,
        "longitude": 106.2570,
        "description": "Vùng núi phía Bắc với thác Bản Giốc, hồ, hang động và bản làng địa phương.",
        "imageQuery": "Ban Gioc waterfall Cao Bang Vietnam",
        "topActivities": ["Thăm thác Bản Giốc", "Khám phá động Ngườm Ngao", "Tìm hiểu văn hóa địa phương"],
    },
    {
        "id": "buon-ma-thuot",
        "name": "Buôn Ma Thuột",
        "province": "Đắk Lắk",
        "category": "Văn hóa",
        "tags": ["cà phê", "văn hóa", "thiên nhiên"],
        "latitude": 12.6667,
        "longitude": 108.0500,
        "description": "Thành phố cao nguyên được biết đến với văn hóa cà phê và cảnh quan Tây Nguyên.",
        "imageQuery": "Buon Ma Thuot coffee Vietnam",
        "topActivities": ["Thăm bảo tàng cà phê", "Thưởng thức cà phê địa phương", "Khám phá thác nước"],
    },
    {
        "id": "moc-chau",
        "name": "Mộc Châu",
        "province": "Sơn La",
        "category": "Thiên nhiên",
        "tags": ["núi", "thiên nhiên", "văn hóa"],
        "latitude": 20.8400,
        "longitude": 104.6500,
        "description": "Cao nguyên với đồi chè, thung lũng, mùa hoa và các bản làng vùng cao.",
        "imageQuery": "Moc Chau tea hills Vietnam",
        "topActivities": ["Thăm đồi chè", "Khám phá thác Dải Yếm", "Trải nghiệm văn hóa bản địa"],
    },
]

DESTINATION_IMAGES = {
    "da-nang": "https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=900&q=85",
    "ha-noi": "https://images.unsplash.com/photo-1528127269322-539801943592?auto=format&fit=crop&w=900&q=85",
    "phu-quoc": "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=900&q=85",
    "sa-pa": "https://images.unsplash.com/photo-1528127269322-539801943592?auto=format&fit=crop&w=900&q=85",
    "nha-trang": "https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=900&q=85",
    "da-lat": "https://images.unsplash.com/photo-1519501025264-65ba15a82390?auto=format&fit=crop&w=900&q=85",
    "ho-chi-minh-city": "https://images.unsplash.com/photo-1583417319070-4a69db38a482?auto=format&fit=crop&w=900&q=85",
    "hoi-an": "https://images.unsplash.com/photo-1559592413-7cec4d0cae2b?auto=format&fit=crop&w=900&q=85",
    "ha-giang": "https://images.unsplash.com/photo-1528127269322-539801943592?auto=format&fit=crop&w=900&q=85",
    "ninh-binh": "https://images.unsplash.com/photo-1528127269322-539801943592?auto=format&fit=crop&w=900&q=85",
    "ha-long-bay": "https://images.unsplash.com/photo-1528127269322-539801943592?auto=format&fit=crop&w=900&q=85",
}


def seed_destinations():
    if not CRED_PATH.exists():
        raise FileNotFoundError(f"Khong tim thay file: {CRED_PATH}")

    if not firebase_admin._apps:
        firebase_admin.initialize_app(credentials.Certificate(str(CRED_PATH)))

    db = firestore.client()
    now = datetime.now(timezone.utc)
    batch = db.batch()
    pending_writes = 0
    added_count = 0
    skipped_count = 0

    destination_ids = [destination["id"] for destination in DESTINATIONS]
    if len(destination_ids) != len(set(destination_ids)):
        raise ValueError("DESTINATIONS contains duplicate IDs.")

    for destination in DESTINATIONS:
        destination_id = destination["id"]
        document = db.collection("destinations").document(destination_id)
        if document.get().exists:
            skipped_count += 1
            continue

        image_url = DESTINATION_IMAGES.get(destination_id)
        payload = {
            **destination,
            "images": [image_url] if image_url else [],
            "suitableFor": ["Solo", "Couples", "Family", "Friends"],
            "averageRating": 4.5,
            "ratingCount": 0,
            "viewCount": 0,
            "favoriteCount": 0,
            "trendingScore": len(DESTINATIONS) - DESTINATIONS.index(destination),
            "nameLowerCase": destination["name"].lower(),
            "country": "Viet Nam",
            "bestTimeToVisit": ["Quanh nam"],
            "budgetLevel": "$$",
            "idealDuration": 3,
            "searchKeywords": [destination["name"], *destination["tags"]],
            "createdAt": now,
            "updatedAt": now,
        }
        batch.set(document, payload)
        pending_writes += 1
        added_count += 1

        if pending_writes == 450:
            batch.commit()
            batch = db.batch()
            pending_writes = 0

    if pending_writes:
        batch.commit()
    print(
        f"Da them {added_count} dia diem moi; bo qua {skipped_count} ID da ton tai."
    )


if __name__ == "__main__":
    seed_destinations()