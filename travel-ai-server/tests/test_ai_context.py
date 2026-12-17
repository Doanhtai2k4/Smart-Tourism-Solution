import unittest
from datetime import datetime, timedelta, timezone
from unittest.mock import AsyncMock, patch

from fastapi import HTTPException
from models.schemas import ChatRequest, PackingListRequest, TripPlanRequest
from services.ai_service import AiService
from services.ai_prompt_builder import AiPromptBuilder


def make_trip_request(**overrides):
    start = datetime(2026, 12, 12)
    values = {
        "currentLocation": "Hà Nội",
        "destination": "Đà Nẵng",
        "startDate": start,
        "endDate": start,
        "tripType": "Culture",
        "budget": 5_000_000,
        "budgetType": "total",
        "currency": "VND",
        "companions": "Solo",
        "accommodationType": "Hotel",
        "transportPreferences": "Public transport",
        "pace": "Moderate",
        "food": "Local food",
        "mustVisitPlaceIds": ["poi-1"],
        "customMustVisitPlaces": ["Chùa Linh Ứng"],
    }
    values.update(overrides)
    return TripPlanRequest(**values)


def make_valid_generated_trip(request):
    date_text = request.startDate.date().isoformat()
    return {
        "destination": "Wrong generated destination",
        "currentLocation": "Wrong generated origin",
        "currentLat": 21.0,
        "currentLng": 105.0,
        "destinationLat": 16.0,
        "destinationLng": 108.0,
        "totalDays": 1,
        "budget": "5,000,000 VND - 8,000,000 VND",
        "dailyPlan": [{
            "day": 1,
            "date": date_text,
            "activities": [
                {
                    "time": "08:00",
                    "title": "Tham quan Chùa Linh Ứng",
                    "description": "Tham quan địa điểm do người dùng yêu cầu.",
                    "destinationId": None,
                    "latitude": 0.0,
                    "longitude": 0.0,
                },
                {
                    "time": "12:00",
                    "title": "Tham quan Bảo tàng",
                    "description": "Tìm hiểu nội dung trưng bày tại bảo tàng.",
                    "destinationId": "poi-1",
                },
                {
                    "time": "18:00",
                    "title": "Dùng bữa tối",
                    "description": "Dành thời gian dùng bữa tối.",
                    "destinationId": None,
                },
            ],
        }],
    }


class FakeResponse:
    def __init__(self, payload):
        self.payload = payload

    def raise_for_status(self):
        pass

    def json(self):
        return self.payload


class FakeHttpClient:
    def __init__(self, responses):
        self.responses = responses

    async def __aenter__(self):
        return self

    async def __aexit__(self, exc_type, exc_value, traceback):
        pass

    async def get(self, url, params):
        request_key = (url, params.get("name"))
        response = self.responses.get(request_key, self.responses.get(url))
        return FakeResponse(response)


class FakeDocument:
    def __init__(self, data, document_id="fake-id"):
        self.data = data
        self.id = document_id

    def to_dict(self):
        return self.data


class FakeEventCollection:
    def __init__(self, documents):
        self.documents = documents

    def where(self, field, operator, value):
        return self

    def limit(self, count):
        return self

    def stream(self):
        return iter(self.documents)


class FakeFirestore:
    def __init__(self, documents):
        self.documents = documents

    def collection(self, name):
        return FakeEventCollection(self.documents)


