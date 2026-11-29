import uuid
import firebase_admin
from firebase_admin import auth, credentials
from fastapi import Depends, Header, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.database import get_db

if not firebase_admin._apps:
    cred = credentials.Certificate("serviceAccountKey.json")
    firebase_admin.initialize_app(cred)
security = HTTPBearer()


def verify_firebase_token(
    credentials: HTTPAuthorizationCredentials = Depends(security),
) -> dict:
    if not credentials or not credentials.credentials:
        print("[AUTH DEBUG] Request bị từ chối vì THIẾU HEADER AUTHORIZATION!")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Thiếu token xác thực.",
        )
    token = credentials.credentials
    try:
        decoded_token = auth.verify_id_token(token, clock_skew_seconds=60)
        return decoded_token
    except Exception as e:
        print(f"[AUTH ERROR] Verify token thất bại: {repr(e)}")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token không hợp lệ hoặc đã hết hạn.",
        )


def get_current_user(
    token_data: dict = Depends(verify_firebase_token),
    x_device_id: str | None = Header(default=None, alias="X-Device-Id"),
    db: Session = Depends(get_db),
) -> dict:
    firebase_uid = token_data.get("uid")
    email = token_data.get("email")
    name = token_data.get("name") or (email.split("@")[0] if email else "ThiSinh")
    picture = token_data.get("picture")
    clean_device_id = x_device_id.strip() if x_device_id else None

    query_find = text("""
        SELECT nd.*, cb.TenHang,
               CASE
                   WHEN nd.TrangThaiOnline = 1
                        AND nd.HoatDongCuoi IS NOT NULL
                        AND DATEDIFF(SECOND, nd.HoatDongCuoi, DATEADD(HOUR, 7, SYSUTCDATETIME())) <= 180
                   THEN 1 ELSE 0
               END AS IsDeviceActive
        FROM NguoiDung nd
        JOIN CapBacHang cb ON nd.MaHangHienTai = cb.MaHang
        WHERE nd.FirebaseUid = :uid
    """)
    user = db.execute(query_find, {"uid": firebase_uid}).mappings().first()

    if not user:
        if not email:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Tài khoản Firebase thiếu thông tin Email.",
            )

        ma_hang_mac_dinh = db.execute(
            text("SELECT TOP 1 MaHang FROM CapBacHang ORDER BY ThuTuHang ASC")
        ).scalar()

        if not ma_hang_mac_dinh:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="Hệ thống chưa cấu hình danh mục bậc hạng (CapBacHang).",
            )

        base_username = email.split("@")[0][:40]
        unique_username = f"{base_username}_{uuid.uuid4().hex[:4]}"

        db.execute(
            text("""
                INSERT INTO NguoiDung (
                    FirebaseUid, TenDangNhap, Email, MatKhauHash, HoTen,
                    AnhDaiDien, VaiTro, SoCupHienTai, MaHangHienTai,
                    MaThietBiHienTai, TrangThaiOnline, HoatDongCuoi, TrangThaiTaiKhoan
                )
                VALUES (
                    :uid, :username, :email, 'FIREBASE_AUTH', :hoten,
                    :avatar, 'THI_SINH', 0, :mahang,
                    :device_id, 1, DATEADD(HOUR, 7, SYSUTCDATETIME()), 'HOAT_DONG'
                )
            """),
            {
                "uid": firebase_uid,
                "username": unique_username,
                "email": email,
                "hoten": name,
                "avatar": picture,
                "mahang": ma_hang_mac_dinh,
                "device_id": clean_device_id,
            },
        )
        db.commit()
        user = db.execute(query_find, {"uid": firebase_uid}).mappings().first()
    else:
        active_device = (user.get("MaThietBiHienTai") or "").strip()
        is_device_active = bool(user.get("IsDeviceActive"))

        if (
            clean_device_id
            and active_device
            and clean_device_id != active_device
            and is_device_active
        ):
            print(f"[DEVICE 409] User={user['MaNguoiDung']} | DB={active_device} | Req={clean_device_id}")
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="DEVICE_IN_USE: Tài khoản này đang được đăng nhập trên thiết bị khác.",
            )

        if clean_device_id:
            db.execute(
                text("""
                    UPDATE NguoiDung
                    SET TrangThaiOnline = 1,
                        HoatDongCuoi = DATEADD(HOUR, 7, SYSUTCDATETIME()),
                        MaThietBiHienTai = :device_id
                    WHERE MaNguoiDung = :id
                """),
                {"id": user["MaNguoiDung"], "device_id": clean_device_id},
            )
            db.commit()

    if user["TrangThaiTaiKhoan"] != "HOAT_DONG":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Tài khoản bị khóa ({user['TrangThaiTaiKhoan']}): {user['LyDoKhoa'] or 'Liên hệ Admin'}",
        )

    return dict(user)


def require_admin(current_user: dict = Depends(get_current_user)) -> dict:
    if current_user["VaiTro"] != "ADMIN":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Chỉ quản trị viên (ADMIN) mới có quyền thực hiện thao tác này.",
        )
    return current_user