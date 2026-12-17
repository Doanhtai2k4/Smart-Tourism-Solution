import os
import json
import asyncio
import httpx
import math
import re
import unicodedata
import logging
import tensorflow as tf
from datetime import datetime, timedelta, timezone
from fastapi import HTTPException
from groq import AsyncGroq
from firebase_admin import firestore
from typing import List, Dict, Any, Optional, Tuple
from dotenv import load_dotenv
import random
import string
from urllib.parse import urlparse

from models.schemas import (
    ChatRequest,
    ItineraryAdjustmentRequest,
    PackingListRequest,
    TripPlanRequest,
)
from .ai_prompt_builder import AiPromptBuilder

# Load environment variables
load_dotenv()

logger = logging.getLogger(__name__)


class AiService:
    """
    Dịch vụ AI tích hợp Groq (Llama-3) cho việc lập lịch trình du lịch và chatbot.
    
    [INTERNAL WIRING – Monolith]
    Hàm generate_trip() giờ đây nhận `user_id` từ request, gọi trực tiếp
    Two-Tower recommendation model (đã load sẵn trong lifespan của main.py),
    lấy danh sách địa điểm cá nhân hóa và chèn vào RAG context trước khi
    gọi Groq, giúp Llama-3 tạo lịch trình phù hợp với sở thích cụ thể của user.
    
    Migrated from trip_ai_backend → triphero_api (Monolith architecture).
    """

    def __init__(self, loaded_model=None, db=None):
        """
        Args:
            loaded_model: TensorFlow Two-Tower SavedModel (được inject từ main.py).
            db: Firestore client (được inject từ main.py).
        """
        # API Keys
        self.groq_key = os.getenv("GROQ_API_KEY")
        self.unsplash_key = os.getenv("UNSPLASH_ACCESS_KEY")
        self.placeholder_url = "https://images.unsplash.com/photo-1507525428034-b723cf961d3e"

        # Model chat hiện có trong Groq project.
        self.model_id = "openai/gpt-oss-120b"

        # [INTERNAL WIRING] Tham chiếu đến Two-Tower Model và Firestore DB
        # được inject từ lifespan() của main.py
        self._tf_model = loaded_model
        self._db = db
        # Configure Groq Client
        if self.groq_key:
            self.client = AsyncGroq(api_key=self.groq_key)
        else:
            self.client = None
            logger.warning("⚠️  GROQ_API_KEY không tìm thấy. AiService sẽ không hoạt động!")

    # ─── Dependency Injection (gọi sau khi lifespan khởi tạo xong) ──────────────
    def set_dependencies(self, loaded_model, db):
        """Cho phép cập nhật model/db sau khi server khởi động (dùng trong lifespan)."""
        self._tf_model = loaded_model
        self._db = db
        logger.info("✅ AiService: TF Model và Firestore DB đã được inject thành công.")

    def generate_share_code(self, length: int = 6) -> str:
        """Sinh mã chia sẻ ngẫu nhiên gồm chữ hoa và số."""
        chars = string.ascii_uppercase + string.digits
        return ''.join(random.choice(chars) for _ in range(length))

    # ─── Unsplash Image Fetching ──────────────────────────────────────────────────

    async def _fetch_single_image(self, client: httpx.AsyncClient, query: str) -> str:
        """Lấy URL ảnh landscape từ Unsplash."""
        try:
            trimmed_query = query.strip()
            if not trimmed_query:
                return self.placeholder_url

            if not self.unsplash_key:
                return f"https://source.unsplash.com/1200x675/?{trimmed_query},landscape"

            params = {"query": trimmed_query, "orientation": "landscape", "per_page": "1"}
            headers = {"Authorization": f"Client-ID {self.unsplash_key}"}

            response = await client.get(
                "https://api.unsplash.com/search/photos",
                params=params, headers=headers, timeout=8.0
            )

            if response.status_code == 200:
                data = response.json()
                results = data.get("results")
                if results and len(results) > 0:
                    urls = results[0].get("urls", {})
                    return urls.get("regular") or urls.get("raw") or None
            else:
                logger.warning(f"⚠️ Unsplash API error {response.status_code}: {response.text}")
                return None

            return None
        except Exception as e:
            logger.error(f"❌ Error fetching image cho '{query}': {e}")
            return None

    async def enrich_images_with_unsplash(self, keywords: List[str]) -> List[str]:
        """Lấy danh sách ảnh từ Unsplash song song (parallel)."""
        if not keywords:
            return []
        async with httpx.AsyncClient() as client:
            tasks = [self._fetch_single_image(client, kw) for kw in keywords]
            results = await asyncio.gather(*tasks)
            # Lọc bỏ các ảnh bị lỗi (None)
            return [url for url in results if url]

    # ─── Groq API Core ────────────────────────────────────────────────────────────

    async def _call_ai_core(
        self,
        prompt: str,
        is_json: bool = True,
        chat_history: Optional[List[Dict[str, str]]] = None,
        model_id: Optional[str] = None
    ) -> str:
        """Hàm trung tâm gọi Groq API với cơ chế AUTO-RETRY."""
        if not self.client:
            raise HTTPException(status_code=500, detail="Thiếu GROQ_API_KEY trong cấu hình server.")

        max_retries = 3
        delay_seconds = 2
        selected_model = model_id or self.model_id

        # Chuẩn bị messages
        messages = []
        if chat_history:
            messages.extend(chat_history)

        messages.append({"role": "user", "content": prompt})

        for attempt in range(max_retries):
            try:
                logger.info(f"🤖 Đang gọi Groq model: {selected_model} (Lần thử {attempt + 1}/{max_retries})...")

                response = await self.client.chat.completions.create(
                    model=selected_model,
                    messages=messages,
                    temperature=0.7,
                    max_tokens=6000 if selected_model == self.model_id else 2000,
                    response_format={"type": "json_object"} if is_json else None
                )

                return response.choices[0].message.content

            except Exception as e:
                error_msg = str(e)
                logger.error(f"--- LỖI HỆ THỐNG AI (TỪ GROQ) --- Model: {self.model_id} | Error: {error_msg}")

                # Kiểm tra lỗi Rate Limit hoặc Service Unavailable
                if "rate_limit" in error_msg.lower() or "overloaded" in error_msg.lower() or "503" in error_msg:
                    if attempt < max_retries - 1:
                        logger.warning(f"⚠️ Groq đang bận. Tự động thử lại sau {delay_seconds} giây...")
                        await asyncio.sleep(delay_seconds)
                        continue
                    else:
                        raise HTTPException(
                            status_code=503,
                            detail="Máy chủ Groq hiện đang quá tải. Vui lòng thử lại sau!"
                        )
                else:
                    raise HTTPException(
                        status_code=500,
                        detail=f"Lỗi AI ({self.model_id}): {error_msg}"
                    )

    def _clean_json_response(self, text: str) -> str:
        """
        Post-processing pipeline làm sạch response từ Groq trước khi json.loads().

        Xử lý các trường hợp LLM vẫn cố tình sinh ra:
          - Markdown code block: ```json ... ``` hoặc ``` ... ```
          - Văn bản giải thích trước/sau JSON
          - Trailing whitespace / newline thừa
          - BOM character (byte order mark)

        Pipeline 5 bước:
          1. Xóa BOM nếu có
          2. Strip markdown code fences (```json, ```)
          3. Tìm boundary JSON thực sự (bắt đầu từ '{' đầu tiên)
          4. Tìm đóng JSON ('}' cuối cùng tương ứng)
          5. Strip whitespace cuối
        """
        if not text:
            return "{}"

        # ── Bước 1: Xóa BOM và whitespace đầu/cuối ──────────────────────────
        text = text.strip().lstrip('\ufeff')

        # ── Bước 2: Bóc markdown code fence nếu có ───────────────────────────
        # Xử lý: ```json\n{...}\n``` hoặc ```\n{...}\n```
        text = re.sub(
            r'^```(?:json)?\s*\n?',   # opening fence
            '',
            text,
            flags=re.IGNORECASE
        )
        text = re.sub(
            r'\n?```\s*$',            # closing fence
            '',
            text,
            flags=re.IGNORECASE
        )
        text = text.strip()

        # ── Bước 3: Tìm vị trí '{' đầu tiên (bỏ qua văn bản trước JSON) ─────
        json_start = text.find('{')
        if json_start == -1:
            logger.error("_clean_json_response: Khong tim thay ky tu '{' trong response.")
            return "{}"
        if json_start > 0:
            logger.warning(
                f"_clean_json_response: Bo qua {json_start} ky tu thua truoc JSON."
            )
            text = text[json_start:]

        # ── Bước 4: Tìm vị trí '}' cuối cùng (bỏ qua văn bản sau JSON) ──────
        json_end = text.rfind('}')
        if json_end == -1:
            logger.error("_clean_json_response: Khong tim thay ky tu '}' trong response.")
            return "{}"
        if json_end < len(text) - 1:
            logger.warning(
                f"_clean_json_response: Bo qua {len(text) - json_end - 1} ky tu thua sau JSON."
            )
            text = text[:json_end + 1]

        # ── Bước 5: Strip lần cuối ────────────────────────────────────────────
        return text.strip()

    # ─── [INTERNAL WIRING] Recommendation Service ────────────────────────────────

    async def get_personalized_places(self, user_id: str) -> List[Dict[str, Any]]:
        """
        [INTERNAL WIRING - Phương thức cầu nối cốt lõi]
        
        Gọi trực tiếp Two-Tower TensorFlow model (đã được load sẵn trong lifespan)
        để lấy danh sách ID địa điểm được cá nhân hóa cho user_id.
        
        Sau đó tra cứu Firestore để lấy thông tin đầy đủ của từng địa điểm,
        trả về list[Dict] chuẩn để AiPromptBuilder.prepare_optimal_rag_context()
        có thể sử dụng.
        
        Returns:
            List[Dict[str, Any]]: Danh sách địa điểm với đầy đủ fields:
                id, name, province, category, latitude, longitude,
                trendingScore, rating, idealDuration
        """
        if not self._tf_model:
            logger.warning("⚠️  Two-Tower model chưa được load. Bỏ qua personalization.")
            return []

        try:
            # 1. Chạy inference Two-Tower Model
            logger.info(f"🔍 Đang lấy recommendations cá nhân hóa cho user: {user_id}")
            input_tensor = tf.constant([user_id])
            scores, destination_ids = self._tf_model(input_tensor)

            # 2. Decode bytes → UTF-8 strings
            raw_ids = destination_ids[0].numpy()
            recommended_ids = [
                dest_id.decode("utf-8") if isinstance(dest_id, bytes) else str(dest_id)
                for dest_id in raw_ids
            ][:20]  # Lấy top 20

            logger.info(f"✅ Two-Tower gợi ý {len(recommended_ids)} địa điểm cho user '{user_id}'")

            # 3. Tra cứu Firestore để lấy thông tin chi tiết
            if not self._db:
                logger.warning("⚠️  Firestore DB chưa kết nối. Trả về raw IDs dạng minimal.")
                # Trả về minimal format để RAG vẫn hoạt động (không có province filter)
                return [{"id": dest_id, "name": dest_id, "province": ""} for dest_id in recommended_ids]

            # Batch get từ Firestore collection 'destinations'
            places = []
            destinations_ref = self._db.collection("destinations")

            for dest_id in recommended_ids:
                try:
                    doc = destinations_ref.document(dest_id).get()
                    if doc.exists:
                        place_data = doc.to_dict()
                        place_data['id'] = dest_id
                        places.append(place_data)
                except Exception as e:
                    logger.warning(f"⚠️  Không thể fetch địa điểm '{dest_id}': {e}")
                    continue

            logger.info(f"📍 Fetch thành công {len(places)}/{len(recommended_ids)} địa điểm từ Firestore.")
            return places

        except Exception as e:
            logger.error(f"❌ Lỗi khi lấy personalized places cho user '{user_id}': {e}")
            return []

    async def get_cold_start_places(self, user_id: str, limit: int = 20) -> List[Dict[str, Any]]:
        """
        [COLD START ENGINE]
        Lấy danh sách địa điểm cá nhân hóa dựa trên sở thích đã chọn của người dùng lúc đăng ký
        (trong collection `user_profiles/{user_id}`).
        """
        if not self._db:
            logger.warning("⚠️ Firestore DB chưa kết nối. get_cold_start_places() fallback sang get_trending_places().")
            return await self.get_trending_places(limit=limit)

        try:
            # 1. Truy vấn sở thích người dùng từ Firestore (đồng bộ)
            profile_doc = self._db.collection("user_profiles").document(user_id).get()
            if not profile_doc.exists:
                logger.info(f"🧊 Không tìm thấy profile cho user '{user_id}'. Fallback sang get_trending_places().")
                return await self.get_trending_places(limit=limit)

            profile_data = profile_doc.to_dict()
            preferences = profile_data.get("preferences", {})
            if not preferences:
                logger.info(f"🧊 User '{user_id}' không có preferences. Fallback sang get_trending_places().")
                return await self.get_trending_places(limit=limit)

            logger.info(f"🎯 Đang tính toán Cold Start places dựa trên preferences của user '{user_id}': {list(preferences.keys())}")

            # 2. Lấy một pool các địa điểm phổ biến để chấm điểm (ví dụ: top 60)
            pool_docs = (
                self._db.collection("destinations")
                .order_by("trendingScore", direction="DESCENDING")
                .limit(60)
                .stream()
            )
            pool_places = [{"id": doc.id, **doc.to_dict()} for doc in pool_docs]
            if not pool_places:
                # Fallback nếu không sort được
                pool_docs = self._db.collection("destinations").limit(60).stream()
                pool_places = [{"id": doc.id, **doc.to_dict()} for doc in pool_docs]

            # Bản đồ ánh xạ từ key của preferences sang các từ khóa tìm kiếm trong category/tags
            interest_keywords = {
                'Biển đảo': ['biển', 'đảo', 'vịnh', 'bãi tắm', 'bãi biển', 'sea', 'beach'],
                'Leo núi': ['núi', 'leo núi', 'trekking', 'mountain', 'climb'],
                'Ẩm thực': ['ẩm thực', 'ăn uống', 'quán', 'nhà hàng', 'chợ', 'food', 'eat'],
                'Văn hóa': ['văn hóa', 'truyền thống', 'nghệ thuật', 'làng nghề', 'culture'],
                'Cắm trại': ['cắm trại', 'camping', 'dã ngoại'],
                'Nghỉ dưỡng': ['nghỉ dưỡng', 'resort', 'spa', 'khách sạn', 'luxury'],
                'Mạo hiểm': ['mạo hiểm', 'adventure', 'khám phá', 'thác', 'hang động', 'cave'],
                'Chụp ảnh': ['chụp ảnh', 'check-in', 'view đẹp', 'sống ảo', 'photo'],
                'Lịch sử': ['lịch sử', 'di tích', 'cổ kính', 'bảo tàng', 'history'],
                'Mua sắm': ['mua sắm', 'chợ', 'mall', 'shopping'],
                'Tâm linh': ['tâm linh', 'chùa', 'đền', 'nhà thờ', 'miếu', 'pagoda', 'temple'],
                'Sinh thái': ['sinh thái', 'thiên nhiên', 'rừng', 'vườn', 'nature'],
                'Lễ hội': ['lễ hội', 'festival', 'sự kiện', 'event'],
                'Thể thao': ['thể thao', 'sport', 'hoạt động'],
                'Sông nước': ['sông nước', 'sông', 'hồ', 'suối', 'chèo thuyền', 'river', 'lake'],
                'Vườn quốc gia': ['vườn quốc gia', 'rừng', 'bảo tồn', 'national park']
            }

            scored_places = []
            for place in pool_places:
                # Điểm cơ bản dựa trên trendingScore
                trending_score = float(place.get("trendingScore", 0.0))
                rating = float(place.get("averageRating" if "averageRating" in place else "rating", 0.0))
                
                # Normalize trending score và rating thành một base score
                base_score = (trending_score * 0.1) + (rating * 2.0)
                
                match_score = 0.0
                place_category = str(place.get("category", "")).lower()
                place_tags = str(place.get("tags", "")).lower()

                # Cộng điểm dựa trên mức độ phù hợp với sở thích của người dùng
                for pref_key, weight in preferences.items():
                    weight_val = float(weight)
                    
                    # 1. Kiểm tra nếu là sở thích
                    if pref_key in interest_keywords:
                        keywords = interest_keywords[pref_key]
                        # Nếu category chứa bất kỳ từ khóa nào
                        if any(kw in place_category for kw in keywords):
                            match_score += weight_val * 20.0
                        # Nếu tags chứa bất kỳ từ khóa nào
                        elif any(kw in place_tags for kw in keywords):
                            match_score += weight_val * 10.0
                    
                    # 2. Kiểm tra nếu là bạn đồng hành
                    elif pref_key in ['Một mình', 'Cặp đôi', 'Gia đình', 'Nhóm bạn']:
                        companion_lower = pref_key.lower()
                        place_suitable = [str(x).lower() for x in place.get("suitableFor", [])]
                        if companion_lower in place_suitable or companion_lower in place_category or companion_lower in place_tags:
                            match_score += weight_val * 15.0
                    
                    # 3. Kiểm tra nếu là mức ngân sách
                    elif pref_key in ['$', '$$', '$$$']:
                        place_budget = str(place.get("budgetLevel", place.get("budget", ""))).lower()
                        if pref_key in place_budget or pref_key in place_tags:
                            match_score += weight_val * 15.0

                total_score = base_score + match_score
                scored_places.append((place, total_score))

            # Sắp xếp danh sách theo điểm số giảm dần
            scored_places.sort(key=lambda x: x[1], reverse=True)
            
            # Trích xuất top places
            final_places = [item[0] for item in scored_places[:limit]]
            logger.info(f"✨ Đã chọn lọc thành công {len(final_places)} địa điểm Cold Start cá nhân hóa dựa trên sở thích.")
            return final_places

        except Exception as e:
            logger.error(f"❌ Lỗi khi tính toán Cold Start places: {e}")
            return await self.get_trending_places(limit=limit)

    async def get_trending_places(self, limit: int = 20) -> List[Dict[str, Any]]:
        """
        [COLD START FALLBACK]
        Lấy danh sách địa điểm phổ biến nhất từ Firestore, sắp xếp theo
        trendingScore giảm dần. Dùng trong 2 trường hợp:
          1. Người dùng ẩn danh (không có user_id).
          2. Người dùng mới — Two-Tower chưa đủ dữ liệu (< 5 địa điểm).

        Args:
            limit: Số địa điểm tối đa cần lấy (mặc định 20).

        Returns:
            List[Dict[str, Any]]: Danh sách địa điểm sorted by trendingScore DESC.
        """
        if not self._db:
            logger.warning("⚠️  Firestore DB chưa kết nối. get_trending_places() trả về rỗng.")
            return []
        try:
            docs = (
                self._db.collection("destinations")
                .order_by("trendingScore", direction="DESCENDING")
                .limit(limit)
                .stream()
            )
            places = [{"id": doc.id, **doc.to_dict()} for doc in docs]
            logger.info(f"📈 get_trending_places(): Lấy được {len(places)} địa điểm trending.")
            return places
        except Exception as e:
            # Fallback: Firestore có thể cần index — thử lấy không sort
            logger.warning(f"⚠️  Không thể sort trendingScore (cần Firestore index?): {e}")
            try:
                docs = self._db.collection("destinations").limit(limit).stream()
                return [{"id": doc.id, **doc.to_dict()} for doc in docs]
            except Exception as e2:
                logger.error(f"❌ get_trending_places() hoàn toàn thất bại: {e2}")
                return []

    # ─── Main Business Logic ──────────────────────────────────────────────────────

    # ────────────────────────────────────────────────────────────────────────────
    # RAG SOURCE SELECTION — Ngưỡng phân loại Cold Start
    # ────────────────────────────────────────────────────────────────────────────
    _COLD_START_THRESHOLD = 5
    """
    Số lượng địa điểm tối thiểu Two-Tower cần trả về để coi là "đủ dữ liệu".
    Nếu < ngưỡng này → kích hoạt Cold Start fallback (dùng Trending).
    """

    @staticmethod
    def _weather_description(code: Any) -> str:
        try:
            weather_code = int(code)
        except (TypeError, ValueError):
            return "chưa xác định"

        descriptions = {
            0: "trời quang",
            1: "chủ yếu trời quang",
            2: "có mây rải rác",
            3: "nhiều mây",
            45: "sương mù",
            48: "sương mù đóng băng",
            51: "mưa phùn nhẹ",
            53: "mưa phùn vừa",
            55: "mưa phùn dày",
            56: "mưa phùn đóng băng nhẹ",
            57: "mưa phùn đóng băng dày",
            61: "mưa nhẹ",
            63: "mưa vừa",
            65: "mưa lớn",
            66: "mưa đóng băng nhẹ",
            67: "mưa đóng băng lớn",
            71: "tuyết nhẹ",
            73: "tuyết vừa",
            75: "tuyết dày",
            77: "mưa tuyết",
            80: "mưa rào nhẹ",
            81: "mưa rào vừa",
            82: "mưa rào mạnh",
            85: "mưa tuyết nhẹ",
            86: "mưa tuyết dày",
            95: "dông",
            96: "dông có mưa đá nhẹ",
            99: "dông có mưa đá mạnh",
        }
        return descriptions.get(weather_code, "chưa xác định")

    async def fetch_weather_context(
        self,
        destination: str,
        start_date: datetime,
        end_date: datetime,
    ) -> str:
        """Fetch a real Open-Meteo forecast; never substitute invented conditions."""
        unavailable = (
            f"Chưa có dự báo thời tiết khả dụng cho {destination} "
            f"trong khoảng {start_date:%d/%m}–{end_date:%d/%m}. "
            "Không suy đoán thời tiết; dự báo Open-Meteo chỉ khả dụng tối đa 16 ngày."
        )
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                normalized_destination = self._normalize_search_text(
                    destination
                ).strip()
                search_names = [destination]
                if normalized_destination.casefold() != destination.casefold():
                    search_names.append(normalized_destination)

                location = None
                for index, search_name in enumerate(search_names):
                    geocoding_response = await client.get(
                        "https://geocoding-api.open-meteo.com/v1/search",
                        params={
                            "name": search_name,
                            "count": 5,
                            "language": "vi" if index == 0 else "en",
                            "format": "json",
                        },
                    )
                    geocoding_response.raise_for_status()
                    locations = geocoding_response.json().get("results") or []
                    if locations:
                        location = next(
                            (
                                candidate for candidate in locations
                                if str(candidate.get("country_code") or "").upper() == "VN"
                                or str(candidate.get("country") or "").casefold()
                                in {"vietnam", "việt nam"}
                            ),
                            locations[0],
                        )
                        break

                if location is None:
                    logger.info("Open-Meteo could not locate destination '%s'.", destination)
                    return unavailable

                forecast_response = await client.get(
                    "https://api.open-meteo.com/v1/forecast",
                    params={
                        "latitude": location["latitude"],
                        "longitude": location["longitude"],
                        "daily": (
                            "weather_code,temperature_2m_max,temperature_2m_min,"
                            "precipitation_probability_max,precipitation_sum"
                        ),
                        "forecast_days": 16,
                        "timezone": "auto",
                    },
                )
                forecast_response.raise_for_status()
                daily = forecast_response.json().get("daily") or {}

            requested_start = start_date.date()
            requested_end = end_date.date()
            daily_dates = daily.get("time") or []
            lines = []
            for index, date_text in enumerate(daily_dates):
                forecast_date = datetime.strptime(date_text, "%Y-%m-%d").date()
                if not requested_start <= forecast_date <= requested_end:
                    continue

                weather_codes = daily.get("weather_code") or daily.get("weathercode") or []
                high_temps = daily.get("temperature_2m_max") or []
                low_temps = daily.get("temperature_2m_min") or []
                rain_probabilities = daily.get("precipitation_probability_max") or []
                rain_amounts = daily.get("precipitation_sum") or []
                if index >= len(weather_codes) or index >= len(high_temps) or index >= len(low_temps):
                    continue

                line = (
                    f"{forecast_date:%d/%m}: {self._weather_description(weather_codes[index])}, "
                    f"nhiệt độ {low_temps[index]:.0f}–{high_temps[index]:.0f}°C"
                )
                if index < len(rain_probabilities) and rain_probabilities[index] is not None:
                    line += f", xác suất mưa cao nhất {rain_probabilities[index]}%"
                if index < len(rain_amounts) and rain_amounts[index] is not None:
                    line += f", lượng mưa {rain_amounts[index]:.1f} mm"
                lines.append(line)

            if not lines:
                logger.info(
                    "Open-Meteo has no forecast dates in requested trip range at '%s'.",
                    destination,
                )
                return unavailable

            location_name = ", ".join(
                str(value)
                for value in (location.get("name"), location.get("admin1"), location.get("country"))
                if value
            )
            requested_days = (requested_end - requested_start).days + 1
            coverage = (
                f"có dữ liệu {len(lines)}/{requested_days} ngày"
                if len(lines) < requested_days
                else f"có dữ liệu đủ {requested_days} ngày"
            )
            return (
                f"Dự báo Open-Meteo tại {location_name or destination} ({coverage}): "
                + "; ".join(lines)
                + ". Dự báo có thể thay đổi; chỉ áp dụng cho những ngày có dữ liệu. "
                "Nguồn: Open-Meteo (open-meteo.com)."
            )
        except (httpx.HTTPError, KeyError, TypeError, ValueError) as error:
            logger.warning(
                "Could not fetch Open-Meteo forecast for '%s': %s",
                destination,
                error,
            )
            return unavailable

    @staticmethod
    def _parse_context_date(value: Any):
        if isinstance(value, datetime):
            return value.date()
        if hasattr(value, "to_datetime"):
            return value.to_datetime().date()
        if isinstance(value, str):
            try:
                return datetime.fromisoformat(value.replace("Z", "+00:00")).date()
            except ValueError:
                return None
        return None

    @staticmethod
    def _extract_explicit_weather_date(message: str) -> Optional[datetime]:
        match = re.search(r"\b(\d{1,2})[/-](\d{1,2})[/-](\d{4})\b", message)
        if not match:
            return None
        day, month, year = (int(value) for value in match.groups())
        try:
            return datetime(year, month, day)
        except ValueError:
            return None

    def _load_verified_events(
        self,
        destination: str,
        start_date: datetime,
        end_date: datetime,
    ) -> List[Dict[str, Any]]:
        """Load only active, recently verified event records with a source URL."""
        if not self._db:
            return []

        normalized_destination = self._normalize_search_text(destination).strip()
        documents = (
            self._db.collection("events")
            .where("destinationLowerCase", "==", normalized_destination)
            .limit(100)
            .stream()
        )
        now = datetime.now(timezone.utc)
        trip_start = start_date.date()
        trip_end = end_date.date()
        verified_events = []

        for document in documents:
            data = document.to_dict() or {}
            if data.get("isActive") is not True:
                continue

            verified_at = self._parse_datetime(data.get("verifiedAt"))
            if verified_at is None:
                continue
            if verified_at.tzinfo is None:
                verified_at = verified_at.replace(tzinfo=timezone.utc)
            if verified_at > now or (now - verified_at).days > 30:
                continue

            source_url = str(data.get("sourceUrl") or "").strip()
            parsed_source = urlparse(source_url)
            if parsed_source.scheme != "https" or not parsed_source.netloc:
                continue

            event_start = self._parse_context_date(data.get("startDate"))
            event_end = self._parse_context_date(data.get("endDate")) or event_start
            if (
                event_start is None
                or event_end is None
                or event_end < trip_start
                or event_start > trip_end
            ):
                continue

            verified_events.append({
                "name": str(data.get("name") or "").strip(),
                "venue": str(data.get("venue") or "").strip(),
                "description": str(data.get("description") or "").strip(),
                "startDate": event_start,
                "endDate": event_end,
                "sourceUrl": source_url,
            })

        verified_events = [event for event in verified_events if event["name"]]
        verified_events.sort(key=lambda event: event["startDate"])
        return verified_events[:10]

    async def fetch_events_context(
        self,
        destination: str,
        start_date: datetime,
        end_date: datetime,
    ) -> str:
        """Load curated Firestore events and omit stale or unverifiable listings."""
        events = await self._get_verified_events(destination, start_date, end_date)
        return self._format_verified_events_context(
            events,
            destination,
            start_date,
            end_date,
        )

    async def _get_verified_events(
        self,
        destination: str,
        start_date: datetime,
        end_date: datetime,
    ) -> List[Dict[str, Any]]:
        return await asyncio.to_thread(
            self._load_verified_events,
            destination,
            start_date,
            end_date,
        )

    def _format_verified_events_context(
        self,
        events: List[Dict[str, Any]],
        destination: str,
        start_date: datetime,
        end_date: datetime,
    ) -> str:
        if not events:
            return (
                f"Chưa có sự kiện được xác minh tại {destination} "
                f"trong khoảng {start_date:%d/%m}–{end_date:%d/%m}. "
                "Đây không phải xác nhận rằng không có sự kiện; không tự tạo hoặc khẳng định sự kiện."
            )

        event_lines = []
        for event in events:
            date_label = (
                f"{event['startDate']:%d/%m}"
                if event["startDate"] == event["endDate"]
                else f"{event['startDate']:%d/%m}–{event['endDate']:%d/%m}"
            )
            details = [f"{event['name']} ({date_label})"]
            if event["venue"]:
                details.append(f"địa điểm: {event['venue']}")
            if event["description"]:
                details.append(event["description"][:500])
            details.append(f"nguồn xác minh: {event['sourceUrl']}")
            event_lines.append(" — ".join(details))

        return (
            "Sự kiện đã xác minh (chỉ sử dụng các thông tin dưới đây): "
            + "; ".join(event_lines)
        )

    @staticmethod
    def _normalize_place_name(value: Any) -> str:
        text = str(value or "").strip().lower()
        return "".join(
            char for char in unicodedata.normalize("NFD", text)
            if unicodedata.category(char) != "Mn"
        ).replace("đ", "d")

    def _attach_destination_ids(
        self,
        trip_data: Dict[str, Any],
        raw_places: List[Dict[str, Any]],
        destination: str,
    ) -> None:
        """Link AI activities to specific Firestore POIs (not the city itself)."""
        dest_norm = self._normalize_place_name(destination)
        daily_plan = trip_data.get("dailyPlan")
        if not isinstance(daily_plan, list):
            return

        catalog = []
        for place in raw_places:
            place_id = place.get("id")
            place_name = place.get("name")
            if not place_id or not place_name:
                continue
            normalized = self._normalize_place_name(place_name)
            if not normalized or normalized == dest_norm:
                continue
            catalog.append({
                "name": normalized,
                "id": str(place_id),
                "lat": place.get("latitude"),
                "lng": place.get("longitude"),
            })

        catalog.sort(key=lambda item: len(item["name"]), reverse=True)
        if not catalog:
            return

        for day in daily_plan:
            if not isinstance(day, dict):
                continue
            activities = day.get("activities")
            if not isinstance(activities, list):
                continue
            for activity in activities:
                if not isinstance(activity, dict):
                    continue
                searchable_text = self._normalize_place_name(
                    f"{activity.get('title', '')} {activity.get('description', '')}"
                )
                matching = next(
                    (
                        place
                        for place in catalog
                        if len(place["name"]) >= 5 and place["name"] in searchable_text
                    ),
                    None,
                )
                if not matching:
                    continue
                activity["destinationId"] = matching["id"]
                if matching.get("lat") is not None and matching.get("lng") is not None:
                    activity["latitude"] = matching["lat"]
                    activity["longitude"] = matching["lng"]

        linked_count = sum(
            1
            for day in daily_plan
            if isinstance(day, dict)
            for activity in (
                day.get("activities")
                if isinstance(day.get("activities"), list)
                else []
            )
            if isinstance(activity, dict) and activity.get("destinationId")
        )
        logger.info(f"🔗 Đã liên kết {linked_count} activity với destination Firestore.")

    def _validate_generated_trip(
        self,
        trip_data: Any,
        request: TripPlanRequest,
        raw_places: List[Dict[str, Any]],
        verified_events: List[Dict[str, Any]],
    ) -> Dict[str, Any]:
        """Reject malformed or unverifiable itinerary data before it can be saved."""
        def invalid(reason: str) -> None:
            logger.warning("Generated itinerary failed validation: %s", reason)
            raise HTTPException(
                status_code=502,
                detail=f"Lịch trình AI không đạt kiểm tra dữ liệu: {reason}",
            )

        if not isinstance(trip_data, dict):
            invalid("phản hồi không phải JSON object")

        expected_days = (request.endDate.date() - request.startDate.date()).days + 1
        if expected_days < 1:
            invalid("khoảng ngày chuyến đi không hợp lệ")

        daily_plan = trip_data.get("dailyPlan")
        if not isinstance(daily_plan, list) or len(daily_plan) != expected_days:
            invalid(f"cần có đúng {expected_days} ngày trong lịch trình")

        total_days = trip_data.get("totalDays")
        if type(total_days) is not int or total_days != expected_days:
            invalid(f"totalDays phải bằng {expected_days}")

        for field, minimum, maximum in (
            ("currentLat", -90, 90),
            ("destinationLat", -90, 90),
            ("currentLng", -180, 180),
            ("destinationLng", -180, 180),
        ):
            coordinate = trip_data.get(field)
            if (
                isinstance(coordinate, bool)
                or not isinstance(coordinate, (int, float))
                or not math.isfinite(coordinate)
                or not minimum <= coordinate <= maximum
            ):
                invalid(f"tọa độ {field} không hợp lệ")

        catalog_by_id = {
            str(place["id"]): place
            for place in raw_places
            if place.get("id") is not None
        }
        required_ids = {
            str(place_id)
            for place_id in (request.mustVisitPlaceIds or [])
        }
        found_required_ids = set()
        custom_names = [
            self._normalize_search_text(name).strip()
            for name in request.customMustVisitPlaces
            if name.strip()
        ]
        found_custom_names = set()
        verified_event_names = [
            (
                self._normalize_search_text(str(event.get("name") or "")).strip(),
                event,
            )
            for event in verified_events
            if str(event.get("name") or "").strip()
        ]

        for day_index, day in enumerate(daily_plan):
            if not isinstance(day, dict):
                invalid(f"ngày {day_index + 1} không đúng định dạng")
            if type(day.get("day")) is not int or day["day"] != day_index + 1:
                invalid(f"số thứ tự ngày {day_index + 1} không hợp lệ")

            expected_date = request.startDate.date() + timedelta(days=day_index)
            actual_date = self._parse_context_date(day.get("date"))
            if actual_date != expected_date:
                invalid(f"ngày {day_index + 1} không khớp ngày chuyến đi")

            activities = day.get("activities")
            if not isinstance(activities, list) or not 3 <= len(activities) <= 5:
                invalid(f"ngày {day_index + 1} phải có từ 3 đến 5 hoạt động")

            previous_minutes = -1
            for activity_index, activity in enumerate(activities):
                if not isinstance(activity, dict):
                    invalid(f"hoạt động {activity_index + 1} ngày {day_index + 1} không hợp lệ")

                title = activity.get("title")
                description = activity.get("description")
                time_value = activity.get("time")
                if not isinstance(title, str) or not title.strip() or len(title) > 200:
                    invalid(f"hoạt động {activity_index + 1} ngày {day_index + 1} thiếu tên hợp lệ")
                if (
                    not isinstance(description, str)
                    or not description.strip()
                    or len(description) > 1000
                ):
                    invalid(f"mô tả hoạt động ngày {day_index + 1} không hợp lệ")

                if not isinstance(time_value, str) or not re.fullmatch(
                    r"(?:[01]\d|2[0-3]):[0-5]\d",
                    time_value,
                ):
                    invalid(f"giờ hoạt động ngày {day_index + 1} phải theo định dạng HH:mm")
                current_minutes = int(time_value[:2]) * 60 + int(time_value[3:])
                if current_minutes <= previous_minutes:
                    invalid(f"giờ hoạt động ngày {day_index + 1} bị trùng hoặc sai thứ tự")
                previous_minutes = current_minutes

                searchable_text = self._normalize_search_text(
                    f"{title} {description}"
                )
                for custom_name in custom_names:
                    if custom_name in searchable_text:
                        found_custom_names.add(custom_name)

                destination_id = activity.get("destinationId")
                if any(name in searchable_text for name in custom_names):
                    activity.pop("destinationId", None)
                    activity.pop("latitude", None)
                    activity.pop("longitude", None)
                elif destination_id in (None, ""):
                    activity.pop("destinationId", None)
                    activity.pop("latitude", None)
                    activity.pop("longitude", None)
                elif not isinstance(destination_id, str) or destination_id not in catalog_by_id:
                    invalid(f"hoạt động tham chiếu địa điểm ngoài danh mục: {destination_id}")
                else:
                    found_required_ids.add(destination_id)
                    place = catalog_by_id[destination_id]
                    try:
                        latitude = float(place.get("latitude"))
                        longitude = float(place.get("longitude"))
                    except (TypeError, ValueError):
                        activity.pop("latitude", None)
                        activity.pop("longitude", None)
                    else:
                        if (
                            math.isfinite(latitude)
                            and math.isfinite(longitude)
                            and -90 <= latitude <= 90
                            and -180 <= longitude <= 180
                        ):
                            activity["latitude"] = latitude
                            activity["longitude"] = longitude
                        else:
                            activity.pop("latitude", None)
                            activity.pop("longitude", None)

                if str(activity.get("type") or "").strip().lower() == "event":
                    matching_event = next(
                        (
                            event
                            for event_name, event in verified_event_names
                            if event_name and event_name in searchable_text
                        ),
                        None,
                    )
                    if matching_event is None:
                        invalid("hoạt động sự kiện không khớp sự kiện đã xác minh")
                    if not (
                        matching_event["startDate"]
                        <= expected_date
                        <= matching_event["endDate"]
                    ):
                        invalid("ngày hoạt động sự kiện nằm ngoài thời gian diễn ra")

        missing_ids = required_ids - found_required_ids
        if missing_ids:
            invalid("chưa đưa đủ địa điểm bắt buộc vào lịch trình")
        if set(custom_names) - found_custom_names:
            invalid("chưa đưa đủ địa điểm tự nhập vào lịch trình")

        trip_data["destination"] = request.destination
        trip_data["currentLocation"] = request.currentLocation
        trip_data["startDate"] = request.startDate
        trip_data["endDate"] = request.endDate
        trip_data["totalDays"] = expected_days
        trip_data["budget"] = f"{request.budget:,.0f} {request.currency}"
        return trip_data

    @staticmethod
    def _text_from_ai(value: Any) -> str:
        if value is None:
            return ""
        if isinstance(value, str):
            return value.strip()
        if isinstance(value, list):
            return "\n".join(
                str(item).strip() for item in value if str(item).strip()
            )
        return str(value).strip()

    def _normalize_transportation_details(self, trip_data: Dict[str, Any]) -> None:
        """Đảm bảo phương tiện/lời khuyên luôn là chuỗi để app hiển thị được."""
        raw = trip_data.get("transportationDetails") or {}
        if isinstance(raw, str):
            raw = {"localTransport": raw, "tips": ""}
        if not isinstance(raw, dict):
            raw = {}

        local_transport = self._text_from_ai(
            raw.get("localTransport")
            or raw.get("local_transport")
            or raw.get("transport")
        )
        tips = self._text_from_ai(
            raw.get("tips") or raw.get("tip") or raw.get("advice")
        )
        extra_tips = self._text_from_ai(trip_data.get("additionalTips"))
        if not tips and extra_tips:
            tips = extra_tips

        trip_data["transportationDetails"] = {
            "localTransport": local_transport,
            "tips": tips,
        }

    async def generate_trip(self, request: TripPlanRequest) -> Dict[str, Any]:
        """
        Sinh lịch trình du lịch AI cá nhân hóa dùng Groq (Llama-3).

        ══════════════════════════════════════════════════════════════
        LUỒNG PHÂN LOẠI RAG SOURCE (3 nhánh):
        ══════════════════════════════════════════════════════════════

        [NHÁNH 1 – PERSONALIZED]
          Điều kiện : user_id có giá trị VÀ Two-Tower trả về >= 5 địa điểm
          RAG source : get_personalized_places(user_id) → Two-Tower model
          Log        : 🎯 [PERSONALIZED]

        [NHÁNH 2 – COLD START]
          Điều kiện : user_id có giá trị NHƯNG Two-Tower trả về < 5 địa điểm
                      (người dùng mới, ít lịch sử tương tác)
          RAG source : get_trending_places(limit=20) → Firestore sorted by trendingScore
          Log        : 🧊 [COLD START]

        [NHÁNH 3 – ANONYMOUS]
          Điều kiện : Không có user_id (khách ẩn danh)
          RAG source : get_trending_places(limit=20)
          Log        : 👤 [ANONYMOUS]
        ══════════════════════════════════════════════════════════════
        """
        try:
            # ═══════════════════════════════════════════════════════
            # BƯỚC 1: PHÂN LOẠI NGƯỜI DÙNG & FETCH DỮ LIỆU SONG SONG
            # ═══════════════════════════════════════════════════════
            user_id = request.user_id or request.userId  # hỗ trợ cả 2 naming convention
            rag_source_label: str  # dùng cho logging
            raw_places: List[Dict[str, Any]]

            # Chuẩn bị tasks context
            weather_task = self.fetch_weather_context(request.destination, request.startDate, request.endDate)
            events_task = self._get_verified_events(
                request.destination,
                request.startDate,
                request.endDate,
            )
            
            # Hàm phụ để xử lý logic lấy địa điểm (tránh block các tác vụ khác)
            async def fetch_places_logic() -> Tuple[List[Dict[str, Any]], str]:
                if user_id:
                    logger.info(f"🔍 RAG: Đang lấy personalized places cho user '{user_id}'...")
                    try:
                        places = await self.get_personalized_places(user_id)
                        if len(places) >= self._COLD_START_THRESHOLD:
                            return places, "PERSONALIZED"
                        else:
                            logger.warning(f"🧊 [COLD START] user='{user_id}'. Fallback → get_cold_start_places()")
                            places = await self.get_cold_start_places(user_id, limit=20)
                            return places, "COLD START"
                    except Exception as rec_err:
                        logger.warning(f"⚠️ Recommendation engine lỗi: {rec_err}. Kích hoạt Cold Start.")
                        places = await self.get_cold_start_places(user_id, limit=20)
                        return places, "COLD START"
                else:
                    logger.info("👤 [ANONYMOUS] Không có user_id. Sử dụng Trending Places làm RAG context.")
                    places = await self.get_trending_places(limit=20)
                    return places, "ANONYMOUS"

            # Thực thi song song cả 3 tác vụ bằng asyncio.gather
            (raw_places, rag_source_label), weather_context, verified_events = await asyncio.gather(
                fetch_places_logic(),
                weather_task,
                events_task
            )
            events_context = self._format_verified_events_context(
                verified_events,
                request.destination,
                request.startDate,
                request.endDate,
            )

            # ═══════════════════════════════════════════════════════
            # BƯỚC 1.5: BỔ SUNG ĐỊA ĐIỂM BẮT BUỘC BỊ THIẾU
            # ═══════════════════════════════════════════════════════
            must_visit_ids = request.mustVisitPlaceIds or []
            if must_visit_ids and self._db:
                existing_ids = {p.get('id') for p in raw_places if p.get('id')}
                missing_ids = [m_id for m_id in must_visit_ids if m_id not in existing_ids]
                if missing_ids:
                    logger.info(f"🔍 RAG: Phát hiện {len(missing_ids)} địa điểm bắt buộc bị thiếu trong raw_places. Đang tải trực tiếp từ Firestore...")
                    for dest_id in missing_ids:
                        try:
                            doc = self._db.collection("destinations").document(dest_id).get()
                            if doc.exists:
                                place_data = doc.to_dict()
                                place_data['id'] = dest_id
                                raw_places.append(place_data)
                                logger.info(f"✅ Đã bổ sung địa điểm bắt buộc: {place_data.get('name')} (ID: {dest_id})")
                            else:
                                logger.warning(f"⚠️ Địa điểm bắt buộc '{dest_id}' không tồn tại trong Firestore.")
                        except Exception as e:
                            logger.error(f"❌ Lỗi khi tải địa điểm bắt buộc '{dest_id}' từ Firestore: {e}")

            available_place_ids = {
                str(place.get("id"))
                for place in raw_places
                if place.get("id") is not None
            }
            missing_must_visit_ids = {
                str(place_id)
                for place_id in must_visit_ids
            } - available_place_ids
            if missing_must_visit_ids:
                raise HTTPException(
                    status_code=422,
                    detail=(
                        "Không thể xác minh một hoặc nhiều địa điểm bắt buộc. "
                        "Hãy chọn lại địa điểm trong danh mục."
                    ),
                )

            # ═══════════════════════════════════════════════════════
            # BƯỚC 2: XÂY DỰNG RAG CONTEXT
            # ═══════════════════════════════════════════════════════
            rag_context: str = AiPromptBuilder.prepare_optimal_rag_context(request, raw_places)
            logger.info(
                f"📦 RAG Context [{rag_source_label}]: "
                f"{len(raw_places)} places → {len(rag_context)} chars JSON."
            )
            accommodation_records = await asyncio.to_thread(
                self._load_accommodation_suggestions,
                request.destination,
            )
            accommodation_context = [
                {
                    "name": item["name"],
                    "type": item["type"],
                    "location": item["address"],
                    "priceRange": item["priceLabel"],
                    "sourceUrl": item["sourceUrl"],
                }
                for item in accommodation_records
            ]
            if not accommodation_context:
                google_hotels = await self._search_google_hotels(request.destination)
                accommodation_context = [
                    {
                        "name": item["name"],
                        "type": item["type"],
                        "location": item["address"],
                        "priceRange": item["priceLabel"],
                        "sourceUrl": item["sourceUrl"],
                    }
                    for item in google_hotels
                ]

            accommodation_search_links = self._accommodation_search_links({
                "destination": request.destination,
                "startDate": request.startDate,
                "endDate": request.endDate,
                "totalPeople": AiPromptBuilder._get_people_count(
                    request.companions
                ),
            })
            accommodation_search_suggestions = [
                {
                    "name": f"Tìm chỗ nghỉ trên {item['provider']}",
                    "type": "Tìm kiếm giá và phòng",
                    "location": request.destination,
                    "priceRange": (
                        "Mở để xem giá và tình trạng phòng theo ngày trên trang nhà cung cấp."
                    ),
                    "sourceUrl": item["url"],
                }
                for item in accommodation_search_links
            ]

            # ═══════════════════════════════════════════════════════
            # BƯỚC 3: BUILD PROMPT VÀ GỌI GROQ
            # ═══════════════════════════════════════════════════════
            prompt = AiPromptBuilder.build_trip_prompt(
                request=request,
                language_code=request.languageCode or "vi",
                available_destinations_json=rag_context,
                weather_context=weather_context,
                events_context=events_context,
                accommodation_context_json=json.dumps(
                    accommodation_context,
                    ensure_ascii=False,
                ),
            )

            content = await self._call_ai_core(prompt, is_json=True)

            if not content:
                raise HTTPException(
                    status_code=503,
                    detail="Groq không trả về dữ liệu. Thử lại sau ít giây."
                )

            # ═══════════════════════════════════════════════════════
            # BƯỚC 4: PARSE JSON & ENRICH IMAGES
            # ═══════════════════════════════════════════════════════
            cleaned_text = self._clean_json_response(content)
            try:
                trip_data = json.loads(cleaned_text)
            except json.JSONDecodeError:
                logger.error(f"❌ Lỗi Parse JSON từ Groq: {cleaned_text[:300]}...")
                raise HTTPException(
                    status_code=500,
                    detail="Dữ liệu AI trả về không đúng định dạng JSON."
                )

            self._attach_destination_ids(trip_data, raw_places, request.destination)
            trip_data = self._validate_generated_trip(
                trip_data,
                request,
                raw_places,
                verified_events,
            )
            self._normalize_transportation_details(trip_data)
            trip_data["accommodationSuggestions"] = (
                accommodation_context + accommodation_search_suggestions
            )

            keywords = trip_data.get("images", [])
            logger.info(f"📸 Groq generated {len(keywords)} image keywords: {keywords}")

            image_urls = await self.enrich_images_with_unsplash(keywords)
            logger.info(f"✅ Unsplash: fetched {len(image_urls)}/{len(keywords)} images.")

            trip_data["images"] = image_urls
            trip_data["language"] = request.languageCode or "vi"
            trip_data["generatedByAi"] = True
            trip_data["startDate"] = request.startDate
            trip_data["endDate"] = request.endDate
            # Ghi nhận nguồn RAG vào response để frontend/logging có thể theo dõi
            trip_data["_ragSource"] = rag_source_label

            return trip_data

        except HTTPException:
            raise
        except Exception as e:
            logger.error(f"--- LỖI HỆ THỐNG AI (GENERATE) --- {e}")
            raise HTTPException(status_code=500, detail=f"Lỗi không xác định: {str(e)}")

    async def regenerate_trip(self, trip_data: Dict[str, Any], language_code: str) -> Dict[str, Any]:
        """Tạo lại lịch trình hiện có bằng ngôn ngữ khác dùng Groq."""
        try:
            prompt = AiPromptBuilder.build_trip_regeneration_prompt(trip_data, language_code)

            content = await self._call_ai_core(prompt, is_json=True)

            if not content:
                raise HTTPException(status_code=503, detail="AI không phản hồi khi dịch chuyển.")

            cleaned_text = self._clean_json_response(content)
            new_trip_data = json.loads(cleaned_text)

            new_trip_data["images"] = trip_data.get("images", [])
            new_trip_data["language"] = language_code

            return new_trip_data
        except Exception as e:
            logger.error(f"❌ Lỗi khi dịch chuyển lịch trình: {e}")
            raise HTTPException(status_code=500, detail=f"Lỗi dịch chuyển: {str(e)}")

    async def adjust_itinerary(
        self,
        request: ItineraryAdjustmentRequest,
    ) -> Dict[str, Any]:
        """Propose a safe rearrangement of only the day's unfinished activities."""
        completed = set(request.completedActivityIndexes)
        if (
            len(completed) != len(request.completedActivityIndexes)
            or any(index < 0 or index >= len(request.activities) for index in completed)
        ):
            raise HTTPException(
                status_code=400,
                detail="Danh sách hoạt động đã hoàn thành không hợp lệ.",
            )
        remaining = [
            {
                **activity.model_dump(exclude_none=True),
                "sourceIndex": index,
            }
            for index, activity in enumerate(request.activities)
            if index not in completed
        ]
        if not remaining:
            raise HTTPException(
                status_code=400,
                detail="Tất cả hoạt động trong ngày đã hoàn thành.",
            )

        reason_labels = {
            "delay": "Người dùng đang bị trễ lịch.",
            "rain": "Người dùng báo trời đang mưa.",
            "closed": "Một địa điểm trong lịch được báo là đã đóng cửa.",
            "incident": "Người dùng gặp sự cố ảnh hưởng đến lịch trình.",
        }
        if request.reason not in reason_labels:
            raise HTTPException(status_code=400, detail="Lý do điều chỉnh không hợp lệ.")

        prompt = f"""Bạn là trợ lý điều phối lịch trình thực tế của TripHero.
Hãy đề xuất cách sắp xếp lại CÁC hoạt động chưa hoàn thành trong đúng một ngày.

Điểm đến: {request.destination}
Ngày: {request.date} (ngày thứ {request.dayNumber} của chuyến đi)
Giờ hiện tại của người dùng: {request.currentTime}
Tình huống: {reason_labels[request.reason]}
Chi tiết người dùng cung cấp: {request.details or "Không có"}

Các hoạt động còn lại (sourceIndex là mã cố định, phải giữ nguyên):
{json.dumps(remaining, ensure_ascii=False)}

Quy tắc:
- Chỉ dùng các hoạt động trong danh sách trên; không tạo địa điểm mới, giờ mở cửa, thời gian di chuyển hoặc dữ kiện thời tiết.
- Trả về MỖI sourceIndex đúng một lần, có thể đổi thứ tự và đề xuất giờ mới ở định dạng HH:mm.
- action chỉ được là "keep" hoặc "skip". Chỉ chọn "skip" khi tình huống khiến hoạt động rõ ràng không phù hợp/không thể tiếp tục; nếu không chắc, dùng "keep".
- reason phải giải thích ngắn gọn bằng tiếng Việt. Không tự khẳng định địa điểm đóng cửa nếu người dùng chưa nêu rõ.
- Bắt đầu hoạt động có thể tiếp tục từ giờ hiện tại trở đi; không xếp giờ trong quá khứ.
- Trả JSON đúng dạng:
{{"summary":"tóm tắt phương án","activities":[{{"sourceIndex":0,"action":"keep","time":"HH:mm","reason":"lý do"}}]}}
"""
        content = await self._call_ai_core(
            prompt,
            is_json=True,
            model_id=self.model_id,
        )
        if not content:
            raise HTTPException(status_code=503, detail="AI không trả về phương án.")

        try:
            proposal = json.loads(self._clean_json_response(content))
            raw_items = proposal.get("activities")
            if not isinstance(raw_items, list):
                raise ValueError("activities must be a list")
            source_by_index = {
                item["sourceIndex"]: item for item in remaining
            }
            normalized = []
            seen = set()
            for item in raw_items:
                if not isinstance(item, dict):
                    raise ValueError("activity must be an object")
                source_index = item.get("sourceIndex")
                source = source_by_index.get(source_index)
                action = item.get("action")
                time_value = str(item.get("time") or "")
                if (
                    type(source_index) is not int
                    or source is None
                    or source_index in seen
                    or action not in {"keep", "skip"}
                    or not re.fullmatch(r"(?:[01]\d|2[0-3]):[0-5]\d", time_value)
                    or (action == "keep" and time_value < request.currentTime)
                ):
                    raise ValueError("invalid activity adjustment")
                seen.add(source_index)
                normalized.append({
                    "sourceIndex": source_index,
                    "action": action,
                    "time": time_value,
                    "reason": str(item.get("reason") or "")[:300],
                    "title": str(source.get("title") or "Hoạt động"),
                })

            if seen != set(source_by_index):
                raise ValueError("proposal must include each unfinished activity")
            summary = str(proposal.get("summary") or "").strip()
            if not summary:
                raise ValueError("summary is required")
            return {"summary": summary[:500], "activities": normalized}
        except (json.JSONDecodeError, TypeError, ValueError) as error:
            logger.error("Invalid AI itinerary adjustment response: %s", error)
            raise HTTPException(
                status_code=502,
                detail="AI trả về phương án lịch trình không hợp lệ. Vui lòng thử lại.",
            )

    async def chat_with_ai(self, request: ChatRequest) -> Dict[str, Any]:
        """Answer travel questions using the trip context and verified catalog data."""
        try:
            trip_context = request.tripContext
            destination = str(trip_context.get("destination") or "").strip()
            normalized_message = self._normalize_search_text(request.message)
            weather_query = bool(re.search(
                r"\b(thoi tiet|du bao|canh bao|mua|nhiet do|gio|weather|forecast|"
                r"rain|temperature|wind)\b",
                normalized_message,
            ))
            lodging_query = bool(re.search(
                r"\b(khach san|hotel|homestay|cho nghi|cho o|phong|nha nghi|resort|hostel|motel|"
                r"accommodation|lodging|room)\b",
                normalized_message,
            ))
            place_query = bool(re.search(
                r"\b(dia diem|tham quan|quan an|nha hang|an gi|choi gi|di dau|gia ve|"
                r"goi y|gan day|gan do|cafe|ca phe|du lich|restaurant|attraction|"
                r"things to do|tourist spot)\b",
                normalized_message,
            ))

            places: List[Dict[str, Any]] = []
            accommodations: List[Dict[str, Any]] = []
            retrieval_context: Dict[str, Any] = {}
            weather_forecast: Optional[str] = None
            if weather_query and destination:
                explicit_weather_date = self._extract_explicit_weather_date(
                    request.message
                )
                start_date = explicit_weather_date or self._parse_datetime(
                    trip_context.get("startDate")
                )
                end_date = explicit_weather_date or self._parse_datetime(
                    trip_context.get("endDate")
                )
                if start_date is not None and end_date is not None:
                    weather_forecast = await self.fetch_weather_context(
                        destination,
                        start_date,
                        end_date,
                    )
                    retrieval_context["weather_forecast"] = weather_forecast
                else:
                    retrieval_context["weather_forecast"] = (
                        "Chưa có ngày đi hợp lệ trong thông tin chuyến đi; "
                        "không suy đoán dự báo."
                    )
            if place_query and destination:
                places = await asyncio.to_thread(
                    self._search_destination_catalog,
                    destination,
                    request.message,
                )
                if not places:
                    places = await self._search_google_places(
                        request.message,
                        destination,
                    )
                retrieval_context["destination_places"] = places

            hotel_search_url = None
            hotel_search_links = []
            if lodging_query and destination:
                accommodations = await asyncio.to_thread(
                    self._load_accommodation_suggestions,
                    destination,
                )
                if not accommodations:
                    accommodations = await self._search_google_hotels(destination)
                hotel_search_links = self._accommodation_search_links(trip_context)
                hotel_search_url = next(
                    (
                        item["url"]
                        for item in hotel_search_links
                        if item["provider"] == "Booking.com"
                    ),
                    None,
                )
                availability_note = (
                    "TripHero chưa tra được giá hoặc phòng trống trực tiếp. Mở một trong các trang tìm kiếm "
                    "bên dưới để xem thông tin mới nhất; giá và tình trạng phòng do nhà cung cấp xác nhận."
                )
                retrieval_context["accommodation_search"] = {
                    "results": accommodations,
                    "availability_note": availability_note,
                    "search_links": hotel_search_links,
                }

            user_input = AiPromptBuilder.build_chat_prompt(
                message=request.message,
                trip_context=trip_context,
                retrieved_context=retrieval_context,
            )

            # Chuẩn bị lịch sử theo format Groq (OpenAI style)
            history = []
            for msg in request.history[-12:]:
                role = "user" if msg.sender == "user" else "assistant"
                history.append({"role": role, "content": msg.text})

            try:
                reply = await self._call_ai_core(
                    user_input,
                    is_json=False,
                    chat_history=history,
                    model_id=self.model_id,
                )
            except HTTPException as error:
                if (
                    weather_query
                    and weather_forecast
                    and weather_forecast.startswith("Dự báo Open-Meteo")
                    and error.status_code in {429, 503}
                ):
                    logger.warning(
                        "Chat provider returned HTTP %s for a weather chat; "
                        "returning the verified forecast directly.",
                        error.status_code,
                    )
                    reply = f"### Dự báo thời tiết\n\n{weather_forecast}"
                else:
                    raise

            return {
                "reply": reply,
                "places": places,
                "accommodations": accommodations,
                "hotelSearchUrl": hotel_search_url,
                "hotelSearchLinks": hotel_search_links,
                "availabilityNote": (
                    availability_note if lodging_query and destination else None
                ),
            }

        except HTTPException:
            raise
        except Exception as e:
            logger.error(f"--- LỖI HỆ THỐNG AI (CHAT) --- {e}")
            raise HTTPException(status_code=500, detail="Không thể gửi tin nhắn lúc này.")

    @staticmethod
    def _normalize_search_text(value: str) -> str:
        normalized = unicodedata.normalize("NFD", value.lower())
        normalized = "".join(
            char for char in normalized if unicodedata.category(char) != "Mn"
        )
        return normalized.replace("đ", "d")

    @staticmethod
    def _parse_datetime(value: Any) -> Optional[datetime]:
        if isinstance(value, datetime):
            return value
        if isinstance(value, str):
            try:
                return datetime.fromisoformat(value.replace("Z", "+00:00"))
            except ValueError:
                return None
        if hasattr(value, "to_datetime"):
            return value.to_datetime()
        return None

    @staticmethod
    def _first_https_image(data: Dict[str, Any]) -> str:
        image_urls = [data.get("imageUrl")]
        images = data.get("images")
        if isinstance(images, list):
            image_urls.extend(images)
        for value in image_urls:
            if not isinstance(value, str):
                continue
            parsed = urlparse(value)
            if parsed.scheme == "https" and parsed.netloc:
                return value
        return ""

    def _load_accommodation_suggestions(
        self,
        destination: str,
    ) -> List[Dict[str, Any]]:
        """Load curated lodging records; only expose prices verified within 30 days."""
        if not self._db:
            return []

        normalized_destination = self._normalize_search_text(destination).strip()
        documents = (
            self._db.collection("accommodations")
            .where("destinationLowerCase", "==", normalized_destination)
            .limit(30)
            .stream()
        )
        now = datetime.now(timezone.utc)
        results = []
        for document in documents:
            data = document.to_dict() or {}
            if data.get("isActive") is False:
                continue

            price = data.get("pricePerNight")
            currency = str(data.get("currency") or "VND")
            verified_at = self._parse_datetime(data.get("verifiedAt"))
            if verified_at and verified_at.tzinfo is None:
                verified_at = verified_at.replace(tzinfo=timezone.utc)
            is_price_current = (
                isinstance(price, (int, float))
                and verified_at is not None
                and (now - verified_at).days <= 30
                and verified_at <= now
            )
            result = {
                "id": document.id,
                "name": str(data.get("name") or "Chỗ nghỉ"),
                "type": str(data.get("type") or "Accommodation"),
                "address": str(data.get("address") or ""),
                "rating": data.get("rating"),
                "imageUrl": self._first_https_image(data),
                "priceLabel": (
                    f"{price:,.0f} {currency}/đêm (tham khảo, xác nhận lại)"
                    if is_price_current
                    else "Chưa có giá phòng được xác minh gần đây"
                ),
                "mapsUrl": data.get("mapsUrl") or "",
                "sourceUrl": data.get("sourceUrl") or data.get("mapsUrl") or "",
                "source": "Danh mục TripHero",
            }
            results.append(result)
        return results

    def _search_destination_catalog(
        self,
        destination: str,
        message: str,
    ) -> List[Dict[str, Any]]:
        if not self._db:
            return []

        documents = (
            self._db.collection("destinations")
            .where("province", "==", destination)
            .limit(100)
            .stream()
        )
        places = [{"id": doc.id, **(doc.to_dict() or {})} for doc in documents]
        if not places:
            normalized_destination = self._normalize_search_text(destination).strip()
            fallback_documents = (
                self._db.collection("destinations")
                .order_by("trendingScore", direction="DESCENDING")
                .limit(100)
                .stream()
            )
            places = [
                {"id": doc.id, **(doc.to_dict() or {})}
                for doc in fallback_documents
                if self._normalize_search_text(
                    str((doc.to_dict() or {}).get("province") or "")
                ).strip() == normalized_destination
            ]
        if not places:
            return []

        normalized_message = self._normalize_search_text(message)
        terms = [
            term for term in re.findall(r"[a-z0-9]{3,}", normalized_message)
            if term not in {"cho", "giup", "minh", "voi", "nay", "tai", "mot", "vai"}
        ]
        food_query = bool(re.search(
            r"\b(quan an|nha hang|an gi|mon an|am thuc|cafe|ca phe)\b",
            normalized_message,
        ))
        attraction_query = bool(re.search(
            r"\b(tham quan|dia diem|choi gi|di dau|gia ve|du lich)\b",
            normalized_message,
        ))

        ranked = []
        for place in places:
            searchable = self._normalize_search_text(" ".join(
                str(place.get(field) or "")
                for field in ("name", "category", "description", "address")
            ) + " " + " ".join(
                str(item)
                for field in ("tags", "topActivities", "searchKeywords")
                for item in (
                    place.get(field)
                    if isinstance(place.get(field), list)
                    else [place.get(field)] if place.get(field) else []
                )
            ))
            score = sum(1 for term in terms if term in searchable)
            category = self._normalize_search_text(str(place.get("category") or ""))
            if food_query and any(
                word in category
                for word in ("am thuc", "nha hang", "quan an", "an uong")
            ):
                score += 3
            if attraction_query and any(word in category for word in ("tham quan", "van hoa", "thien nhien", "di tich")):
                score += 1
            ranked.append((score, place))

        ranked.sort(
            key=lambda item: (
                item[0],
                float(item[1].get("averageRating") or item[1].get("rating") or 0),
                int(item[1].get("trendingScore") or 0),
            ),
            reverse=True,
        )
        return [
            {
                "id": str(place.get("id") or ""),
                "name": str(place.get("name") or "Địa điểm"),
                "category": str(place.get("category") or ""),
                "address": str(place.get("address") or place.get("province") or ""),
                "rating": place.get("averageRating") or place.get("rating"),
                "imageUrl": self._first_https_image(place),
                "source": "Danh mục TripHero",
                "ticketPrice": place.get("ticketPrice"),
                "priceLabel": (
                    "Miễn phí"
                    if place.get("ticketPrice") == 0
                    else (
                        f"{place['ticketPrice']:,.0f} "
                        f"{place.get('ticketCurrency') or 'VND'} (tham khảo)"
                    )
                    if isinstance(place.get("ticketPrice"), (int, float))
                    else "Chưa có giá vé"
                ),
                "mapsUrl": (
                    f"https://www.google.com/maps/search/?api=1&query="
                    f"{place.get('latitude')},{place.get('longitude')}"
                    if place.get("latitude") is not None and place.get("longitude") is not None
                    else (
                        "https://www.google.com/maps/search/?api=1&"
                        + str(httpx.QueryParams({
                            "query": f"{place.get('name') or destination}, {destination}"
                        }))
                    )
                ),
            }
            for score, place in ranked[:6]
            if score > 0 or len(terms) < 3
        ]

    async def _search_google_places(
        self,
        search_query: str,
        destination: str,
        *,
        lodging: bool = False,
    ) -> List[Dict[str, Any]]:
        api_key = os.getenv("GOOGLE_PLACES_API_KEY")
        if not api_key:
            return []

        query = (
            f"Khách sạn, homestay tại {destination}"
            if lodging
            else f"{search_query} tại {destination}"
        )
        try:
            async with httpx.AsyncClient(timeout=8.0) as client:
                response = await client.post(
                    "https://places.googleapis.com/v1/places:searchText",
                    headers={
                        "Content-Type": "application/json",
                        "X-Goog-Api-Key": api_key,
                        "X-Goog-FieldMask": (
                            "places.id,places.displayName,places.formattedAddress,"
                            "places.rating,places.userRatingCount,places.priceLevel,"
                            "places.googleMapsUri,places.businessStatus,"
                            "places.primaryTypeDisplayName"
                        ),
                    },
                    json={
                        "textQuery": query,
                        "languageCode": "vi",
                        "regionCode": "VN",
                        "pageSize": 5,
                    },
                )
                response.raise_for_status()
                data = response.json()

            price_levels = {
                "PRICE_LEVEL_FREE": "Miễn phí",
                "PRICE_LEVEL_INEXPENSIVE": "Mức giá thấp",
                "PRICE_LEVEL_MODERATE": "Mức giá trung bình",
                "PRICE_LEVEL_EXPENSIVE": "Mức giá cao",
                "PRICE_LEVEL_VERY_EXPENSIVE": "Mức giá rất cao",
            }
            return [
                {
                    "id": place.get("id", ""),
                    "name": (place.get("displayName") or {}).get("text")
                    or ("Chỗ nghỉ" if lodging else "Địa điểm"),
                    "type": (
                        "Accommodation"
                        if lodging
                        else (place.get("primaryTypeDisplayName") or {}).get(
                            "text",
                            "Place",
                        )
                    ),
                    "address": place.get("formattedAddress", ""),
                    "rating": place.get("rating"),
                    "priceLabel": (
                        price_levels.get(place.get("priceLevel"), "Chưa có thông tin giá")
                        + (
                            " (không phải giá phòng theo ngày)"
                            if lodging
                            else " (mức giá chung, không phải giá vé)"
                        )
                    ),
                    "mapsUrl": place.get("googleMapsUri", ""),
                    "sourceUrl": place.get("googleMapsUri", ""),
                    "source": "Google Maps",
                }
                for place in data.get("places", [])
                if place.get("businessStatus") != "CLOSED_PERMANENTLY"
            ]
        except (httpx.HTTPError, ValueError) as error:
            logger.warning("Google Places search failed: %s", error)
            return []

    async def _search_google_hotels(
        self,
        destination: str,
    ) -> List[Dict[str, Any]]:
        return await self._search_google_places(
            "khách sạn",
            destination,
            lodging=True,
        )

    @staticmethod
    def _accommodation_search_links(
        trip_context: Dict[str, Any],
    ) -> List[Dict[str, str]]:
        destination = str(trip_context.get("destination") or "").strip()
        if not destination:
            return []

        try:
            adults = max(1, int(trip_context.get("totalPeople") or 1))
        except (TypeError, ValueError):
            adults = 1
        rooms = max(1, (adults + 1) // 2)
        dates = {}
        for field, query_field in (("startDate", "checkin"), ("endDate", "checkout")):
            raw_date = trip_context.get(field)
            try:
                dates[query_field] = (
                    raw_date.date().isoformat()
                    if isinstance(raw_date, datetime)
                    else datetime.fromisoformat(str(raw_date)).date().isoformat()
                )
            except (TypeError, ValueError):
                continue

        booking_params = {
            "ss": destination,
            "group_adults": str(adults),
            "no_rooms": str(rooms),
        }
        booking_params.update(dates)

        agoda_params = {
            "q": (
                f"site:agoda.com hotels in {destination} "
                f"{dates.get('checkin', '')} {dates.get('checkout', '')} "
                f"{adults} adults {rooms} rooms"
            ).strip(),
        }

        google_params = {
            "q": f"hotels in {destination} for {adults} adults",
        }
        if "checkin" in dates:
            google_params["checkin"] = dates["checkin"]
        if "checkout" in dates:
            google_params["checkout"] = dates["checkout"]

        return [
            {
                "provider": "Booking.com",
                "url": (
                    "https://www.booking.com/searchresults.html?"
                    + str(httpx.QueryParams(booking_params))
                ),
            },
            {
                "provider": "Agoda qua Google",
                "url": "https://www.google.com/search?" + str(httpx.QueryParams(agoda_params)),
            },
            {
                "provider": "Google Hotels",
                "url": (
                    "https://www.google.com/travel/search?"
                    + str(httpx.QueryParams(google_params))
                ),
            },
        ]

    async def save_trip_to_db(self, trip_data: Dict[str, Any], user_id: Optional[str] = None, owner_name: Optional[str] = None, owner_photo: Optional[str] = None) -> str:
        """
        Lưu thông tin chuyến đi vào Firestore (BẮT BUỘC lưu kể cả anonymous).
        """
        if not self._db:
            logger.warning("⚠️ Firestore DB không khả dụng. Không thể lưu chuyến đi.")
            return ""

        try:
            target_user_id = user_id or "anonymous"
            
            # 1. Chuẩn hóa Packing List
            ai_packing_list = trip_data.get("packingList", [])
            formatted_packing_list = []

            for cat in ai_packing_list:
                items = cat.get("items", [])
                formatted_items = []
                for item in items:
                    if isinstance(item, str):
                        formatted_items.append({"name": item, "is_checked": False})
                    else:
                        formatted_items.append(item)
                
                formatted_packing_list.append({
                    "name": cat.get("name", ""),
                    "items": formatted_items
                })

            # 2. Xây dựng data (Lazy loading: khởi tạo packing_list rỗng)
            share_code = self.generate_share_code()
            persistence_data = {
                "userId": target_user_id,
                "member_ids": [target_user_id],
                "share_code": share_code,
                "ownerName": owner_name,
                "ownerPhoto": owner_photo,
                "destination": trip_data.get("destination", ""),
                "destinationLat": trip_data.get("destinationLat", 0.0),
                "destinationLng": trip_data.get("destinationLng", 0.0),
                "currentLat": trip_data.get("currentLat", 0.0),
                "currentLng": trip_data.get("currentLng", 0.0),
                "startDate": trip_data.get("startDate"),
                "endDate": trip_data.get("endDate"),
                "dailyPlan": trip_data.get("dailyPlan", []),
                "packing_list": [],
                "createdAt": firestore.SERVER_TIMESTAMP,
                "overview": trip_data.get("overview", ""),
                "tripType": trip_data.get("tripType", ""),
                "totalDays": trip_data.get("totalDays", 0),
                "totalPeople": trip_data.get("totalPeople", 1),
                "budget": trip_data.get("budget", ""),
                "images": trip_data.get("images", []),
                "accommodationSuggestions": trip_data.get("accommodationSuggestions", []),
                "transportationDetails": trip_data.get("transportationDetails", {}),
                "foodRecommendations": trip_data.get("foodRecommendations", []),
                "additionalTips": trip_data.get("additionalTips", []),
                "generatedByAi": True,
                "status": "planned",
                "language": trip_data.get("language", "vi"),
            }

            # 3. Lưu vào Firestore dùng add()
            # doc_ref là tuple (update_time, document_reference)
            doc_ref = self._db.collection("trips").add(persistence_data)
            trip_id = doc_ref[1].id
            
            logger.info(f"✅ Đã lưu chuyến đi (ShareCode: {share_code}) với ID: {trip_id}")
            
            # Cập nhật ngược lại vào trip_data để trả về API
            trip_data["trip_id"] = trip_id
            trip_data["share_code"] = share_code
            trip_data["member_ids"] = [target_user_id]
            trip_data["packing_list"] = formatted_packing_list
            
            return trip_id

        except Exception as e:
            logger.error(f"❌ Lỗi khi lưu chuyến đi vào Firestore: {e}")
            return ""

    async def generate_packing_list(self, request: PackingListRequest) -> dict:
        """Sinh danh sách hành lý thông minh dùng Groq."""
        try:
            # 1. Fetch ngữ cảnh (Thời tiết & Sự kiện) nếu có ngày tháng
            if request.startDate and request.endDate:
                logger.info(f"⛅ Đang lấy bối cảnh thời tiết và sự kiện cho hành lý tại {request.destination}...")
                weather_task = self.fetch_weather_context(request.destination, request.startDate, request.endDate)
                events_task = self.fetch_events_context(request.destination, request.startDate, request.endDate)
                weather_context, events_context = await asyncio.gather(weather_task, events_task)
                
                # Ghi đè biến weather_context trong request để gửi cho Prompt
                request.weather_context = f"Thời tiết: {weather_context}\nSự kiện: {events_context}"
            else:
                request.weather_context = (
                    "Chưa có dữ liệu thời tiết đã xác minh cho ngày đi. "
                    "Không suy đoán điều kiện thời tiết."
                )

            # 2. Lấy prompt
            prompt = AiPromptBuilder.build_packing_list_prompt(request)
            
            # 2. Dùng model Groq được cấu hình chung cho các tác vụ JSON.
            content = await self._call_ai_core(prompt, is_json=True, model_id=self.model_id)
            
            if not content:
                raise ValueError("Groq returned empty response.")
                
            # 3. Làm sạch dữ liệu (Post-processing)
            cleaned_text = self._clean_json_response(content)
            
            # 4. Parse JSON
            packing_list = json.loads(cleaned_text)
            return packing_list
            
        except (json.JSONDecodeError, ValueError) as parse_err:
            logger.error(f"❌ Lỗi Parse JSON Packing List: {parse_err}")
            # Fallback an toàn khi parse JSON lỗi
            return {
                "categories": [
                    {
                        "name": "🎒 Đồ dùng mặc định",
                        "items": [
                            {"name": "Quần áo cơ bản", "reasoning": None},
                            {"name": "Đồ vệ sinh cá nhân", "reasoning": None},
                            {"name": "Sạc điện thoại", "reasoning": None},
                            {"name": "Giấy tờ tùy thân", "reasoning": None}
                        ]
                    }
                ]
            }
        except Exception as e:
            logger.error(f"--- LỖI HỆ THỐNG AI (PACKING LIST) --- {e}")
            # Fallback an toàn khi gọi API lỗi
            return {
                "categories": [
                    {
                        "name": "⚠️ Lỗi hệ thống",
                        "items": [
                            {"name": "Hãy mang theo hành lý cơ bản vì chúng tôi không thể lấy gợi ý lúc này.", "reasoning": None}
                        ]
                    }
                ]
            }
