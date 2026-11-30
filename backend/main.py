import os

from app.routers import (
    admin,
    arena,
    auth,
    exam_reviews,
    favorites,
    friends,
    home_topics,
    leaderboard,
    notifications,
    official_exam,
    practice_session,
    practice_topics,
    realtime,
    user_history,
)

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.routers import auth
from fastapi.staticfiles import StaticFiles
os.makedirs("static/upload_avatars", exist_ok=True)
from fastapi.middleware.gzip import GZipMiddleware
app = FastAPI(title="IT Quiz App API", version="1.0.0")
app.add_middleware(GZipMiddleware, minimum_size=500)
app.mount("/static", StaticFiles(directory="static"), name="static")
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=".*",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(auth.router)
app.include_router(friends.router)
app.include_router(home_topics.router)
app.include_router(practice_topics.router)
app.include_router(practice_session.router)
app.include_router(official_exam.router)
app.include_router(favorites.router)
app.include_router(exam_reviews.router)
app.include_router(user_history.router)
app.include_router(notifications.router)
app.include_router(arena.router)
app.include_router(leaderboard.router)
app.include_router(realtime.router)
app.include_router(admin.router)

@app.get("/", tags=["Health Check"])
def health_check():
    return {"status": "ok", "message": "IT Quiz Backend đang hoạt động!"}