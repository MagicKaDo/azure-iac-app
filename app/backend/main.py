import os
import socket
from contextlib import asynccontextmanager

import psycopg
from fastapi import FastAPI, HTTPException, Response
from pydantic import BaseModel, Field

APP_VERSION = os.environ.get("APP_VERSION", "dev")


def connect():
    return psycopg.connect(
        host=os.environ["DB_HOST"],
        dbname=os.environ["DB_NAME"],
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        connect_timeout=3,
    )


@asynccontextmanager
async def lifespan(app: FastAPI):
    with connect() as conn:
        # IF NOT EXISTS is not safe when replicas start at the same time.
        # The lock is released when the transaction ends.
        conn.execute("SELECT pg_advisory_xact_lock(1)")
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS todos (
                id         SERIAL PRIMARY KEY,
                title      TEXT NOT NULL,
                created_at TIMESTAMPTZ NOT NULL DEFAULT now()
            )
            """
        )
    yield


app = FastAPI(lifespan=lifespan)


class TodoIn(BaseModel):
    title: str = Field(min_length=1, max_length=200)


# --- Health probes ---

@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/ready")
def ready():
    try:
        with connect() as conn:
            conn.execute("SELECT 1")
    except psycopg.Error:
        raise HTTPException(status_code=503, detail="database unavailable")
    return {"status": "ready"}


# --- Instance info ---

@app.get("/api/info")
def info():
    return {"pod": socket.gethostname(), "version": APP_VERSION}


# --- Todos API ---

@app.get("/api/todos")
def list_todos():
    with connect() as conn:
        rows = conn.execute(
            "SELECT id, title, created_at FROM todos ORDER BY id"
        ).fetchall()
    return [{"id": r[0], "title": r[1], "created_at": r[2]} for r in rows]


@app.post("/api/todos", status_code=201)
def create_todo(todo: TodoIn):
    with connect() as conn:
        row = conn.execute(
            "INSERT INTO todos (title) VALUES (%s) RETURNING id, title, created_at",
            (todo.title,),
        ).fetchone()
    return {"id": row[0], "title": row[1], "created_at": row[2]}


@app.delete("/api/todos/{todo_id}", status_code=204)
def delete_todo(todo_id: int):
    with connect() as conn:
        deleted = conn.execute(
            "DELETE FROM todos WHERE id = %s", (todo_id,)
        ).rowcount
    if deleted == 0:
        raise HTTPException(status_code=404, detail="todo not found")
    return Response(status_code=204)
