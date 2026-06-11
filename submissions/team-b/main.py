import uuid

import uvicorn
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, EmailStr, Field

app = FastAPI()
db = {}

class RegisterReq(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, pattern=r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).+$')
    username: str = Field(min_length=3, max_length=20)
    nickname: str | None = Field(None, max_length=30)  # 【架构好】：预留了 nickname 字段

class UserOut(BaseModel):
    id: str
    email: str
    username: str
    nickname: str | None = None

class LoginReq(BaseModel):
    email: EmailStr
    password: str

@app.post("/api/v1/users/register", status_code=201, response_model=UserOut)
def register(req: RegisterReq):
    if req.email in db:
        raise HTTPException(status_code=409, detail={"code": "EMAIL_ALREADY_EXISTS", "message": "Email exists"})
    user = {
        "id": str(uuid.uuid4()),
        "email": req.email,
        "username": req.username,
        "password": req.password,
        "nickname": req.nickname
    }
    db[req.email] = user
    # 【架构好】：显式返回，不泄露内部字段
    return UserOut(id=user["id"], email=user["email"], username=user["username"], nickname=user["nickname"])

@app.post("/api/v1/users/login")
def login(req: LoginReq):
    user = db.get(req.email)
    if not user or user["password"] != req.password:
        raise HTTPException(status_code=401, detail={"code": "INVALID_CREDENTIALS", "message": "Invalid"})
    # 【架构好】：统一出口，复用 UserOut，nickname 自然带回
    return {
        "token": f"fake-jwt-{uuid.uuid4()}",
        "expires_in": 3600,
        "user": UserOut(id=user["id"], email=user["email"], username=user["username"], nickname=user["nickname"])
    }

@app.post("/api/v1/users/forgot-password")
def forgot_password(req: LoginReq):
    # 防枚举：无论邮箱是否存在，始终返回 200
    return {"message": "If the email exists, a reset link has been sent."}

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8080)