class AiContextTests(unittest.IsolatedAsyncioTestCase):
    def test_destination_catalog_returns_only_a_real_https_image(self):
        service = object.__new__(AiService)
        service._db = FakeFirestore([
            FakeDocument({
                "name": "Địa điểm du lịch Đà Lạt",
                "province": "Đà Lạt",
                "images": [
                    "http://images.example.com/insecure.jpg",
                    "https://images.example.com/dalat.jpg",
                ],
            }, document_id="dalat-place"),
        ])

        results = service._search_destination_catalog(
            "Đà Lạt",
            "địa điểm du lịch Đà Lạt",
        )

        self.assertEqual(len(results), 1)
        self.assertEqual(results[0]["id"], "dalat-place")
        self.assertEqual(
            results[0]["imageUrl"],
            "https://images.example.com/dalat.jpg",
        )

    async def test_weather_context_uses_forecast_and_reports_coverage(self):
        forecast_date = datetime.now(timezone.utc).date().isoformat()
        responses = {
            "https://geocoding-api.open-meteo.com/v1/search": {
                "results": [{
                    "name": "Đà Nẵng",
                    "admin1": "Đà Nẵng",
                    "country": "Việt Nam",
                    "latitude": 16.05,
                    "longitude": 108.2,
                }],
            },
            "https://api.open-meteo.com/v1/forecast": {
                "daily": {
                    "time": [forecast_date],
                    "weather_code": [61],
                    "temperature_2m_max": [30],
                    "temperature_2m_min": [24],
                    "precipitation_probability_max": [70],
                    "precipitation_sum": [5.2],
                },
            },
        }
        service = object.__new__(AiService)
        day = datetime.now(timezone.utc)

        with patch(
            "services.ai_service.httpx.AsyncClient",
            return_value=FakeHttpClient(responses),
        ):
            context = await service.fetch_weather_context("Đà Nẵng", day, day)

        self.assertIn("Open-Meteo", context)
        self.assertIn("mưa nhẹ", context)
        self.assertIn("24–30°C", context)
        self.assertIn("70%", context)

    async def test_weather_context_retries_geocoding_without_vietnamese_diacritics(self):
        responses = {
            ("https://geocoding-api.open-meteo.com/v1/search", "Đà Lạt"): {
                "results": [],
            },
            ("https://geocoding-api.open-meteo.com/v1/search", "da lat"): {
                "results": [{
                    "name": "Da Lat",
                    "admin1": "Lam Dong",
                    "country": "Vietnam",
                    "country_code": "VN",
                    "latitude": 11.94646,
                    "longitude": 108.44193,
                }],
            },
            "https://api.open-meteo.com/v1/forecast": {
                "daily": {
                    "time": ["2026-12-12"],
                    "weather_code": [53],
                    "temperature_2m_max": [24.7],
                    "temperature_2m_min": [16.2],
                    "precipitation_probability_max": [32],
                    "precipitation_sum": [0.8],
                },
            },
        }
        service = object.__new__(AiService)
        start = datetime.fromisoformat("2026-12-12")

        with patch(
            "services.ai_service.httpx.AsyncClient",
            return_value=FakeHttpClient(responses),
        ):
            context = await service.fetch_weather_context("Đà Lạt", start, start)

        self.assertIn("Dự báo Open-Meteo tại Da Lat", context)
        self.assertIn("12/12: mưa phùn vừa", context)
        self.assertIn("16–25°C", context)
        self.assertIn("32%", context)

    async def test_weather_context_does_not_invent_data_when_location_is_missing(self):
        responses = {
            "https://geocoding-api.open-meteo.com/v1/search": {"results": []},
        }
        service = object.__new__(AiService)
        day = datetime.now(timezone.utc)

        with patch(
            "services.ai_service.httpx.AsyncClient",
            return_value=FakeHttpClient(responses),
        ):
            context = await service.fetch_weather_context("Không có địa điểm này", day, day)

        self.assertIn("Chưa có dự báo", context)
        self.assertNotIn("28–32", context)

    async def test_weather_questions_in_chat_fetch_and_include_trip_forecast(self):
        service = object.__new__(AiService)
        service._db = None
        service.model_id = "test-model"
        service.fetch_weather_context = AsyncMock(
            return_value="Dự báo Open-Meteo: 12/12 mưa nhẹ, 16–25°C.",
        )
        service._call_ai_core = AsyncMock(return_value="Mai có thể mưa nhẹ.")
        request = ChatRequest(
            message="Thời tiết ngày 13/12/2026 ở Đà Lạt thế nào?",
            tripContext={
                "destination": "Đà Lạt",
                "startDate": "2026-12-16",
                "endDate": "2026-12-17",
            },
        )

        result = await service.chat_with_ai(request)

        service.fetch_weather_context.assert_awaited_once_with(
            "Đà Lạt",
            datetime.fromisoformat("2026-12-13"),
            datetime.fromisoformat("2026-12-13"),
        )
        self.assertIn("Dự báo Open-Meteo", service._call_ai_core.await_args.args[0])
        self.assertEqual(result["reply"], "Mai có thể mưa nhẹ.")

    async def test_weather_chat_returns_verified_forecast_when_groq_is_overloaded(self):
        service = object.__new__(AiService)
        service._db = None
        service.model_id = "test-model"
        service.fetch_weather_context = AsyncMock(
            return_value=(
                "Dự báo Open-Meteo tại Da Lat: 13/12: mưa rào nhẹ, "
                "nhiệt độ 16–24°C, xác suất mưa 100%."
            ),
        )
        service._call_ai_core = AsyncMock(
            side_effect=HTTPException(
                status_code=503,
                detail="Máy chủ Groq hiện đang quá tải.",
            ),
        )

        result = await service.chat_with_ai(ChatRequest(
            message="Thời tiết ngày 13/12/2026 ở Đà Lạt thế nào?",
            tripContext={
                "destination": "Đà Lạt",
                "startDate": "2026-12-16",
                "endDate": "2026-12-17",
            },
        ))

        self.assertIn("Dự báo Open-Meteo", result["reply"])
        self.assertIn("100%", result["reply"])

    async def test_event_context_excludes_stale_and_out_of_range_records(self):
        now = datetime.now(timezone.utc)
        trip_start = now + timedelta(days=3)
        trip_end = trip_start + timedelta(days=1)
        documents = [
            FakeDocument({
                "name": "Lễ hội đã xác minh",
                "destinationLowerCase": "da nang",
                "startDate": trip_start,
                "endDate": trip_end,
                "sourceUrl": "https://example.com/event",
                "verifiedAt": now,
                "isActive": True,
            }),
            FakeDocument({
                "name": "Sự kiện cũ",
                "startDate": trip_start,
                "endDate": trip_end,
                "sourceUrl": "https://example.com/old",
                "verifiedAt": now - timedelta(days=31),
                "isActive": True,
            }),
            FakeDocument({
                "name": "Sự kiện ngoài ngày đi",
                "startDate": trip_end + timedelta(days=2),
                "endDate": trip_end + timedelta(days=3),
                "sourceUrl": "https://example.com/future",
                "verifiedAt": now,
                "isActive": True,
            }),
        ]
        service = object.__new__(AiService)
        service._db = FakeFirestore(documents)

        context = await service.fetch_events_context("Đà Nẵng", trip_start, trip_end)

        self.assertIn("Lễ hội đã xác minh", context)
        self.assertIn("https://example.com/event", context)
        self.assertNotIn("Sự kiện cũ", context)
        self.assertNotIn("Sự kiện ngoài ngày đi", context)

    def test_packing_prompt_does_not_assume_unavailable_weather(self):
        prompt = AiPromptBuilder.build_packing_list_prompt(PackingListRequest(
            destination="Đà Nẵng",
            days=2,
            weather_context="Chưa có dữ liệu thời tiết đã xác minh.",
        ))

        self.assertIn("không khẳng định trời mưa/nắng", prompt)
        self.assertNotIn("Dự báo có mưa rào nhẹ", prompt)

    def test_trip_prompt_example_does_not_claim_mock_weather_or_events(self):
        start = datetime.now(timezone.utc)
        request = TripPlanRequest(
            currentLocation="Hà Nội",
            destination="Đà Nẵng",
            startDate=start,
            endDate=start + timedelta(days=1),
            tripType="Culture",
            budget=5_000_000,
            budgetType="total",
            companions="Solo",
            accommodationType="Hotel",
            transportPreferences="Public transport",
            pace="Moderate",
            food="Local food",
        )

        prompt = AiPromptBuilder.build_trip_prompt(request)

        self.assertNotIn("Dự báo có mưa rào nhẹ vào buổi sáng", prompt)
        self.assertNotIn("Lễ hội ánh sáng", prompt)

    def test_itinerary_validation_normalizes_user_constraints_and_catalog_coordinates(self):
        request = make_trip_request()
        trip = make_valid_generated_trip(request)
        service = object.__new__(AiService)

        result = service._validate_generated_trip(
            trip,
            request,
            [{
                "id": "poi-1",
                "name": "Bảo tàng",
                "latitude": 16.1,
                "longitude": 108.2,
            }],
            [],
        )

        self.assertEqual(result["destination"], request.destination)
        self.assertEqual(result["currentLocation"], request.currentLocation)
        self.assertEqual(result["budget"], "5,000,000 VND")
        self.assertEqual(result["dailyPlan"][0]["activities"][1]["latitude"], 16.1)
        self.assertNotIn("latitude", result["dailyPlan"][0]["activities"][0])

    def test_itinerary_validation_rejects_wrong_dates_and_overlapping_times(self):
        request = make_trip_request()
        service = object.__new__(AiService)
        raw_places = [{"id": "poi-1", "name": "Bảo tàng"}]

        wrong_date = make_valid_generated_trip(request)
        wrong_date["dailyPlan"][0]["date"] = "2026-12-13"
        with self.assertRaises(HTTPException) as date_error:
            service._validate_generated_trip(wrong_date, request, raw_places, [])
        self.assertEqual(date_error.exception.status_code, 502)

        overlapping = make_valid_generated_trip(request)
        overlapping["dailyPlan"][0]["activities"][1]["time"] = "08:00"
        with self.assertRaises(HTTPException) as time_error:
            service._validate_generated_trip(overlapping, request, raw_places, [])
        self.assertEqual(time_error.exception.status_code, 502)

    def test_itinerary_validation_rejects_missing_required_places_and_fake_events(self):
        request = make_trip_request()
        service = object.__new__(AiService)
        raw_places = [{"id": "poi-1", "name": "Bảo tàng"}]

        missing_place = make_valid_generated_trip(request)
        missing_place["dailyPlan"][0]["activities"][1]["destinationId"] = None
        with self.assertRaises(HTTPException):
            service._validate_generated_trip(missing_place, request, raw_places, [])

        unknown_place = make_valid_generated_trip(request)
        unknown_place["dailyPlan"][0]["activities"][1]["destinationId"] = "invented-poi"
        with self.assertRaises(HTTPException):
            service._validate_generated_trip(unknown_place, request, raw_places, [])

        fake_event = make_valid_generated_trip(request)
        fake_event["dailyPlan"][0]["activities"][2]["type"] = "Event"
        fake_event["dailyPlan"][0]["activities"][2]["title"] = "Tham gia lễ hội"
        with self.assertRaises(HTTPException):
            service._validate_generated_trip(fake_event, request, raw_places, [])

    def test_itinerary_validation_accepts_only_matching_verified_event(self):
        request = make_trip_request(mustVisitPlaceIds=[])
        service = object.__new__(AiService)
        trip = make_valid_generated_trip(request)
        activity = trip["dailyPlan"][0]["activities"][2]
        activity["type"] = "Event"
        activity["title"] = "Tham gia Lễ hội ánh sáng"
        event_date = request.startDate.date()
        verified_events = [{
            "name": "Lễ hội ánh sáng",
            "startDate": event_date,
            "endDate": event_date,
        }]

        result = service._validate_generated_trip(
            trip,
            request,
            [{"id": "poi-1", "name": "Bảo tàng"}],
            verified_events,
        )

        self.assertEqual(result["dailyPlan"][0]["activities"][2]["type"], "Event")


if __name__ == "__main__":
    unittest.main()
