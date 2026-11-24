
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from datetime import datetime, timedelta, timezone
from typing import Literal

from sqlalchemy.exc import IntegrityError
from sqlalchemy import text
from sqlalchemy.orm import Session

import jwt

from fastapi import FastAPI, Depends, HTTPException
from pydantic import BaseModel
from pwdlib import PasswordHash

from database import engine, get_db


SECRET_KEY = "change-this-secret-key-before-production"
ALGORITHM = "HS256"


app = FastAPI(title="Русская сказка 2.0")

password_hash = PasswordHash.recommended()

security = HTTPBearer()


# Проверка токена и получение ID пользователя
def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security),
    db: Session = Depends(get_db)
):
    try:
        payload = jwt.decode(
            credentials.credentials,
            SECRET_KEY,
            algorithms=[ALGORITHM]
        )

        user_id = int(payload["sub"])

    except (jwt.InvalidTokenError, KeyError, ValueError):
        raise HTTPException(
            status_code=401,
            detail="Недействительный токен"
        )

    user = db.execute(
        text("SELECT id FROM users WHERE id = :user_id"),
        {"user_id": user_id}
    ).fetchone()

    if user is None:
        raise HTTPException(
            status_code=401,
            detail="Пользователь не найден"
        )

    return user.id


# Проверка роли администратора
def get_current_admin(
    user_id: int = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    user = db.execute(
        text("""
            SELECT role
            FROM users
            WHERE id = :user_id
        """),
        {"user_id": user_id}
    ).fetchone()

    if user is None or user.role != "admin":
        raise HTTPException(
            status_code=403,
            detail="Недостаточно прав. Требуется роль администратора."
        )

    return user_id


class RegisterRequest(BaseModel):
    name: str
    login: str
    password: str


class LoginRequest(BaseModel):
    login: str
    password: str


class AnswerRequest(BaseModel):
    question_id: int
    selected_option: Literal["А", "Б", "В", "Г"]

class QuestionRequest(BaseModel):
    category_id: int
    question_text: str
    option_a: str
    option_b: str
    option_c: str
    option_d: str
    correct_option: Literal["А", "Б", "В", "Г"]
    question_number: int

class QRPointRequest(BaseModel):
    category_id: int
    code: str
    title: str

class RoleRequest(BaseModel):
    role: Literal["participant", "admin"]

@app.get("/")
def home():
    return {"message": "Сервер работает!"}


@app.get("/db-check")
def db_check():
    with engine.connect() as connection:
        connection.execute(text("SELECT 1"))

    return {"message": "Подключение к PostgreSQL успешно!"}


# Регистрация
@app.post("/register")
def register(
    data: RegisterRequest,
    db: Session = Depends(get_db)
):
    if not data.name.strip() or not data.login.strip():
        raise HTTPException(
            status_code=400,
            detail="Имя и логин не могут быть пустыми"
        )

    if len(data.password) < 6:
        raise HTTPException(
            status_code=400,
            detail="Пароль должен содержать минимум 6 символов"
        )

    existing_user = db.execute(
        text("SELECT id FROM users WHERE login = :login"),
        {"login": data.login.strip()}
    ).fetchone()

    if existing_user:
        raise HTTPException(
            status_code=400,
            detail="Такой логин уже занят"
        )

    hashed_password = password_hash.hash(data.password)

    result = db.execute(
        text("""
            INSERT INTO users (name, login, password_hash)
            VALUES (:name, :login, :password_hash)
            RETURNING id
        """),
        {
            "name": data.name.strip(),
            "login": data.login.strip(),
            "password_hash": hashed_password
        }
    )

    user_id = result.fetchone()[0]

    db.execute(
        text("""
            INSERT INTO attempts (user_id, total_points)
            VALUES (:user_id, 0)
        """),
        {"user_id": user_id}
    )

    db.commit()

    return {
        "message": "Регистрация успешна!",
        "user_id": user_id
    }


# Авторизация
@app.post("/login")
def login(
    data: LoginRequest,
    db: Session = Depends(get_db)
):
    user = db.execute(
        text("""
            SELECT id, name, password_hash, role
            FROM users
            WHERE login = :login
        """),
        {"login": data.login.strip()}
    ).fetchone()

    if user is None or not password_hash.verify(
        data.password,
        user.password_hash
    ):
        raise HTTPException(
            status_code=401,
            detail="Неверный логин или пароль"
        )

    token = jwt.encode(
        {
            "sub": str(user.id),
            "exp": datetime.now(timezone.utc) + timedelta(hours=24)
        },
        SECRET_KEY,
        algorithm=ALGORITHM
    )

    return {
        "message": "Вход выполнен успешно!",
        "access_token": token,
        "token_type": "bearer",
        "user_id": user.id,
        "name": user.name,
        "role": user.role
    }


# Профиль пользователя
@app.get("/profile")
def get_profile(
    user_id: int = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    user = db.execute(
        text("""
            SELECT
                u.name,
                u.login,
                COALESCE(a.total_points, 0) AS total_points
            FROM users u
            LEFT JOIN attempts a
                ON a.user_id = u.id
            WHERE u.id = :user_id
        """),
        {"user_id": user_id}
    ).fetchone()

    if user is None:
        raise HTTPException(
            status_code=404,
            detail="Пользователь не найден"
        )

    stats = db.execute(
        text("""
            SELECT
                COUNT(*) AS answered_questions,
                COUNT(*) FILTER (
                    WHERE is_correct = TRUE
                ) AS correct_answers,
                COUNT(*) FILTER (
                    WHERE is_correct = FALSE
                ) AS incorrect_answers
            FROM user_answers
            WHERE user_id = :user_id
        """),
        {"user_id": user_id}
    ).fetchone()

    return {
        "name": user.name,
        "login": user.login,
        "total_points": user.total_points,
        "answered_questions": stats.answered_questions,
        "correct_answers": stats.correct_answers,
        "incorrect_answers": stats.incorrect_answers
    }


# Получение вопросов по QR-коду
@app.get("/quest/{code}/questions")
def get_questions(
    code: str,
    user_id: int = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    category = db.execute(
        text("""
            SELECT categories.id, categories.name
            FROM qr_points
            JOIN categories
                ON categories.id = qr_points.category_id
            WHERE qr_points.code = :code
        """),
        {"code": code}
    ).fetchone()

    if category is None:
        raise HTTPException(
            status_code=404,
            detail="QR-код не найден"
        )

    questions = db.execute(
        text("""
            SELECT
                q.id,
                q.question_text,
                q.option_a,
                q.option_b,
                q.option_c,
                q.option_d,
                q.question_number,
                EXISTS (
                    SELECT 1
                    FROM user_answers ua
                    WHERE ua.user_id = :user_id
                    AND ua.question_id = q.id
                ) AS is_answered
            FROM questions q
            WHERE q.category_id = :category_id
            ORDER BY q.question_number
        """),
        {
            "user_id": user_id,
            "category_id": category.id
        }
    ).mappings().all()

    return {
        "category": category.name,
        "questions": [dict(question) for question in questions]
    }


# Отправка ответа на вопрос
@app.post("/quest/answer")
def submit_answer(
    data: AnswerRequest,
    user_id: int = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    question = db.execute(
        text("""
            SELECT id, correct_option
            FROM questions
            WHERE id = :question_id
        """),
        {"question_id": data.question_id}
    ).fetchone()

    if question is None:
        raise HTTPException(
            status_code=404,
            detail="Вопрос не найден"
        )

    existing_answer = db.execute(
        text("""
            SELECT id
            FROM user_answers
            WHERE user_id = :user_id
            AND question_id = :question_id
        """),
        {
            "user_id": user_id,
            "question_id": data.question_id
        }
    ).fetchone()

    if existing_answer:
        raise HTTPException(
            status_code=409,
            detail="На этот вопрос уже отвечали"
        )

    is_correct = data.selected_option == question.correct_option
    points = 1 if is_correct else 0

    try:
        db.execute(
            text("""
                INSERT INTO user_answers (
                    user_id,
                    question_id,
                    selected_option,
                    is_correct,
                    points
                )
                VALUES (
                    :user_id,
                    :question_id,
                    :selected_option,
                    :is_correct,
                    :points
                )
            """),
            {
                "user_id": user_id,
                "question_id": data.question_id,
                "selected_option": data.selected_option,
                "is_correct": is_correct,
                "points": points
            }
        )

        db.execute(
            text("""
                INSERT INTO attempts (user_id, total_points)
                VALUES (:user_id, 0)
                ON CONFLICT (user_id) DO NOTHING
            """),
            {"user_id": user_id}
        )

        db.execute(
            text("""
                UPDATE attempts
                SET total_points = total_points + :points
                WHERE user_id = :user_id
            """),
            {
                "points": points,
                "user_id": user_id
            }
        )

        db.commit()

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=409,
            detail="На этот вопрос уже отвечали"
        )

    total_points = db.execute(
        text("""
            SELECT total_points
            FROM attempts
            WHERE user_id = :user_id
        """),
        {"user_id": user_id}
    ).scalar()

    return {
        "message": "Ответ принят!",
        "question_id": data.question_id,
        "is_correct": is_correct,
        "points_earned": points,
        "total_points": total_points
    }


# Рейтинг участников
@app.get("/rating")
def get_rating(
    user_id: int = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    rating = db.execute(
        text("""
            SELECT
                u.id,
                u.name,
                u.login,
                COALESCE(a.total_points, 0) AS total_points,
                RANK() OVER (
                    ORDER BY COALESCE(a.total_points, 0) DESC
                ) AS position
            FROM users u
            LEFT JOIN attempts a
                ON a.user_id = u.id
            WHERE u.login IS NOT NULL
            ORDER BY total_points DESC, u.name ASC
            LIMIT 10
        """)
    ).fetchall()

    current_user = db.execute(
        text("""
            SELECT position
            FROM (
                SELECT
                    u.id,
                    RANK() OVER (
                        ORDER BY COALESCE(a.total_points, 0) DESC
                    ) AS position
                FROM users u
                LEFT JOIN attempts a
                    ON a.user_id = u.id
                WHERE u.login IS NOT NULL
            ) AS ranked_users
            WHERE id = :user_id
        """),
        {"user_id": user_id}
    ).fetchone()

    participants_count = db.execute(
        text("""
            SELECT COUNT(*)
            FROM users
            WHERE login IS NOT NULL
        """)
    ).scalar()

    return {
        "participants_count": participants_count,
        "current_user_position": (
            current_user.position if current_user else None
        ),
        "rating": [
            {
                "name": participant.name,
                "login": participant.login,
                "total_points": participant.total_points,
                "position": participant.position
            }
            for participant in rating
        ]
    }


# Проверка доступа администратора
@app.get("/admin/check")
def admin_check(
    user_id: int = Depends(get_current_admin)
):
    return {
        "message": "Доступ разрешён!",
        "user_id": user_id
    }


@app.get("/admin/questions")
def get_admin_questions(
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    questions = db.execute(
        text("""
            SELECT
                q.id,
                q.category_id,
                c.name AS category_name,
                q.question_text,
                q.option_a,
                q.option_b,
                q.option_c,
                q.option_d,
                q.correct_option,
                q.question_number
            FROM questions q
            JOIN categories c
                ON c.id = q.category_id
            ORDER BY q.category_id, q.question_number
        """)
    ).mappings().all()

    return {
        "total": len(questions),
        "questions": [
            dict(question)
            for question in questions
        ]
    }

@app.post("/admin/questions")
def create_admin_question(
    question: QuestionRequest,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    if question.question_number < 1 or question.question_number > 5:
        raise HTTPException(
            status_code=400,
            detail="Номер вопроса должен быть от 1 до 5."
        )

    try:
        result = db.execute(
            text("""
                INSERT INTO questions (
                    category_id,
                    question_text,
                    option_a,
                    option_b,
                    option_c,
                    option_d,
                    correct_option,
                    question_number
                )
                VALUES (
                    :category_id,
                    :question_text,
                    :option_a,
                    :option_b,
                    :option_c,
                    :option_d,
                    :correct_option,
                    :question_number
                )
                RETURNING id
            """),
            question.model_dump()
        )

        question_id = result.scalar_one()
        db.commit()

        return {
            "message": "Вопрос успешно добавлен!",
            "question_id": question_id
        }

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=400,
            detail="Такой номер вопроса в этой категории уже существует."
        )

@app.put("/admin/questions/{question_id}")
def update_admin_question(
    question_id: int,
    question: QuestionRequest,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    if question.question_number < 1 or question.question_number > 5:
        raise HTTPException(
            status_code=400,
            detail="Номер вопроса должен быть от 1 до 5."
        )

    try:
        result = db.execute(
            text("""
                UPDATE questions
                SET
                    category_id = :category_id,
                    question_text = :question_text,
                    option_a = :option_a,
                    option_b = :option_b,
                    option_c = :option_c,
                    option_d = :option_d,
                    correct_option = :correct_option,
                    question_number = :question_number
                WHERE id = :question_id
                RETURNING id
            """),
            {
                **question.model_dump(),
                "question_id": question_id
            }
        )

        updated_id = result.scalar_one_or_none()

        if updated_id is None:
            raise HTTPException(
                status_code=404,
                detail="Вопрос не найден."
            )

        db.commit()

        return {
            "message": "Вопрос успешно обновлён!",
            "question_id": updated_id
        }

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=400,
            detail="Такой номер вопроса в этой категории уже занят."
        )

@app.delete("/admin/questions/{question_id}")
def delete_admin_question(
    question_id: int,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    result = db.execute(
        text("""
            DELETE FROM questions
            WHERE id = :question_id
            RETURNING id
        """),
        {"question_id": question_id}
    )

    deleted_id = result.scalar_one_or_none()

    if deleted_id is None:
        raise HTTPException(
            status_code=404,
            detail="Вопрос не найден."
        )

    db.commit()

    return {
        "message": "Вопрос успешно удалён!",
        "question_id": deleted_id
    }

@app.get("/admin/qr-points")
def get_admin_qr_points(
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    qr_points = db.execute(
        text("""
            SELECT
                q.id,
                q.category_id,
                c.name AS category_name,
                q.code,
                q.title
            FROM qr_points q
            JOIN categories c
                ON c.id = q.category_id
            ORDER BY q.category_id, q.id
        """)
    ).mappings().all()

    return {
        "total": len(qr_points),
        "qr_points": [
            dict(point)
            for point in qr_points
        ]
    }

@app.post("/admin/qr-points")
def create_admin_qr_point(
    qr_point: QRPointRequest,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    result = db.execute(
        text("""
            INSERT INTO qr_points (
                category_id,
                code,
                title
            )
            VALUES (
                :category_id,
                :code,
                :title
            )
            RETURNING id
        """),
        qr_point.model_dump()
    )

    try:
        qr_point_id = result.scalar_one()
        db.commit()

        return {
            "message": "QR-точка успешно добавлена!",
            "qr_point_id": qr_point_id
        }

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=400,
            detail="Не удалось добавить QR-точку. Возможно, такой код уже существует или категория не найдена."
        )
    
@app.put("/admin/qr-points/{qr_point_id}")
def update_admin_qr_point(
    qr_point_id: int,
    qr_point: QRPointRequest,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    try:
        result = db.execute(
            text("""
                UPDATE qr_points
                SET
                    category_id = :category_id,
                    code = :code,
                    title = :title
                WHERE id = :qr_point_id
                RETURNING id
            """),
            {
                **qr_point.model_dump(),
                "qr_point_id": qr_point_id
            }
        )

        updated_id = result.scalar_one_or_none()

        if updated_id is None:
            raise HTTPException(
                status_code=404,
                detail="QR-точка не найдена."
            )

        db.commit()

        return {
            "message": "QR-точка успешно обновлена!",
            "qr_point_id": updated_id
        }

    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=400,
            detail="Не удалось обновить QR-точку. Возможно, такой код уже существует или категория не найдена."
        )

@app.delete("/admin/qr-points/{qr_point_id}")
def delete_admin_qr_point(
    qr_point_id: int,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    result = db.execute(
        text("""
            DELETE FROM qr_points
            WHERE id = :qr_point_id
            RETURNING id
        """),
        {"qr_point_id": qr_point_id}
    )

    deleted_id = result.scalar_one_or_none()

    if deleted_id is None:
        raise HTTPException(
            status_code=404,
            detail="QR-точка не найдена."
        )

    db.commit()

    return {
        "message": "QR-точка успешно удалена!",
        "qr_point_id": deleted_id
    }

@app.get("/admin/users")
def get_admin_users(
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    users = db.execute(
        text("""
            SELECT
                u.id,
                u.name,
                u.login,
                u.role,
                COALESCE(a.total_points, 0) AS total_points,
                COUNT(ua.id) AS answered_questions,
                COUNT(ua.id) FILTER (
                    WHERE ua.is_correct = TRUE
                ) AS correct_answers,
                COUNT(ua.id) FILTER (
                    WHERE ua.is_correct = FALSE
                ) AS incorrect_answers
            FROM users u
            LEFT JOIN attempts a
                ON a.user_id = u.id
            LEFT JOIN user_answers ua
                ON ua.user_id = u.id
            GROUP BY
                u.id,
                u.name,
                u.login,
                u.role,
                a.total_points
            ORDER BY u.id
        """)
    ).mappings().all()

    return {
        "total": len(users),
        "users": [
            dict(user)
            for user in users
        ]
    }

@app.get("/admin/users/{participant_id}")
def get_admin_user_details(
    participant_id: int,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    participant = db.execute(
        text("""
            SELECT
                u.id,
                u.name,
                u.login,
                u.role,
                COALESCE(a.total_points, 0) AS total_points
            FROM users u
            LEFT JOIN attempts a
                ON a.user_id = u.id
            WHERE u.id = :participant_id
        """),
        {"participant_id": participant_id}
    ).mappings().first()

    if participant is None:
        raise HTTPException(
            status_code=404,
            detail="Участник не найден."
        )

    answers = db.execute(
        text("""
            SELECT
                q.id AS question_id,
                c.name AS category_name,
                q.question_text,
                q.question_number,
                ua.selected_option,
                ua.is_correct,
                ua.points
            FROM user_answers ua
            JOIN questions q
                ON q.id = ua.question_id
            JOIN categories c
                ON c.id = q.category_id
            WHERE ua.user_id = :participant_id
            ORDER BY c.id, q.question_number
        """),
        {"participant_id": participant_id}
    ).mappings().all()

    return {
        "participant": dict(participant),
        "answers": [
            dict(answer)
            for answer in answers
        ],
        "answered_questions": len(answers)
    }

@app.patch("/admin/users/{participant_id}/role")
def update_user_role(
    participant_id: int,
    role_data: RoleRequest,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    if participant_id == user_id:
        raise HTTPException(
            status_code=400,
            detail="Нельзя изменять собственную роль."
        )

    result = db.execute(
        text("""
            UPDATE users
            SET role = :role
            WHERE id = :participant_id
            RETURNING id, name, login, role
        """),
        {
            "role": role_data.role,
            "participant_id": participant_id
        }
    ).mappings().first()

    if result is None:
        raise HTTPException(
            status_code=404,
            detail="Участник не найден."
        )

    db.commit()

    return {
        "message": "Роль пользователя успешно изменена!",
        "user": dict(result)
    }

@app.delete("/admin/users/{participant_id}")
def delete_admin_user(
    participant_id: int,
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    if participant_id == user_id:
        raise HTTPException(
            status_code=400,
            detail="Нельзя удалить собственный аккаунт."
        )

    participant = db.execute(
        text("""
            SELECT id
            FROM users
            WHERE id = :participant_id
        """),
        {"participant_id": participant_id}
    ).first()

    if participant is None:
        raise HTTPException(
            status_code=404,
            detail="Участник не найден."
        )

    answers = db.execute(
        text("""
            SELECT id
            FROM user_answers
            WHERE user_id = :participant_id
            LIMIT 1
        """),
        {"participant_id": participant_id}
    ).first()

    if answers is not None:
        raise HTTPException(
            status_code=400,
            detail="Нельзя удалить участника: у него есть история ответов."
        )

    db.execute(
        text("""
            DELETE FROM attempts
            WHERE user_id = :participant_id
        """),
        {"participant_id": participant_id}
    )

    db.execute(
        text("""
            DELETE FROM users
            WHERE id = :participant_id
        """),
        {"participant_id": participant_id}
    )

    db.commit()

    return {
        "message": "Аккаунт успешно удалён!",
        "participant_id": participant_id
    }


# Общая статистика приложения
@app.get("/admin/statistics")
def get_admin_statistics(
    user_id: int = Depends(get_current_admin),
    db: Session = Depends(get_db)
):
    # Количество участников и администраторов
    users_stats = db.execute(
        text("""
            SELECT
                COUNT(*) FILTER (
                    WHERE role = 'participant'
                ) AS participants_count,
                COUNT(*) FILTER (
                    WHERE role = 'admin'
                ) AS admins_count
            FROM users
            WHERE login IS NOT NULL
        """)
    ).mappings().first()

    # Общая статистика ответов
    answers_stats = db.execute(
        text("""
            SELECT
                COUNT(*) AS total_answers,
                COUNT(*) FILTER (
                    WHERE ua.is_correct = TRUE
                ) AS correct_answers,
                COUNT(*) FILTER (
                    WHERE ua.is_correct = FALSE
                ) AS incorrect_answers
            FROM user_answers ua
            JOIN users u ON u.id = ua.user_id
            WHERE u.role = 'participant'
        """)
    ).mappings().first()

    total_answers = answers_stats["total_answers"]
    correct_answers = answers_stats["correct_answers"]
    incorrect_answers = answers_stats["incorrect_answers"]

    # Процент правильных ответов
    correctness_percent = (
        round(correct_answers / total_answers * 100, 2)
        if total_answers > 0
        else 0
    )

    # Средний балл участников
    average_points = db.execute(
        text("""
            SELECT AVG(COALESCE(a.total_points, 0))
            FROM users u
            LEFT JOIN attempts a ON a.user_id = u.id
            WHERE u.role = 'participant'
              AND u.login IS NOT NULL
        """)
    ).scalar()

    # Статистика по профессиональным категориям
    categories_stats = db.execute(
        text("""
            SELECT
                c.id AS category_id,
                c.name AS category_name,
                COUNT(ua.id) FILTER (
                    WHERE u.id IS NOT NULL
                ) AS answered_questions,
                COUNT(ua.id) FILTER (
                    WHERE u.id IS NOT NULL
                    AND ua.is_correct = TRUE
                ) AS correct_answers,
                COUNT(ua.id) FILTER (
                    WHERE u.id IS NOT NULL
                    AND ua.is_correct = FALSE
                ) AS incorrect_answers,
                COUNT(DISTINCT ua.user_id) FILTER (
                    WHERE u.id IS NOT NULL
                ) AS participants_count
            FROM categories c
            LEFT JOIN questions q
                ON q.category_id = c.id
            LEFT JOIN user_answers ua
                ON ua.question_id = q.id
            LEFT JOIN users u
                ON u.id = ua.user_id
                AND u.role = 'participant'
            GROUP BY c.id, c.name
            ORDER BY c.id
        """)
    ).mappings().all()

    # Пять лучших участников
    top_users = db.execute(
        text("""
            SELECT
                u.id,
                u.name,
                COALESCE(a.total_points, 0) AS total_points
            FROM users u
            LEFT JOIN attempts a
                ON a.user_id = u.id
            WHERE u.role = 'participant'
              AND u.login IS NOT NULL
            ORDER BY total_points DESC, u.name ASC
            LIMIT 5
        """)
    ).mappings().all()

    return {
        "participants_count": users_stats["participants_count"],
        "admins_count": users_stats["admins_count"],
        "total_answers": total_answers,
        "correct_answers": correct_answers,
        "incorrect_answers": incorrect_answers,
        "correctness_percent": correctness_percent,
        "average_points": round(float(average_points or 0), 2),
        "categories": [
            dict(category)
            for category in categories_stats
        ],
        "top_users": [
            dict(user)
            for user in top_users
        ]
    }
