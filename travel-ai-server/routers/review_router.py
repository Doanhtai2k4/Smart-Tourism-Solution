from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime
from models.schemas import StandardResponse
import logging

logger = logging.getLogger(__name__)
router = APIRouter()

class ReviewRequest(BaseModel):
    user_id: str
    rating: int = Field(..., ge=1, le=5, description="Điểm đánh giá từ 1 đến 5 sao")
    comment: Optional[str] = Field(default="", description="Nội dung nhận xét")

@router.post("/trips/{trip_id}/review", response_model=StandardResponse)
async def review_trip(trip_id: str, request: ReviewRequest):
    """
    API đánh giá chuyến đi và địa điểm.
    NGHIỆP VỤ BẢO VỆ: Chỉ cho phép đánh giá khi chuyến đi đã ở trạng thái 'completed' 
    hoặc thời gian hiện tại đã qua ngày kết thúc (endDate).
    """
    try:
        from main import ai_service
        if not ai_service._db:
            raise HTTPException(status_code=500, detail="Firestore không khả dụng")

        # 1. Lấy thông tin chuyến đi từ Firestore
        trip_ref = ai_service._db.collection("trips").document(trip_id)
        trip_doc = trip_ref.get()

        if not trip_doc.exists:
            raise HTTPException(status_code=404, detail=f"Không tìm thấy chuyến đi với ID: {trip_id}")

        trip_data = trip_doc.to_dict()
        
        # 2. Kiểm tra điều kiện thời gian hoặc trạng thái completed
        status = trip_data.get("status", "planned")
        end_date_raw = trip_data.get("endDate")
        
        is_completed = False
        if status == "completed":
            is_completed = True
        elif end_date_raw:
            try:
                # Parse end date (hỗ trợ cả datetime hoặc string ISO)
                if isinstance(end_date_raw, str):
                    end_date = datetime.fromisoformat(end_date_raw.replace('Z', '+00:00'))
                elif isinstance(end_date_raw, datetime):
                    end_date = end_date_raw
                else:
                    end_date = None

                if end_date and datetime.now() >= end_date:
                    is_completed = True
            except Exception as parse_err:
                logger.warning(f"⚠️ Không thể parse endDate '{end_date_raw}': {parse_err}")

        # Nếu chưa hoàn thành chuyến đi -> Từ chối đánh giá
        if not is_completed:
            raise HTTPException(
                status_code=400,
                detail="Bạn chỉ có thể đánh giá và nhận xét sau khi chuyến đi đã hoàn thành!"
            )

        from firebase_admin import firestore

        # 3. Lưu review vào collection riêng hoặc update vào trip
        review_data = {
            "tripId": trip_id,
            "userId": request.user_id,
            "rating": request.rating,
            "comment": request.comment,
            "createdAt": firestore.SERVER_TIMESTAMP
        }

        ai_service._db.collection("trip_reviews").add(review_data)

        # Cập nhật trạng thái completed cho trip luôn nếu chưa có
        trip_ref.update({
            "status": "completed",
            "rating": request.rating,
            "reviewComment": request.comment
        })

        logger.info(f"✅ User {request.user_id} đã đánh giá {request.rating} sao cho trip {trip_id}")

        return StandardResponse(
            status="success",
            message="Đánh giá chuyến đi thành công!",
            data={"rating": request.rating, "comment": request.comment}
        )

    except HTTPException as he:
        raise he
    except Exception as e:
        logger.error(f"❌ Lỗi khi đánh giá chuyến đi {trip_id}: {e}")
        raise HTTPException(status_code=500, detail=f"Lỗi hệ thống khi đánh giá: {str(e)}")
