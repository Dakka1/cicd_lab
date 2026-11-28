from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

app = FastAPI()


class Calculation(BaseModel):
    a: float
    b: float


def add(a: float, b: float) -> float:
    return a + b


def divide(a: float, b: float) -> float:
    if b == 0:
        raise ValueError("Cannot divide by zero")

    return a / b


@app.get("/health")
def health():
    return {"status": "healthy"}

@app.get("/version")
def version():
    return {"version": "2.0.0"}


@app.post("/add")
def add_endpoint(data: Calculation):
    return {"result": add(data.a, data.b)}


@app.post("/divide")
def divide_endpoint(data: Calculation):
    try:
        return {"result": divide(data.a, data.b)}
    except ValueError as exc:
        raise HTTPException(
            status_code=400,
            detail=str(exc)
        ) from exc
